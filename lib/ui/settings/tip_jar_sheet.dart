import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/tip_tiers.dart';
import '../../services/tip_jar.dart';
import '../app_scope.dart';
import '../theme.dart';
import '../widgets.dart';

/// The optional tip jar, as a sheet. Prices come from the store.
Future<void> showTipJarSheet(BuildContext context) {
  return showAppSheet<void>(
    context,
    title: 'Support Fall Line',
    subtitle: 'Optional tips. Everything stays free.',
    builder: (sheet) => const TipJarSheet(),
  );
}

/// Copy, the three tiers, and the store's own states: loading, unavailable,
/// a purchase in flight, thank-you, or an error.
class TipJarSheet extends StatefulWidget {
  const TipJarSheet({super.key});

  @override
  State<TipJarSheet> createState() => _TipJarSheetState();
}

class _TipJarSheetState extends State<TipJarSheet> with AppState<TipJarSheet> {
  @override
  void initState() {
    super.initState();
    unawaited(app.tips.load());
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app.tips,
      builder: (context, _) => _TipJarBody(tips: app.tips),
    );
  }
}

class _TipJarBody extends StatelessWidget {
  final TipJar tips;
  const _TipJarBody({required this.tips});

  @override
  Widget build(BuildContext context) {
    final base = DefaultTextStyle.of(context).style;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Fall Line is free, with no paywalls and no subscriptions. Tips are optional and unlock nothing. '
          'They help cover map tiles, servers, and ongoing development.',
          style: base.merge(AppType.body).copyWith(color: AppColors.text),
        ),
        const SizedBox(height: Space.lg),
        switch (tips.phase) {
          TipJarPhase.idle || TipJarPhase.loading => const _LoadingTips(),
          TipJarPhase.unavailable => _UnavailableTips(
            reason: tips.unavailableReason,
          ),
          TipJarPhase.thankYou => _ThankYou(onAgain: tips.dismissThankYou),
          TipJarPhase.ready || TipJarPhase.purchasing => _TipTiers(tips: tips),
        },
      ],
    );
  }
}

class _LoadingTips extends StatelessWidget {
  const _LoadingTips();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: Space.xl),
      child: Column(
        children: [
          CircularProgressIndicator(),
          SizedBox(height: Space.md),
          Text('Asking the store for prices…', style: AppType.caption),
        ],
      ),
    );
  }
}

class _UnavailableTips extends StatelessWidget {
  final String? reason;
  const _UnavailableTips({this.reason});

  @override
  Widget build(BuildContext context) {
    return InlineBanner(
      tone: BannerTone.info,
      title: 'Tips are not available right now',
      message: '${reason ?? 'The store did not return the tip products.'} Fall Line stays free either way.',
    );
  }
}

class _ThankYou extends StatelessWidget {
  final VoidCallback onAgain;
  const _ThankYou({required this.onAgain});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const InlineBanner(
          tone: BannerTone.success,
          title: 'Thank you',
          message: 'That helps keep Fall Line going. Nothing in the app has changed: it was already all yours.',
        ),
        const SizedBox(height: Space.lg),
        SecondaryButton(label: 'Leave another tip', onPressed: onAgain),
      ],
    );
  }
}

class _TipTiers extends StatelessWidget {
  final TipJar tips;
  const _TipTiers({required this.tips});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (tips.error != null) ...[
          InlineBanner(
            tone: BannerTone.error,
            title: 'Could not complete that tip',
            message: tips.error,
          ),
          const SizedBox(height: Space.md),
        ],
        for (int i = 0; i < tipTiers.length; i++) ...[
          if (i > 0) const SizedBox(height: Space.sm + 2),
          _TipCard(tier: tipTiers[i], tips: tips),
        ],
        if (tips.phase == TipJarPhase.purchasing) ...[
          const SizedBox(height: Space.md),
          const Text(
            'Waiting for the store…',
            style: AppType.caption,
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }
}

class _TipCard extends StatelessWidget {
  final TipTier tier;
  final TipJar tips;
  const _TipCard({required this.tier, required this.tips});

  @override
  Widget build(BuildContext context) {
    final price = tips.priceOf(tier.id);
    final buying = tips.buyingId == tier.id;
    final busy = tips.phase == TipJarPhase.purchasing;
    final canBuy = price != null && !busy;
    return SurfaceCard(
      onTap: canBuy ? () => unawaited(tips.buy(tier.id)) : null,
      semanticLabel: price == null ? tier.label : '${tier.label}, $price',
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: Sizes.tap),
        child: Row(
          children: [
            Icon(_iconOf(tier.id), color: AppColors.accent, size: 26),
            const SizedBox(width: Space.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    tier.label,
                    style: AppType.heading.copyWith(fontSize: 17),
                  ),
                  const SizedBox(height: Space.xxs),
                  Text(tier.detail, style: AppType.caption),
                ],
              ),
            ),
            const SizedBox(width: Space.sm),
            if (buying)
              const SizedBox.square(
                dimension: 22,
                child: CircularProgressIndicator(strokeWidth: 2.4),
              )
            else if (price != null)
              Text(price, style: AppType.readoutSm.copyWith(fontSize: 18))
            else
              Text(
                '—',
                style: AppType.caption.copyWith(color: AppColors.textFaint),
              ),
          ],
        ),
      ),
    );
  }

  static IconData _iconOf(String id) => switch (id) {
    tipSmallId => Icons.coffee_outlined,
    tipMediumId => Icons.sports_bar_outlined,
    tipLargeId => Icons.confirmation_number_outlined,
    _ => Icons.favorite_outline,
  };
}
