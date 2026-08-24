import 'package:flutter/material.dart';
import 'package:krishi_sech/app/theme/app_colors.dart';
import 'package:krishi_sech/features/location/presentation/location_scope.dart';
import 'package:krishi_sech/features/seasonal_advice/domain/entities/seasonal_advice.dart';
import 'package:krishi_sech/features/seasonal_advice/presentation/controllers/seasonal_advice_controller.dart';
import 'package:krishi_sech/features/seasonal_advice/presentation/seasonal_advice_content.dart';
import 'package:krishi_sech/features/seasonal_advice/presentation/seasonal_advice_scope.dart';
import 'package:krishi_sech/features/weather/presentation/weather_scope.dart';
import 'package:krishi_sech/l10n/l10n.dart';
import 'package:krishi_sech/shared/presentation/widgets/app_pressable.dart';
import 'package:krishi_sech/shared/presentation/widgets/responsive_content.dart';

class SeasonalAdviceDetailsPage extends StatelessWidget {
  const SeasonalAdviceDetailsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = SeasonalAdviceScope.of(context);
    final weatherController = WeatherScope.of(context);
    final location = LocationScope.of(context).location;

    return Scaffold(
      backgroundColor: AppColors.lightBackground,
      appBar: AppBar(
        title: Text(context.l10n.seasonalAdviceDetails),
        backgroundColor: AppColors.lightBackground,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        top: false,
        child: AnimatedBuilder(
          animation: controller,
          builder: (context, _) {
            final advice = controller.advice;
            final weather = weatherController.weather;
            if (controller.status == SeasonalAdviceStatus.loading &&
                advice == null) {
              return const _AdviceLoading();
            }
            if (advice == null || weather == null) {
              return _AdviceUnavailable(controller: controller);
            }

            final material = MaterialLocalizations.of(context);
            final updated =
                '${material.formatMediumDate(advice.updatedAt)} • '
                '${material.formatTimeOfDay(TimeOfDay.fromDateTime(advice.updatedAt))}';
            final warningStyle = _WarningStyle.forLevel(advice.warningLevel);

            return RefreshIndicator(
              onRefresh: controller.refresh,
              child: ListView(
                key: const Key('seasonal_advice_details_scroll'),
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                children: [
                  ResponsiveContent(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _AdviceSummary(
                          advice: advice,
                          warningStyle: warningStyle,
                        ),
                        const SizedBox(height: 14),
                        _ContextCard(
                          location:
                              location?.displayName ??
                              context.l10n.locationNotSelected,
                          weather: context.l10n.adviceWeatherSummary(
                            weather.temperatureCelsius.round(),
                            weather.humidityPercent,
                            weather.windSpeedKmh.round(),
                          ),
                        ),
                        const SizedBox(height: 14),
                        _RecommendedActionCard(advice: advice),
                        const SizedBox(height: 14),
                        _ReasonCard(advice: advice),
                        const SizedBox(height: 14),
                        _AdviceMetaCard(
                          advice: advice,
                          warningStyle: warningStyle,
                          updated: updated,
                        ),
                        const SizedBox(height: 18),
                        AppPressable(
                          enabled:
                              controller.status != SeasonalAdviceStatus.loading,
                          child: FilledButton.icon(
                            key: const Key('seasonal_advice_refresh'),
                            onPressed:
                                controller.status ==
                                    SeasonalAdviceStatus.loading
                                ? null
                                : controller.refresh,
                            icon: const Icon(Icons.refresh_rounded),
                            label: Text(context.l10n.refreshAdvice),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(52),
                              backgroundColor: AppColors.primaryDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _AdviceSummary extends StatelessWidget {
  const _AdviceSummary({required this.advice, required this.warningStyle});

  final SeasonalAdvice advice;
  final _WarningStyle warningStyle;

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('seasonal_advice_summary'),
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFFDFF2E3), Color(0xFFF7FBF7)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(24),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0F14532D),
          blurRadius: 18,
          offset: Offset(0, 7),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _Pill(
              icon: advice.icon,
              label: advice.category(context),
              foreground: AppColors.primaryDark,
              background: Colors.white.withValues(alpha: 0.82),
            ),
            _Pill(
              key: const Key('seasonal_advice_warning'),
              icon: warningStyle.icon,
              label:
                  '${context.l10n.warningLevel}: ${advice.warningLabel(context)}',
              foreground: warningStyle.foreground,
              background: warningStyle.background,
            ),
          ],
        ),
        const SizedBox(height: 18),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.86),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(advice.icon, color: AppColors.primary, size: 30),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n.todaysRecommendation,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    advice.title(context),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w900,
                      height: 1.16,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    advice.description(context),
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: const Color(0xFF385343),
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _ContextCard extends StatelessWidget {
  const _ContextCard({required this.location, required this.weather});

  final String location;
  final String weather;

  @override
  Widget build(BuildContext context) => _SectionCard(
    key: const Key('seasonal_advice_context'),
    child: Column(
      children: [
        _ContextRow(
          icon: Icons.location_on_outlined,
          label: context.l10n.yourLocation,
          value: location,
        ),
        const Divider(height: 22),
        _ContextRow(
          icon: Icons.cloud_outlined,
          label: context.l10n.currentWeatherSummary,
          value: weather,
        ),
      ],
    ),
  );
}

class _ContextRow extends StatelessWidget {
  const _ContextRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _SectionIcon(icon: icon),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w800, height: 1.3),
            ),
          ],
        ),
      ),
    ],
  );
}

class _RecommendedActionCard extends StatelessWidget {
  const _RecommendedActionCard({required this.advice});

  final SeasonalAdvice advice;

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('seasonal_advice_action'),
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: AppColors.primaryDark,
      borderRadius: BorderRadius.circular(22),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.task_alt_rounded, color: Colors.white),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n.recommendedAction,
                style: const TextStyle(
                  color: Color(0xFFBFE6C8),
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                advice.action(context),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ReasonCard extends StatelessWidget {
  const _ReasonCard({required this.advice});

  final SeasonalAdvice advice;

  @override
  Widget build(BuildContext context) => _SectionCard(
    key: const Key('seasonal_advice_reason'),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionIcon(icon: Icons.lightbulb_outline_rounded),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n.recommendationReason,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.primaryDark,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                advice.reason(context),
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  height: 1.45,
                  color: const Color(0xFF405048),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _AdviceMetaCard extends StatelessWidget {
  const _AdviceMetaCard({
    required this.advice,
    required this.warningStyle,
    required this.updated,
  });

  final SeasonalAdvice advice;
  final _WarningStyle warningStyle;
  final String updated;

  @override
  Widget build(BuildContext context) => _SectionCard(
    child: Row(
      children: [
        Icon(warningStyle.icon, color: warningStyle.foreground, size: 23),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            '${context.l10n.warningLevel}: ${advice.warningLabel(context)}',
            style: TextStyle(
              color: warningStyle.foreground,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            '${context.l10n.lastUpdated}\n$updated',
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              height: 1.3,
            ),
          ),
        ),
      ],
    ),
  );
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.icon,
    required this.label,
    required this.foreground,
    required this.background,
    super.key,
  });

  final IconData icon;
  final String label;
  final Color foreground;
  final Color background;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: foreground),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            style: TextStyle(
              color: foreground,
              fontSize: 12,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    ),
  );
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: const Color(0xFFE4ECE5)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0A14532D),
          blurRadius: 14,
          offset: Offset(0, 5),
        ),
      ],
    ),
    child: child,
  );
}

class _SectionIcon extends StatelessWidget {
  const _SectionIcon({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: 42,
    height: 42,
    decoration: BoxDecoration(
      color: AppColors.lightGreen,
      borderRadius: BorderRadius.circular(13),
    ),
    child: Icon(icon, color: AppColors.primary, size: 22),
  );
}

class _AdviceLoading extends StatelessWidget {
  const _AdviceLoading();

  @override
  Widget build(BuildContext context) => ListView(
    key: const Key('seasonal_advice_loading'),
    padding: EdgeInsets.zero,
    children: [
      ResponsiveContent(
        padding: const EdgeInsets.fromLTRB(16, 32, 16, 28),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
          decoration: BoxDecoration(
            color: AppColors.paleGreen,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            children: [
              const SizedBox.square(
                dimension: 34,
                child: CircularProgressIndicator(strokeWidth: 3),
              ),
              const SizedBox(height: 16),
              Text(
                context.l10n.loadingAdvice,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.primaryDark,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

class _AdviceUnavailable extends StatelessWidget {
  const _AdviceUnavailable({required this.controller});

  final SeasonalAdviceController controller;

  @override
  Widget build(BuildContext context) {
    final isError = controller.status == SeasonalAdviceStatus.error;
    final message = isError
        ? context.l10n.adviceUnavailable
        : context.l10n.adviceLocationRequired;
    return RefreshIndicator(
      onRefresh: controller.refresh,
      child: ListView(
        key: const Key('seasonal_advice_unavailable'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        children: [
          ResponsiveContent(
            padding: const EdgeInsets.fromLTRB(16, 34, 16, 28),
            child: Container(
              padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFFE4ECE5)),
              ),
              child: Column(
                children: [
                  Container(
                    width: 62,
                    height: 62,
                    decoration: const BoxDecoration(
                      color: AppColors.lightGreen,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isError
                          ? Icons.cloud_off_outlined
                          : Icons.location_off_outlined,
                      color: AppColors.primary,
                      size: 31,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isError
                        ? context.l10n.adviceWaitingForWeather
                        : context.l10n.locationNotSelected,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    key: const Key('seasonal_advice_retry'),
                    onPressed: controller.refresh,
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text(context.l10n.refreshAdvice),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                      backgroundColor: AppColors.primaryDark,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WarningStyle {
  const _WarningStyle({
    required this.foreground,
    required this.background,
    required this.icon,
  });

  final Color foreground;
  final Color background;
  final IconData icon;

  factory _WarningStyle.forLevel(AdviceWarningLevel level) => switch (level) {
    AdviceWarningLevel.low => const _WarningStyle(
      foreground: AppColors.primaryDark,
      background: Color(0xFFE2F3E6),
      icon: Icons.check_circle_outline_rounded,
    ),
    AdviceWarningLevel.medium => const _WarningStyle(
      foreground: Color(0xFF855A00),
      background: Color(0xFFFFF2D8),
      icon: Icons.warning_amber_rounded,
    ),
    AdviceWarningLevel.high => const _WarningStyle(
      foreground: Color(0xFFA33B32),
      background: Color(0xFFFFE8E5),
      icon: Icons.error_outline_rounded,
    ),
  };
}
