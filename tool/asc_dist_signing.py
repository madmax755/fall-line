#!/usr/bin/env python3
"""App Store distribution signing for the iOS TestFlight workflow.

The App Store Connect API key (App Manager role) can archive with automatic
signing, but xcodebuild cannot use cloud-managed distribution certificates
with it ("Cloud signing permission error"). So the export is signed manually
with a certificate and profile this script creates through the App Store
Connect REST API for one run, and deletes again afterwards.

  setup    delete stale "Fall Line CI" App Store profiles (and any "Created
           via API" distribution certificates linked only to them or tracked in
           the prior state file), create a distribution certificate (new RSA
           key + CSR) and an App Store profile for the bundle id, install the
           profile, and import key + certificate into a temporary keychain.
           Writes profile_name, profile_uuid, certificate_id, profile_id,
           signing_identity and signing_sha1 to $GITHUB_OUTPUT. Exits 1 on any
           failure.
  cleanup  best effort, always exits 0: delete this run's profile and
           certificate, the temporary keychain, and the local secret files.
           Team-wide deletion of "Created via API" certificates is off by
           default so sibling apps on the Apple team are unaffected; pass
           --prune-api-certs (or ASC_PRUNE_API_CERTS=1) only on a dedicated team.

Standard library only, plus the openssl and security binaries. Settings come
from options or the environment:

  --key-id     APP_STORE_CONNECT_KEY_ID
  --issuer-id  APP_STORE_CONNECT_ISSUER_ID
  --key-path   KEY_PATH  (the AuthKey_<KEYID>.p8 file)
  --bundle-id  BUNDLE_ID
  --team-id    APPLE_TEAM_ID

Nothing secret is printed: not the JWT, the key, the generated passwords or
the Authorization header.
"""

import argparse
import base64
import datetime
import hashlib
import json
import os
import re
import secrets
import shutil
import subprocess
import sys
import tempfile
import time
import urllib.error
import urllib.parse
import urllib.request

API_BASE = os.environ.get("ASC_API_BASE", "https://api.appstoreconnect.apple.com").rstrip("/")
API_PREFIX = "Created via API"
PROFILE_PREFIX = "Fall Line CI "
DIST_TYPES = "IOS_DISTRIBUTION,DISTRIBUTION"
DEV_TYPES = "IOS_DEVELOPMENT,DEVELOPMENT"
WWDR_URL = "https://www.apple.com/certificateauthority/AppleWWDRCA{}.cer"
PROFILE_DIRS = (
    "~/Library/MobileDevice/Provisioning Profiles",
    # Xcode 16 and later read profiles from here.
    "~/Library/Developer/Xcode/UserData/Provisioning Profiles",
)
RETRIES = 3
TOKEN_LIFETIME = 10 * 60  # seconds; Apple allows at most 20 minutes.


class Failure(Exception):
    """An error with a message that is safe to print."""


def log(msg):
    print(msg, flush=True)


def warn(msg):
    print(f"::warning::{msg}", flush=True)


# ---------------------------------------------------------------- JWT (ES256)


def b64url(data):
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode("ascii")


def _der_read(data, pos, tag):
    """Reads one DER element with the given tag at pos; returns (value, next)."""
    if pos >= len(data) or data[pos] != tag:
        raise ValueError(f"DER: expected tag 0x{tag:02x} at {pos}")
    pos += 1
    if pos >= len(data):
        raise ValueError("DER: truncated length")
    length = data[pos]
    pos += 1
    if length & 0x80:
        n = length & 0x7F
        if n == 0 or n > 4 or pos + n > len(data):
            raise ValueError("DER: bad long-form length")
        length = int.from_bytes(data[pos:pos + n], "big")
        pos += n
    if pos + length > len(data):
        raise ValueError("DER: element runs past the end")
    return data[pos:pos + length], pos + length


def der_to_raw_ecdsa(der, size=32):
    """ECDSA-Sig-Value ::= SEQUENCE { r INTEGER, s INTEGER } -> r || s."""
    seq, end = _der_read(der, 0, 0x30)
    if end != len(der):
        raise ValueError("DER: trailing bytes after the signature")
    r, pos = _der_read(seq, 0, 0x02)
    s, pos = _der_read(seq, pos, 0x02)
    if pos != len(seq):
        raise ValueError("DER: trailing bytes in the signature sequence")
    out = b""
    for part in (r, s):
        part = part.lstrip(b"\x00")
        if len(part) > size:
            raise ValueError("DER: integer longer than the curve size")
        out += part.rjust(size, b"\x00")
    return out


def raw_to_der_ecdsa(raw):
    """r || s -> DER, the inverse of der_to_raw_ecdsa (used by the tests)."""
    half = len(raw) // 2

    def integer(b):
        b = b.lstrip(b"\x00") or b"\x00"
        if b[0] & 0x80:
            b = b"\x00" + b
        return b"\x02" + _der_len(len(b)) + b

    body = integer(raw[:half]) + integer(raw[half:])
    return b"\x30" + _der_len(len(body)) + body


def _der_len(n):
    if n < 0x80:
        return bytes([n])
    b = n.to_bytes((n.bit_length() + 7) // 8, "big")
    return bytes([0x80 | len(b)]) + b


def make_jwt(key_id, issuer_id, key_path, openssl="openssl", now=None):
    now = int(time.time() if now is None else now)
    header = {"alg": "ES256", "kid": key_id, "typ": "JWT"}
    payload = {"iss": issuer_id, "iat": now, "exp": now + TOKEN_LIFETIME,
               "aud": "appstoreconnect-v1"}
    signing_input = (b64url(json.dumps(header, separators=(",", ":")).encode())
                     + "." + b64url(json.dumps(payload, separators=(",", ":")).encode()))
    proc = subprocess.run([openssl, "dgst", "-sha256", "-sign", key_path],
                          input=signing_input.encode(), capture_output=True, timeout=60)
    if proc.returncode != 0:
        raise Failure("openssl could not sign the API token with the .p8 key "
                      f"(exit {proc.returncode}). Is it an EC P-256 private key?")
    raw = der_to_raw_ecdsa(proc.stdout)
    return signing_input + "." + b64url(raw)


# ------------------------------------------------------------ REST API client


class Api:
    def __init__(self, key_id, issuer_id, key_path, openssl):
        self.key_id, self.issuer_id, self.key_path = key_id, issuer_id, key_path
        self.openssl = openssl
        self._token, self._token_time = None, 0.0

    def _auth(self):
        if self._token is None or time.time() - self._token_time > TOKEN_LIFETIME / 2:
            self._token = make_jwt(self.key_id, self.issuer_id, self.key_path, self.openssl)
            self._token_time = time.time()
        return "Bearer " + self._token

    def request(self, method, path, query=None, body=None):
        url = path if path.startswith("http") else API_BASE + path
        base = urllib.parse.urlsplit(API_BASE)
        target = urllib.parse.urlsplit(url)
        if target.scheme != base.scheme or target.netloc != base.netloc:
            raise Failure(f"{method} refused unexpected URL host: {target.scheme}://{target.netloc}")
        if query:
            url += "?" + urllib.parse.urlencode(query)
        data = json.dumps(body).encode() if body is not None else None
        what = f"{method} {urllib.parse.urlsplit(url).path}"
        idempotent = method.upper() in ("GET", "HEAD", "OPTIONS")
        for attempt in range(1, RETRIES + 1):
            req = urllib.request.Request(url, data=data, method=method)
            req.add_header("Authorization", self._auth())
            req.add_header("Accept", "application/json")
            if data is not None:
                req.add_header("Content-Type", "application/json")
            retry_reason = None
            try:
                with urllib.request.urlopen(req, timeout=60) as resp:
                    raw = resp.read()
                    return json.loads(raw) if raw.strip() else {}
            except urllib.error.HTTPError as e:
                status = e.code
                try:
                    payload = json.loads(e.read() or b"{}")
                except (ValueError, OSError):
                    payload = {}
                errors = describe_errors(payload)
                if (status == 429 or (status >= 500 and idempotent)) and attempt < RETRIES:
                    retry_reason = f"HTTP {status}{errors}"
                else:
                    raise Failure(f"{what} failed: HTTP {status}{errors}")
            except (urllib.error.URLError, TimeoutError, ConnectionError) as e:
                reason = getattr(e, "reason", e)
                if idempotent and attempt < RETRIES:
                    retry_reason = f"network error: {reason}"
                else:
                    raise Failure(f"{what} failed: network error: {reason}")
            delay = 5 * 2 ** (attempt - 1)
            log(f"{what}: {retry_reason}; retrying in {delay}s ({attempt}/{RETRIES - 1})")
            time.sleep(delay)
        raise AssertionError("unreachable")

    def get_all(self, path, query):
        items, url, q = [], path, dict(query, limit=200)
        while url:
            page = self.request("GET", url, q)
            items.extend(page.get("data") or [])
            url, q = (page.get("links") or {}).get("next"), None
        return items


def describe_errors(payload):
    errors = payload.get("errors") if isinstance(payload, dict) else None
    if not errors:
        return ""
    parts = []
    for err in errors:
        bits = [str(err.get(k)) for k in ("code", "title", "detail") if err.get(k)]
        parts.append(" / ".join(bits))
    return ": " + "; ".join(parts)


# ------------------------------------------------------------------ helpers


def run(argv, what, input=None, check=True):
    """Runs a command without echoing its arguments (they may hold passwords)."""
    proc = subprocess.run(argv, input=input, capture_output=True, text=True, timeout=120)
    if check and proc.returncode != 0:
        detail = (proc.stderr or proc.stdout or "").strip().splitlines()[-5:]
        raise Failure(f"{what} failed (exit {proc.returncode})"
                      + (": " + " | ".join(detail) if detail else ""))
    return proc


def write_private(path, data):
    mode = "wb" if isinstance(data, bytes) else "w"
    fd = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    with os.fdopen(fd, mode) as f:
        f.write(data)
    os.chmod(path, 0o600)


def temp_root():
    root = os.environ.get("RUNNER_TEMP")
    if not root:
        root = tempfile.gettempdir()
    return root


def default_state_file():
    return os.path.join(temp_root(), "asc_dist_signing_state.json")


def load_state(path):
    try:
        with open(path) as f:
            return json.load(f)
    except (OSError, ValueError):
        return {}


def save_state(path, state):
    write_private(path, json.dumps(state, indent=2))


def github_output(values):
    out = os.environ.get("GITHUB_OUTPUT")
    lines = "".join(f"{k}={v}\n" for k, v in values.items())
    if out:
        with open(out, "a") as f:
            f.write(lines)
    else:
        sys.stdout.write("(no GITHUB_OUTPUT) outputs:\n" + lines)


def pkcs12_supports_legacy(openssl):
    proc = subprocess.run([openssl, "pkcs12", "-help"], capture_output=True, text=True)
    return "-legacy" in (proc.stdout + proc.stderr)


def user_keychains():
    proc = run(["security", "list-keychains", "-d", "user"], "security list-keychains")
    return [line.strip().strip('"') for line in proc.stdout.splitlines() if line.strip()]


def delete_api_certs(api, types, label, only_ids=None, exclude_ids=None):
    """Deletes certificates of the given types whose displayName starts with
    "Created via API". When only_ids is provided, restricts deletion to those
    certificate IDs so sibling apps on the team are never affected.
    Returns how many were deleted."""
    deleted = 0
    exclude = set(exclude_ids or ())
    app_marker = PROFILE_PREFIX.strip()
    for cert in api.get_all("/v1/certificates", {"filter[certificateType]": types}):
        cert_id = cert["id"]
        if cert_id in exclude:
            continue
        attrs = cert.get("attributes") or {}
        display = attrs.get("displayName") or ""
        if only_ids is not None:
            if cert_id not in only_ids:
                continue
            if not (display.startswith(API_PREFIX) or app_marker in display):
                continue
        elif not display.startswith(API_PREFIX):
            continue
        api.request("DELETE", f"/v1/certificates/{cert_id}")
        log(f"Deleted {label} certificate {cert_id} ({attrs.get('certificateType')}, "
            f"\"{display}\", expires {attrs.get('expirationDate')})")
        deleted += 1
    return deleted


# -------------------------------------------------------------------- setup


def setup(args):
    if not re.fullmatch(r"[A-Za-z0-9]+", args.team_id):
        raise Failure("APPLE_TEAM_ID must be alphanumeric.")
    state_file = args.state_file
    previous_state = load_state(state_file)
    state = {}
    save_state(state_file, state)
    work = os.path.join(temp_root(), "asc-dist-signing")
    os.makedirs(work, exist_ok=True)
    os.chmod(work, 0o700)
    state["work_dir"] = work
    api = Api(args.key_id, args.issuer_id, args.key_path, args.openssl)

    # 1. Stale CI profiles and only the API certificates associated with them
    #    (or tracked in the prior state file). Never revoke unrelated team certs
    #    unless --prune-api-certs is explicitly requested.
    all_profiles = api.get_all("/v1/profiles", {"filter[profileType]": "IOS_APP_STORE"})
    stale_profiles = []
    other_profiles = []
    for prof in all_profiles:
        name = (prof.get("attributes") or {}).get("name") or ""
        if name.startswith(PROFILE_PREFIX):
            stale_profiles.append(prof)
        else:
            other_profiles.append(prof)

    stale_cert_ids = set()
    if previous_state.get("certificate_id"):
        stale_cert_ids.add(previous_state["certificate_id"])
    for prof in stale_profiles:
        try:
            for c in api.get_all(f"/v1/profiles/{prof['id']}/certificates", {}):
                stale_cert_ids.add(c["id"])
        except Failure as e:
            warn(f"Could not inspect certificates for stale profile {prof['id']}: {e}")

    n = 0
    for prof in stale_profiles:
        name = (prof.get("attributes") or {}).get("name") or ""
        api.request("DELETE", f"/v1/profiles/{prof['id']}")
        log(f"Deleted stale profile {prof['id']} (\"{name}\")")
        n += 1
    log(f"Stale \"{PROFILE_PREFIX.strip()}\" profiles deleted: {n}")

    if args.prune_api_certs:
        n = delete_api_certs(api, DIST_TYPES, "stale distribution")
        log(f"Stale \"{API_PREFIX}\" distribution certificates deleted (--prune-api-certs): {n}")
    elif stale_cert_ids:
        shared_cert_ids = set()
        for prof in other_profiles:
            try:
                for c in api.get_all(f"/v1/profiles/{prof['id']}/certificates", {}):
                    shared_cert_ids.add(c["id"])
            except Failure as e:
                warn(f"Could not inspect certificates for profile {prof['id']}: {e}; "
                     "skipping stale certificate deletion to avoid revoking a shared cert")
                stale_cert_ids.clear()
                break
        if stale_cert_ids:
            n = delete_api_certs(
                api, DIST_TYPES, "stale distribution",
                only_ids=stale_cert_ids, exclude_ids=shared_cert_ids,
            )
            log(f"Scoped stale \"{API_PREFIX}\" distribution certificates deleted: {n}")

    # 2. Key and CSR, then the certificate.
    key_pem = os.path.join(work, "dist.key.pem")
    csr_pem = os.path.join(work, "dist.csr.pem")
    run([args.openssl, "genrsa", "-out", key_pem, "2048"], "openssl genrsa")
    os.chmod(key_pem, 0o600)
    run([args.openssl, "req", "-new", "-key", key_pem, "-out", csr_pem,
         "-subj", f"/CN=Fall Line CI/O={args.team_id}/C=US"], "openssl req")
    with open(csr_pem) as f:
        csr = f.read()
    resp = api.request("POST", "/v1/certificates", body={"data": {
        "type": "certificates",
        "attributes": {"certificateType": "IOS_DISTRIBUTION", "csrContent": csr},
    }})
    cert = resp["data"]
    state["certificate_id"] = cert["id"]
    save_state(state_file, state)
    cattrs = cert.get("attributes") or {}
    log(f"Created certificate {cert['id']} ({cattrs.get('certificateType')}, "
        f"\"{cattrs.get('displayName')}\", expires {cattrs.get('expirationDate')})")
    cert_der = base64.b64decode(cattrs["certificateContent"])
    cert_sha1 = hashlib.sha1(cert_der).hexdigest().upper()
    cert_pem = os.path.join(work, "dist.cert.pem")
    write_private(cert_pem, "-----BEGIN CERTIFICATE-----\n"
                  + "\n".join(re.findall(".{1,64}", base64.b64encode(cert_der).decode()))
                  + "\n-----END CERTIFICATE-----\n")
    common_name = cert_common_name(args.openssl, cert_pem) or "Apple Distribution"
    log(f"Certificate common name: {common_name} (SHA-1 {cert_sha1})")

    # 3. Bundle id.
    bundles = api.get_all("/v1/bundleIds", {"filter[identifier]": args.bundle_id})
    exact = [b for b in bundles if (b.get("attributes") or {}).get("identifier") == args.bundle_id]
    if not exact:
        raise Failure(f"Bundle id {args.bundle_id} is not registered for this team "
                      "(Certificates, Identifiers & Profiles → Identifiers).")
    exact.sort(key=lambda b: (b.get("attributes") or {}).get("platform") != "IOS")
    bundle = exact[0]
    log(f"Bundle id {args.bundle_id}: {bundle['id']} "
        f"(platform {(bundle.get('attributes') or {}).get('platform')})")

    # 4. App Store profile.
    stamp = datetime.datetime.now(datetime.timezone.utc).strftime("%Y%m%dT%H%M%SZ")
    profile_name = PROFILE_PREFIX + stamp
    resp = api.request("POST", "/v1/profiles", body={"data": {
        "type": "profiles",
        "attributes": {"name": profile_name, "profileType": "IOS_APP_STORE"},
        "relationships": {
            "bundleId": {"data": {"type": "bundleIds", "id": bundle["id"]}},
            "certificates": {"data": [{"type": "certificates", "id": cert["id"]}]},
        },
    }})
    prof = resp["data"]
    state["profile_id"] = prof["id"]
    save_state(state_file, state)
    pattrs = prof.get("attributes") or {}
    profile_uuid = pattrs["uuid"]
    profile_name = pattrs.get("name") or profile_name
    log(f"Created profile {prof['id']} \"{profile_name}\" (UUID {profile_uuid}, "
        f"expires {pattrs.get('expirationDate')})")

    # 5. Install the profile.
    content = base64.b64decode(pattrs["profileContent"])
    state["profile_files"] = []
    for d in PROFILE_DIRS:
        d = os.path.expanduser(d)
        os.makedirs(d, exist_ok=True)
        path = os.path.join(d, profile_uuid + ".mobileprovision")
        with open(path, "wb") as f:
            f.write(content)
        state["profile_files"].append(path)
        log(f"Installed profile to {path}")
    save_state(state_file, state)

    # 6. Temporary keychain with the key and certificate.
    keychain = os.path.abspath(args.keychain)
    os.makedirs(os.path.dirname(keychain), exist_ok=True)
    kc_pw = secrets.token_urlsafe(24)
    p12_pw = secrets.token_urlsafe(24)
    write_private(os.path.join(work, "keychain.password"), kc_pw)
    p12_pw_file = os.path.join(work, "p12.password")
    write_private(p12_pw_file, p12_pw)
    p12 = os.path.join(work, "dist.p12")
    base = [args.openssl, "pkcs12", "-export", "-inkey", key_pem, "-in", cert_pem,
            "-name", common_name, "-out", p12, "-passout", f"file:{p12_pw_file}"]
    if pkcs12_supports_legacy(args.openssl):
        # OpenSSL 3: its default PKCS#12 algorithms are not read by every
        # macOS security; -legacy needs the legacy provider, so fall back to
        # naming 3DES/SHA-1 explicitly if that is missing.
        proc = run(base + ["-legacy"], "openssl pkcs12 -export -legacy", check=False)
        if proc.returncode != 0:
            run(base + ["-keypbe", "PBE-SHA1-3DES", "-certpbe", "PBE-SHA1-3DES",
                        "-macalg", "sha1"], "openssl pkcs12 -export")
    else:
        run(base, "openssl pkcs12 -export")
    os.chmod(p12, 0o600)

    if os.path.exists(keychain):
        run(["security", "delete-keychain", keychain], "security delete-keychain", check=False)
    run(["security", "create-keychain", "-p", kc_pw, keychain], "security create-keychain")
    state["keychain"] = keychain
    save_state(state_file, state)
    run(["security", "set-keychain-settings", keychain], "security set-keychain-settings")
    run(["security", "unlock-keychain", "-p", kc_pw, keychain], "security unlock-keychain")
    existing = [k for k in user_keychains() if k != keychain]
    run(["security", "list-keychains", "-d", "user", "-s", keychain] + existing,
        "security list-keychains -s")
    run(["security", "import", p12, "-k", keychain, "-f", "pkcs12", "-P", p12_pw,
         "-T", "/usr/bin/codesign", "-T", "/usr/bin/security"], "security import")
    run(["security", "set-key-partition-list", "-S", "apple-tool:,apple:", "-s",
         "-k", kc_pw, keychain], "security set-key-partition-list")

    if not find_identity(keychain, cert_sha1):
        # The Apple WWDR intermediate is not trusted on this machine yet.
        issuer = run([args.openssl, "x509", "-in", cert_pem, "-noout", "-issuer"],
                     "openssl x509 -issuer").stdout
        gen = re.search(r"OU\s*=\s*(G\d+)", issuer)
        gen = gen.group(1) if gen else "G3"
        log(f"Identity not valid yet; adding the Apple WWDR {gen} intermediate certificate")
        wwdr = os.path.join(work, f"AppleWWDRCA{gen}.cer")
        try:
            with urllib.request.urlopen(WWDR_URL.format(gen), timeout=60) as resp:
                write_private(wwdr, resp.read())
            run(["security", "import", wwdr, "-k", keychain], "security import (WWDR)")
        except (urllib.error.URLError, OSError, Failure) as e:
            log(f"Could not add the WWDR intermediate: {e}")
    identity = find_identity(keychain, cert_sha1)
    if not identity:
        listing = run(["security", "find-identity", "-p", "codesigning", keychain],
                      "security find-identity", check=False).stdout
        raise Failure("The distribution identity is not a valid code signing identity "
                      f"in {keychain}. security find-identity says:\n{listing}")
    log(f"Signing identity \"{identity}\" is valid in {keychain}")

    github_output({
        "profile_name": profile_name,
        "profile_uuid": profile_uuid,
        "certificate_id": cert["id"],
        "profile_id": prof["id"],
        "signing_identity": identity,
        "signing_sha1": cert_sha1,
        "keychain": keychain,
    })


def find_identity(keychain, sha1):
    """The name of the valid code signing identity with this SHA-1, or None.
    Lines look like:  1) 0123ABCD... "Apple Distribution: Name (TEAMID)" """
    out = run(["security", "find-identity", "-v", "-p", "codesigning", keychain],
              "security find-identity -v").stdout
    for line in out.splitlines():
        m = re.match(r'\s*\d+\)\s+([0-9A-Fa-f]{40})\s+"(.*)"\s*$', line)
        if m and m.group(1).upper() == sha1:
            return m.group(2)
    return None


def cert_common_name(openssl, cert_pem):
    """The certificate's CN, from OpenSSL 3 or LibreSSL output."""
    proc = run([openssl, "x509", "-in", cert_pem, "-noout", "-subject",
                "-nameopt", "multiline,utf8,-esc_msb"], "openssl x509 -subject", check=False)
    m = re.search(r"commonName\s*=\s*(.+)", proc.stdout) if proc.returncode == 0 else None
    if m:
        return m.group(1).strip()
    proc = run([openssl, "x509", "-in", cert_pem, "-noout", "-subject"],
               "openssl x509 -subject", check=False)
    m = re.search(r"CN\s*=\s*(.+?)(?:/[A-Za-z]+=|, [A-Za-z]+ = |$)", proc.stdout.strip())
    return m.group(1).strip() if m else None


# ------------------------------------------------------------------ cleanup


def cleanup(args):
    state = load_state(args.state_file)
    cert_id = args.certificate_id or state.get("certificate_id")
    profile_id = args.profile_id or state.get("profile_id")
    keychain = state.get("keychain") or os.path.abspath(args.keychain)

    def attempt(what, fn):
        try:
            fn()
        except Exception as e:  # best effort: report and carry on
            warn(f"Clean up signing: {what}: {e}")

    have_key = bool(args.key_path and os.path.isfile(args.key_path)
                    and args.key_id and args.issuer_id)
    if have_key:
        api = Api(args.key_id, args.issuer_id, args.key_path, args.openssl)
        if profile_id:
            def del_profile():
                api.request("DELETE", f"/v1/profiles/{profile_id}")
                log(f"Deleted profile {profile_id}")
            attempt(f"deleting profile {profile_id}", del_profile)
        if cert_id:
            def del_cert():
                api.request("DELETE", f"/v1/certificates/{cert_id}")
                log(f"Deleted distribution certificate {cert_id}")
            attempt(f"deleting certificate {cert_id}", del_cert)
        if args.prune_api_certs:
            attempt("deleting development certificates",
                    lambda: log("\"Created via API\" development certificates deleted (--prune-api-certs): "
                                f"{delete_api_certs(api, DEV_TYPES, 'development')}"))
    else:
        warn("Clean up signing: no App Store Connect key available, so no certificate "
             "or profile was deleted in App Store Connect"
             + (f" (certificate {cert_id}, profile {profile_id})" if cert_id or profile_id else ""))

    def del_keychain():
        if shutil.which("security") is None:
            return
        kc_real = os.path.realpath(keychain)
        remaining = [k for k in user_keychains() if os.path.realpath(k) != kc_real]
        run(["security", "list-keychains", "-d", "user", "-s"] + remaining,
            "security list-keychains -s")
        if os.path.exists(keychain):
            run(["security", "delete-keychain", keychain], "security delete-keychain")
            log(f"Deleted keychain {keychain}")
    attempt("removing the temporary keychain", del_keychain)

    for path in state.get("profile_files") or []:
        attempt(f"removing {path}", lambda p=path: os.path.exists(p) and os.remove(p))
    work = state.get("work_dir") or os.path.join(temp_root(), "asc-dist-signing")
    attempt(f"removing {work}", lambda: shutil.rmtree(work, ignore_errors=True))
    attempt("removing the state file",
            lambda: os.path.exists(args.state_file) and os.remove(args.state_file))


# --------------------------------------------------------------------- main


def build_status(args):
    """Report App Store Connect's processing state of an uploaded build (never fails the job)."""
    api = Api(args.key_id, args.issuer_id, args.key_path, args.openssl)
    apps = [a for a in api.get_all("/v1/apps", {"filter[bundleId]": args.bundle_id})
            if a["attributes"].get("bundleId") == args.bundle_id]
    if not apps:
        warn(f"No App Store Connect app with bundle id {args.bundle_id}")
        return 0
    app_id = apps[0]["id"]
    deadline = time.time() + args.wait
    while True:
        builds = api.get_all("/v1/builds", {"filter[app]": app_id,
                                            "filter[version]": args.build_number})
        if builds:
            a = builds[0]["attributes"]
            log(f"App Store Connect build {args.build_number}: processingState={a.get('processingState')} "
                f"expired={a.get('expired')} uploadedDate={a.get('uploadedDate')} (app id {app_id})")
            if a.get("processingState") != "PROCESSING":
                return 0
        else:
            log(f"App Store Connect does not list build {args.build_number} yet (app id {app_id})")
        if time.time() >= deadline:
            return 0
        time.sleep(30)


def main(argv=None):
    env = os.environ.get

    def clean(v):
        return re.sub(r"\s+", "", v or "")

    p = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    p.add_argument("command", choices=["setup", "cleanup", "build-status"])
    p.add_argument("--key-id", default=env("APP_STORE_CONNECT_KEY_ID"))
    p.add_argument("--issuer-id", default=env("APP_STORE_CONNECT_ISSUER_ID"))
    p.add_argument("--key-path", default=env("KEY_PATH"))
    p.add_argument("--bundle-id", default=env("BUNDLE_ID"))
    p.add_argument("--team-id", default=env("APPLE_TEAM_ID"))
    p.add_argument("--keychain", default="build/signing.keychain-db")
    p.add_argument("--state-file", default=default_state_file())
    p.add_argument("--certificate-id", default=env("CERTIFICATE_ID"),
                   help="cleanup: certificate to delete (default: from the state file)")
    p.add_argument("--profile-id", default=env("PROFILE_ID"),
                   help="cleanup: profile to delete (default: from the state file)")
    p.add_argument("--openssl", default=env("OPENSSL") or "openssl")
    p.add_argument("--build-number", default=env("BUILD_NUMBER"),
                   help="build-status: CFBundleVersion to look for")
    raw_wait = (env("WAIT_SECONDS") or "0").strip()
    if not raw_wait.isdigit():
        log(f"::error::WAIT_SECONDS must be a non-negative integer (got {raw_wait!r}).")
        return 1
    p.add_argument("--wait", type=int, default=int(raw_wait),
                   help="build-status: keep polling this many seconds until processed")
    p.add_argument("--prune-api-certs", action="store_true",
                   default=(env("ASC_PRUNE_API_CERTS") or "").strip() in ("1", "true", "yes"),
                   help="opt-in for dedicated teams: delete all 'Created via API' certs")
    args = p.parse_args(argv)
    for name in ("key_id", "issuer_id", "bundle_id", "team_id", "certificate_id", "profile_id"):
        setattr(args, name, clean(getattr(args, name)))
    os.umask(0o077)

    if args.command == "cleanup":
        try:
            cleanup(args)
        except Exception as e:  # never fail the job
            warn(f"Clean up signing: {e}")
        return 0

    if args.command == "build-status":
        try:
            return build_status(args)
        except Failure as e:
            warn(str(e))
            return 0

    missing = [n for n in ("key_id", "issuer_id", "key_path", "bundle_id", "team_id")
               if not getattr(args, n)]
    if missing:
        log("::error::Missing settings: " + ", ".join("--" + n.replace("_", "-") for n in missing))
        return 1
    if not os.path.isfile(args.key_path):
        log("::error::The App Store Connect key file does not exist (--key-path / KEY_PATH).")
        return 1
    try:
        setup(args)
    except Failure as e:
        log(f"::error::{e}")
        return 1
    except (KeyError, ValueError, OSError) as e:
        log(f"::error::Distribution signing setup failed: {type(e).__name__}: {e}")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
