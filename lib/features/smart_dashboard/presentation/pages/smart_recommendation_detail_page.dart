import 'package:flutter/material.dart';
import 'package:krishi_sech/app/theme/app_colors.dart';
import 'package:krishi_sech/features/my_crop/domain/entities/crop.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_asset.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_labels.dart';
import 'package:krishi_sech/features/smart_dashboard/domain/entities/smart_recommendation_snapshot.dart';
import 'package:krishi_sech/features/weather/domain/entities/current_weather.dart';
import 'package:krishi_sech/l10n/l10n.dart';
import 'package:krishi_sech/shared/presentation/widgets/responsive_content.dart';

enum SmartRecommendationDetailType { irrigation, fertilizer, diseaseRisk }

class SmartRecommendationDetailArguments {
  const SmartRecommendationDetailArguments({
    required this.type,
    required this.snapshot,
    required this.diseaseSeverity,
    this.crop,
    this.weather,
  });

  final SmartRecommendationDetailType type;
  final SmartRecommendationSnapshot snapshot;
  final String diseaseSeverity;
  final Crop? crop;
  final CurrentWeather? weather;
}

class SmartRecommendationDetailPage extends StatelessWidget {
  const SmartRecommendationDetailPage({required this.arguments, super.key});

  final SmartRecommendationDetailArguments arguments;

  @override
  Widget build(BuildContext context) {
    final content = _DetailContent.from(context, arguments);
    return Scaffold(
      backgroundColor: AppColors.paleGreen,
      appBar: AppBar(
        title: Text(context.l10n.smartRecommendationDetails),
        backgroundColor: AppColors.paleGreen,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: ResponsiveContent(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _RecommendationHero(arguments: arguments, content: content),
                const SizedBox(height: 14),
                if (!content.available)
                  const _UnavailableCard()
                else ...[
                  _ActionCard(content: content),
                  if (content.details.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    _DetailsCard(rows: content.details),
                  ],
                  if (arguments.crop != null) ...[
                    const SizedBox(height: 14),
                    _CropContextCard(crop: arguments.crop!),
                  ],
                  if (arguments.weather != null) ...[
                    const SizedBox(height: 14),
                    _WeatherContextCard(weather: arguments.weather!),
                  ],
                  const SizedBox(height: 14),
                  _SourceCard(fromCache: arguments.snapshot.fromCache),
                  if (arguments.type ==
                      SmartRecommendationDetailType.diseaseRisk) ...[
                    const SizedBox(height: 14),
                    const _DiseaseCautionCard(),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RecommendationHero extends StatelessWidget {
  const _RecommendationHero({required this.arguments, required this.content});

  final SmartRecommendationDetailArguments arguments;
  final _DetailContent content;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFFE4F5E7), Color(0xFFF7FCF7)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(24),
    ),
    child: Row(
      children: [
        Container(
          width: 78,
          height: 78,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(20),
          ),
          child: arguments.crop == null
              ? Icon(content.icon, color: content.color, size: 40)
              : Image.asset(
                  cropAssetPath(arguments.crop!.kind),
                  fit: BoxFit.contain,
                ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                content.title,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: AppColors.primaryDark,
                  fontWeight: FontWeight.w800,
                  height: 1.15,
                ),
              ),
              if (arguments.crop != null) ...[
                const SizedBox(height: 5),
                Text(
                  cropKindLabel(context, arguments.crop!),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              _StatusPill(
                label: content.status,
                color: content.color,
                warning: content.warning,
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({required this.content});
  final _DetailContent content;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: content.color.withValues(alpha: 0.11),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(content.icon, color: content.color),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.smartCurrentRecommendation,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  content.action,
                  key: const Key('smart_recommendation_action'),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w800,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _DetailsCard extends StatelessWidget {
  const _DetailsCard({required this.rows});
  final List<_DetailRowData> rows;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      child: Column(
        children: [
          for (var index = 0; index < rows.length; index++) ...[
            _DetailRow(data: rows[index]),
            if (index != rows.length - 1) const Divider(height: 1),
          ],
        ],
      ),
    ),
  );
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.data});
  final _DetailRowData data;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 13),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(data.icon, size: 21, color: AppColors.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            data.label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            data.value,
            textAlign: TextAlign.end,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );
}

class _CropContextCard extends StatelessWidget {
  const _CropContextCard({required this.crop});
  final Crop crop;

  @override
  Widget build(BuildContext context) => _ContextCard(
    icon: Icons.eco_outlined,
    title: context.l10n.smartCropContext,
    children: [
      _ContextValue(
        label: context.l10n.cropName,
        value: cropKindLabel(context, crop),
      ),
      _ContextValue(
        label: context.l10n.currentGrowthStage,
        value: growthStageLabel(context, crop.growthStage),
      ),
      _ContextValue(
        label: context.l10n.healthStatus,
        value: cropHealthLabel(context, crop.health),
      ),
    ],
  );
}

class _WeatherContextCard extends StatelessWidget {
  const _WeatherContextCard({required this.weather});
  final CurrentWeather weather;

  @override
  Widget build(BuildContext context) => _ContextCard(
    icon: Icons.cloud_outlined,
    title: context.l10n.smartWeatherContext,
    children: [
      _ContextValue(
        label: context.l10n.smartTemperature,
        value: '${weather.temperatureCelsius.round()}°C',
      ),
      _ContextValue(
        label: context.l10n.humidity,
        value: '${weather.humidityPercent}%',
      ),
      _ContextValue(
        label: context.l10n.windSpeed,
        value: '${weather.windSpeedKmh.round()} km/h',
      ),
      if (weather.rainProbabilityPercent != null)
        _ContextValue(
          label: context.l10n.rainProbability,
          value: '${weather.rainProbabilityPercent}%',
        ),
    ],
  );
}

class _ContextCard extends StatelessWidget {
  const _ContextCard({
    required this.icon,
    required this.title,
    required this.children,
  });
  final IconData icon;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primary, size: 22),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(spacing: 10, runSpacing: 10, children: children),
        ],
      ),
    ),
  );
}

class _ContextValue extends StatelessWidget {
  const _ContextValue({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 128),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: AppColors.lightGreen.withValues(alpha: 0.7),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelSmall),
        const SizedBox(height: 3),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
      ],
    ),
  );
}

class _SourceCard extends StatelessWidget {
  const _SourceCard({required this.fromCache});
  final bool fromCache;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.78),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        Icon(
          fromCache ? Icons.offline_pin_outlined : Icons.verified_outlined,
          color: AppColors.primary,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            fromCache
                ? context.l10n.smartSavedRecommendationSource
                : context.l10n.smartCurrentRecommendationSource,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

class _DiseaseCautionCard extends StatelessWidget {
  const _DiseaseCautionCard();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF7E8),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.info_outline, color: AppColors.warning),
        const SizedBox(width: 10),
        Expanded(child: Text(context.l10n.smartDiseaseRiskNotDiagnosis)),
      ],
    ),
  );
}

class _UnavailableCard extends StatelessWidget {
  const _UnavailableCard();

  @override
  Widget build(BuildContext context) => Card(
    key: const Key('smart_recommendation_unavailable'),
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(22),
      child: Column(
        children: [
          const Icon(Icons.cloud_off_outlined, size: 38),
          const SizedBox(height: 10),
          Text(
            context.l10n.smartDataUnavailable,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            context.l10n.smartRecommendationUnavailableMessage,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
  );
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.color,
    required this.warning,
  });
  final String label;
  final Color color;
  final bool warning;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      style: TextStyle(color: color, fontWeight: FontWeight.w800),
    ),
  );
}

class _DetailContent {
  const _DetailContent({
    required this.title,
    required this.status,
    required this.action,
    required this.icon,
    required this.color,
    required this.warning,
    required this.available,
    required this.details,
  });

  final String title;
  final String status;
  final String action;
  final IconData icon;
  final Color color;
  final bool warning;
  final bool available;
  final List<_DetailRowData> details;

  factory _DetailContent.from(
    BuildContext context,
    SmartRecommendationDetailArguments arguments,
  ) {
    final date = MaterialLocalizations.of(context).formatMediumDate;
    switch (arguments.type) {
      case SmartRecommendationDetailType.irrigation:
        final value = arguments.snapshot.irrigation;
        return _DetailContent(
          title: context.l10n.smartIrrigationRecommendation,
          status: value == null
              ? context.l10n.smartDataUnavailable
              : context.l10n.smartReady,
          action: value == null
              ? context.l10n.smartDataUnavailable
              : value.required
              ? context.l10n.smartIrrigationRequired(value.quantityLiters)
              : context.l10n.smartNoIrrigation,
          icon: Icons.water_drop_outlined,
          color: AppColors.primary,
          warning: value == null,
          available: value != null,
          details: value == null
              ? const []
              : [
                  if (value.required)
                    _DetailRowData(
                      icon: Icons.water_outlined,
                      label: context.l10n.smartRecommendationQuantity,
                      value: '${value.quantityLiters} L/acre',
                    ),
                  _DetailRowData(
                    icon: Icons.agriculture_outlined,
                    label: context.l10n.irrigationMethod,
                    value: value.method,
                  ),
                  _DetailRowData(
                    icon: Icons.schedule_outlined,
                    label: context.l10n.smartRecommendationTiming,
                    value: date(value.nextDate),
                  ),
                  _DetailRowData(
                    icon: Icons.analytics_outlined,
                    label: context.l10n.smartRecommendationConfidence,
                    value: '${(value.confidence * 100).round()}%',
                  ),
                ],
        );
      case SmartRecommendationDetailType.fertilizer:
        final value = arguments.snapshot.fertilizer;
        return _DetailContent(
          title: context.l10n.smartFertilizerRecommendation,
          status: value == null
              ? context.l10n.smartDataUnavailable
              : context.l10n.smartReady,
          action: value?.name ?? context.l10n.smartDataUnavailable,
          icon: Icons.compost_outlined,
          color: AppColors.primary,
          warning: value == null,
          available: value != null,
          details: value == null
              ? const []
              : [
                  _DetailRowData(
                    icon: Icons.scale_outlined,
                    label: context.l10n.smartRecommendationQuantity,
                    value: value.quantity,
                  ),
                  _DetailRowData(
                    icon: Icons.schedule_outlined,
                    label: context.l10n.smartRecommendationTiming,
                    value: date(value.nextDate),
                  ),
                  _DetailRowData(
                    icon: Icons.analytics_outlined,
                    label: context.l10n.smartRecommendationConfidence,
                    value: '${(value.confidence * 100).round()}%',
                  ),
                ],
        );
      case SmartRecommendationDetailType.diseaseRisk:
        final severity = arguments.diseaseSeverity;
        final high = severity == 'high';
        final medium = severity == 'medium';
        final label = high
            ? context.l10n.smartRiskHigh
            : medium
            ? context.l10n.smartRiskMedium
            : context.l10n.smartRiskLow;
        return _DetailContent(
          title: context.l10n.smartDiseaseRisk,
          status: high || medium
              ? context.l10n.smartNeedsAttention
              : context.l10n.smartReady,
          action: label,
          icon: Icons.health_and_safety_outlined,
          color: high
              ? Colors.red.shade700
              : medium
              ? AppColors.warning
              : AppColors.primary,
          warning: high || medium,
          available: true,
          details: [
            _DetailRowData(
              icon: Icons.monitor_heart_outlined,
              label: context.l10n.healthStatus,
              value: label,
            ),
          ],
        );
    }
  }
}

class _DetailRowData {
  const _DetailRowData({
    required this.icon,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final String label;
  final String value;
}
