import 'dart:async';

import 'package:battery_plus/battery_plus.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:geolocator/geolocator.dart';
import 'package:path_provider/path_provider.dart';

import '../core/format.dart' as format;
import '../core/recording_notice.dart';
import '../data/database.dart';
import '../data/settings.dart';
import 'barometer.dart';
import 'diagnostics.dart';
import 'geoid_asset.dart';
import 'lift_alert_notifier.dart';
import 'location_sources.dart';
import 'recorder.dart';

const recorderStopButtonId = 'stop';
const recorderNotificationTitle = 'Fall Line';

/// Entry point of the Android recording service. It runs in the service's own
/// Flutter engine and isolate, which Android keeps alive (foreground service of
/// type "location") after the app is swiped away from Recents.
@pragma('vm:entry-point')
void recorderServiceMain() {
  FlutterForegroundTask.setTaskHandler(RecorderTaskHandler());
}

class RecorderTaskHandler extends TaskHandler {
  Recorder? _recorder;
  Diagnostics? _diagnostics;
  final Battery _battery = Battery();
  int? _batteryPercent;
  DateTime _batteryReadAt = DateTime.fromMillisecondsSinceEpoch(0);
  final _clock = Stopwatch()..start();
  final _notices = RecordingNoticeUpdates((notice) async {
    final result = await FlutterForegroundTask.updateService(notificationTitle: notice.title, notificationText: notice.text);
    return result is ServiceRequestSuccess;
  });
  bool _stopping = false;
  final LiftAlertNotifier _liftAlerts = LiftAlertNotifier();

  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    try {
      await _start(starter);
    } catch (e) {
      // Without this the UI would only see a recording that never starts.
      _diagnostics?.log(DiagKind.error, 'The recording service failed to start: $e');
      FlutterForegroundTask.sendDataToMain(RecorderProblem('The recorder could not start: $e').toWire());
      if (_recorder?.isRunning != true) {
        // A service that stays up without a recorder would keep showing
        // "Recording" and stop the app from starting a working one. Stopped,
        // the recording stays open and the app restarts it when next opened.
        try {
          await FlutterForegroundTask.stopService();
        } catch (_) {
          // Already stopping.
        }
      }
      rethrow;
    }
  }

  Future<void> _start(TaskStarter starter) async {
    final settings = AppSettings();
    await settings.load();
    // The notification speaks the units the app is set to.
    format.useMiles = settings.useMiles;
    final db = AppDatabase();
    await db.openRetrying();
    final diagnostics = _diagnostics = Diagnostics(db, source: 'service');
    final bySystem = starter == TaskStarter.system;
    final active = await db.activeSession();
    if (bySystem) {
      if (active == null) {
        // Android brought the service back although no recording is open
        // (it was stopped in the meantime): nothing to do.
        diagnostics.log(DiagKind.serviceRestart,
            'Android restarted the recording service by itself, but no recording is open: stopping again');
        await FlutterForegroundTask.stopService();
        return;
      }
      final last = await db.lastPointTime(active.id) ?? active.startedAt;
      final age = DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(last));
      String? obstacle;
      if (age > Recorder.resumeWindow) {
        obstacle = 'too old to continue';
      } else if (!await _hasLocationPermission()) {
        obstacle = 'location not available';
      }
      if (obstacle != null) {
        diagnostics.log(
            DiagKind.serviceRestart,
            'Android restarted the recording service by itself, but recording #${active.id} '
            'was closed instead (last data ${formatSpan(age.inMilliseconds)} ago): $obstacle');
        await db.endSession(active.id, last);
        await FlutterForegroundTask.stopService();
        return;
      }
      diagnostics.log(DiagKind.serviceRestart,
          'Android restarted the recording service by itself (it had been killed mid-recording)');
    } else {
      diagnostics.log(DiagKind.serviceStart, 'Recording service started by the app');
    }
    if (_stopping) {
      await FlutterForegroundTask.stopService();
      return;
    }
    // Phone, permissions and battery settings as they are right now; several
    // platform calls, so it runs beside the recording, not before it.
    unawaited(diagnostics.prune().then((_) => diagnostics.logEnvironment()));
    final recorder = Recorder(
      db: db,
      settings: settings,
      source: androidServiceLocationSource,
      emit: (e) => FlutterForegroundTask.sendDataToMain(e.toWire()),
      supportDir: await getApplicationSupportDirectory(),
      pressureSource: platformPressureSource,
      diagnostics: diagnostics,
      // Android reports height above the ellipsoid, not above sea level.
      geoid: await loadGeoidModel(),
      // From here, not from the app: it is felt with the app swiped away.
      onLiftAlert: (due) => _liftAlerts.present(due, chime: settings.liftAlertChime),
    );
    if (_stopping) {
      await FlutterForegroundTask.stopService();
      return;
    }
    _recorder = recorder;
    await recorder.start(by: bySystem ? 'Android (service restart)' : 'the app');
    if (_stopping) {
      await recorder.stop(by: 'STOP in the app');
      return;
    }
    await _showStats();
  }

  static Future<bool> _hasLocationPermission() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return false;
      final perm = await Geolocator.checkPermission();
      return perm == LocationPermission.always || perm == LocationPermission.whileInUse;
    } catch (_) {
      return false;
    }
  }

  @override
  void onRepeatEvent(DateTime timestamp) {
    unawaited(_tick());
  }

  Future<void> _tick() async {
    final recorder = _recorder;
    if (recorder == null || !recorder.isRunning) return;
    // Sharing and battery platform calls may take longer than a tick.
    unawaited(_showStats());
    final now = DateTime.now();
    if (now.difference(_batteryReadAt) >= const Duration(seconds: 60)) {
      _batteryReadAt = now;
      try {
        _batteryPercent = await _battery.batteryLevel;
      } catch (_) {
        // Unknown battery level just means the normal sharing interval.
      }
    }
    await recorder.tick(batteryPercent: _batteryPercent);
  }

  Future<void> _showStats() async {
    final recorder = _recorder;
    if (_stopping || recorder == null || !recorder.isRunning) return;
    await _notices.show(recorder.notice, _clock.elapsed);
  }

  Future<void> _reloadSettings() async {
    final recorder = _recorder;
    if (recorder == null || _stopping) return;
    try {
      await recorder.reloadSettings();
      format.useMiles = recorder.settings.useMiles;
      await _showStats();
    } catch (_) {
      // Settings can be read again on the next change or service restart.
    }
  }

  @override
  void onReceiveData(Object data) {
    switch (RecorderCommand.fromWire(data)) {
      case RecorderCommand.stop:
        unawaited(_stopForGood('STOP in the app'));
      case RecorderCommand.reloadSettings:
        unawaited(_reloadSettings());
      case null:
    }
  }

  @override
  void onNotificationButtonPressed(String id) {
    if (id == recorderStopButtonId) unawaited(_stopForGood('Stop on the notification'));
  }

  /// The user ended the day (STOP in the app or on the notification).
  Future<void> _stopForGood(String by) async {
    if (_stopping) return;
    _stopping = true;
    final pending = _notices.close();
    try {
      final recorder = _recorder;
      if (recorder != null && recorder.isRunning) {
        await recorder.stop(by: by);
      } else {
        FlutterForegroundTask.sendDataToMain(const RecordingStopped().toWire());
      }
    } finally {
      // Never let a stuck notification channel hold the service open.
      await pending.timeout(const Duration(seconds: 1), onTimeout: () {});
      await FlutterForegroundTask.stopService();
    }
  }

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {
    _stopping = true;
    unawaited(_notices.close());
    // Reached after a user stop (already handled) or when Android tears the
    // service down by itself. In the second case the recording stays open so
    // that the restarted service, or the app when next opened, continues it.
    final recorder = _recorder;
    if (recorder != null && recorder.isRunning) {
      _diagnostics?.log(
          DiagKind.serviceEnd,
          'Android is destroying the recording service while recording'
          '${isTimeout ? ' (foreground service time limit reached)' : ''}');
      await recorder.stop(endSession: false, by: 'Android (service destroyed)');
    } else {
      _diagnostics?.log(DiagKind.serviceEnd, 'Recording service stopped');
    }
  }
}
