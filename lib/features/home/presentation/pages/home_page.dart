import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:krishi_sech/app/theme/app_motion.dart';
import 'package:flutter/services.dart';
import 'package:krishi_sech/app/router/app_routes.dart';
import 'package:krishi_sech/app/theme/app_colors.dart';
import 'package:krishi_sech/core/config/app_environment.dart';
import 'package:krishi_sech/core/localization/app_language.dart';
import 'package:krishi_sech/core/network/api_config.dart';
import 'package:krishi_sech/features/disease_scan/data/datasources/local_disease_diagnosis_store.dart';
import 'package:krishi_sech/features/location/data/services/location_service.dart';
import 'package:krishi_sech/features/location/domain/entities/farm_location.dart';
import 'package:krishi_sech/features/location/presentation/location_scope.dart';
import 'package:krishi_sech/features/login/presentation/auth_scope.dart';
import 'package:krishi_sech/features/home/presentation/widgets/home_hero_carousel.dart';
import 'package:krishi_sech/features/home/presentation/widgets/sponsored_ads_carousel.dart';
import 'package:krishi_sech/features/my_crop/domain/entities/crop.dart';
import 'package:krishi_sech/features/my_crop/domain/entities/crop_task.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_labels.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_scope.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_task_labels.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_task_scope.dart';
import 'package:krishi_sech/features/notifications/presentation/widgets/home_notification_bell.dart';
import 'package:krishi_sech/features/seasonal_advice/presentation/controllers/seasonal_advice_controller.dart';
import 'package:krishi_sech/features/seasonal_advice/presentation/seasonal_advice_content.dart';
import 'package:krishi_sech/features/seasonal_advice/presentation/seasonal_advice_scope.dart';
import 'package:krishi_sech/features/smart_dashboard/data/datasources/remote_smart_recommendation_data_source.dart';
import 'package:krishi_sech/features/smart_dashboard/data/datasources/smart_recommendation_cache.dart';
import 'package:krishi_sech/features/smart_dashboard/data/repositories/smart_recommendation_repository.dart';
import 'package:krishi_sech/features/smart_dashboard/presentation/controllers/smart_recommendation_controller.dart';
import 'package:krishi_sech/features/smart_dashboard/presentation/widgets/smart_farming_dashboard.dart';
import 'package:krishi_sech/features/weather/presentation/controllers/weather_controller.dart';
import 'package:krishi_sech/features/weather/presentation/weather_scope.dart';
import 'package:krishi_sech/l10n/l10n.dart';
import 'package:krishi_sech/shared/presentation/widgets/responsive_content.dart';
import 'package:krishi_sech/shared/presentation/widgets/section_header.dart';
import 'package:krishi_sech/shared/presentation/widgets/app_pressable.dart';
import 'package:krishi_sech/features/profile/presentation/profile_scope.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  SmartRecommendationController? _smartController;
  String? _smartLanguage;
  Future<void>? _refreshInFlight;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _smartController ??= SmartRecommendationController(
      SmartRecommendationRepository(
        RemoteSmartRecommendationDataSource(
          baseUrl: ApiConfig.baseUrl,
          accessTokenProvider: ({bool forceRefresh = false}) async =>
              AuthScope.maybeOf(
                context,
              )?.getAccessToken(forceRefresh: forceRefresh),
        ),
        SmartRecommendationCache(),
        LocalDiseaseDiagnosisStore(),
      ),
    );
    final language = AppLanguageCatalog.serviceCodeFor(
      Localizations.localeOf(context).languageCode,
    );
    if (_smartLanguage != language) {
      _smartLanguage = language;
      unawaited(_smartController!.refresh(language));
    }
  }

  Future<void> _refreshHome() async {
    if (_refreshInFlight != null) return _refreshInFlight!;
    final refresh = Future.wait([
      WeatherScope.of(context).refresh(),
      CropScope.of(context).refresh(),
      CropTaskScope.of(context).refresh(),
      _smartController!.refresh(
        AppLanguageCatalog.serviceCodeFor(
          Localizations.localeOf(context).languageCode,
        ),
      ),
    ]);
    _refreshInFlight = refresh;
    try {
      await refresh;
    } finally {
      _refreshInFlight = null;
    }
  }

  @override
  void dispose() {
    _smartController?.dispose();
    super.dispose();
  }

  Future<void> _showLocationSheet() {
    return AppMotion.showBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.65,
      ),
      builder: (_) => const LocationBottomSheet(),
    );
  }

  Future<void> _showHomeMenu() => AppMotion.showBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (_) => const _HomeMenuSheet(),
  );

  @override
  Widget build(BuildContext context) {
    final weatherController = WeatherScope.of(context);
    final cropController = CropScope.of(context);
    final cropTaskController = CropTaskScope.of(context);
    final crops = cropController.crops;
    final activeCrops = crops
        .where((crop) => crop.growthStage != GrowthStage.harvested)
        .toList(growable: false);
    final currentCrop = activeCrops.isNotEmpty
        ? activeCrops.first
        : crops.isNotEmpty
        ? crops.first
        : null;
    final marketPrices = [
      _MarketItem(context.l10n.wheat, '₹2,425', '+1.8%', Icons.grass),
      _MarketItem(context.l10n.mustard, '₹5,680', '+0.9%', Icons.local_florist),
      _MarketItem(context.l10n.tomato, '₹2,100', '-1.2%', Icons.eco),
    ];
    final tasks = cropTaskController.todaysTasks;
    final services = [
      _ServiceItem(
        context.l10n.cropDoctor,
        _serviceSupportingText(context, _ServiceKind.cropDoctor),
        Icons.health_and_safety_rounded,
        const Color(0xFFE7F6EC),
        const Color(0xFF1E7A45),
        _ServiceKind.cropDoctor,
      ),
      _ServiceItem(
        context.l10n.weather,
        _serviceSupportingText(context, _ServiceKind.weather),
        Icons.wb_cloudy_rounded,
        const Color(0xFFE8F3FC),
        const Color(0xFF2673A8),
        _ServiceKind.weather,
      ),
      _ServiceItem(
        context.l10n.mandiRates,
        _serviceSupportingText(context, _ServiceKind.mandi),
        Icons.trending_up_rounded,
        const Color(0xFFFFF2DC),
        const Color(0xFF9A6500),
        _ServiceKind.mandi,
      ),
      _ServiceItem(
        context.l10n.farmTips,
        _serviceSupportingText(context, _ServiceKind.tips),
        Icons.tips_and_updates_rounded,
        const Color(0xFFF0ECFA),
        const Color(0xFF6D51A5),
        _ServiceKind.tips,
      ),
    ];
    final sponsoredAds = _developmentSponsoredAdvertisements(context);

    return SafeArea(
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF7FBF7), Colors.white],
            stops: [0, 0.26],
          ),
        ),
        child: RefreshIndicator(
          onRefresh: _refreshHome,
          child: CustomScrollView(
            key: const Key('home_scroll_view'),
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: ResponsiveContent(
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _HomeHeader(
                        onMenu: _showHomeMenu,
                        onLocation: _showLocationSheet,
                      ),
                      const SizedBox(height: 20),
                      const _GreetingSection(),
                      if (sponsoredAds.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        SponsoredAdsCarousel(
                          advertisements: sponsoredAds,
                          sponsoredLabel: _sponsoredLabel(context),
                        ),
                      ],
                      const SizedBox(height: 14),
                      const HomeWeatherCard(),
                      const SizedBox(height: 16),
                      const _FarmingBanner(),
                      const SizedBox(height: 16),
                      const _AiAssistantCard(),
                      const SizedBox(height: 20),
                      _HomeSectionHeader(
                        title: context.l10n.myCrops,
                        actionLabel: context.l10n.viewAll,
                        onAction: () =>
                            Navigator.of(context).pushNamed(AppRoutes.myCrop),
                        secondaryLabel: context.l10n.addCrop,
                        onSecondary: () =>
                            Navigator.of(context).pushNamed(AppRoutes.addCrop),
                      ),
                      const SizedBox(height: 12),
                      if (crops.isEmpty)
                        const _CropPreviewEmptyState()
                      else
                        _HorizontalList(
                          height: 176,
                          itemCount: crops.length,
                          itemBuilder: (index) => _CropCard(crop: crops[index]),
                        ),
                      const SizedBox(height: 20),
                      SectionHeader(
                        title: context.l10n.marketPrices,
                        action: context.l10n.viewMandi,
                        onAction: () =>
                            Navigator.of(context).pushNamed(AppRoutes.market),
                      ),
                      const SizedBox(height: 8),
                      _MarketPricesCard(items: marketPrices),
                      const SizedBox(height: 20),
                      SectionHeader(
                        title: context.l10n.todaysTasks,
                        action: context.l10n.viewCalendar,
                        onAction: () => Navigator.of(
                          context,
                        ).pushNamed(AppRoutes.cropCalendar),
                      ),
                      const SizedBox(height: 8),
                      if (tasks.isEmpty)
                        const _TasksEmptyState()
                      else
                        ...tasks.map(
                          (task) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _TaskCard(
                              task: task,
                              cropName:
                                  cropController.cropById(task.cropId) == null
                                  ? ''
                                  : cropKindLabel(
                                      context,
                                      cropController.cropById(task.cropId)!,
                                    ),
                              onChanged: () =>
                                  cropTaskController.toggleCompleted(task.id),
                            ),
                          ),
                        ),
                      const SizedBox(height: 16),
                      SectionHeader(title: context.l10n.quickServices),
                      const SizedBox(height: 8),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          return GridView.builder(
                            key: const Key('home_quick_services_grid'),
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: services.length,
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  crossAxisSpacing: 10,
                                  mainAxisSpacing: 10,
                                  childAspectRatio: constraints.maxWidth < 330
                                      ? 1.62
                                      : 1.85,
                                ),
                            itemBuilder: (context, index) {
                              return _ServiceCard(service: services[index]);
                            },
                          );
                        },
                      ),
                      const SizedBox(height: 20),
                      SmartFarmingDashboard(
                        controller: _smartController!,
                        weather: weatherController.weather,
                        tasks: tasks,
                        currentCrop: currentCrop,
                      ),
                      const SizedBox(height: 6),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.onMenu, required this.onLocation});

  final VoidCallback onMenu;
  final VoidCallback onLocation;

  @override
  Widget build(BuildContext context) {
    final locationController = LocationScope.of(context);

    final profileController = ProfileScope.maybeOf(context);
    final photoPath = profileController?.user?.profilePhotoPath;
    return Row(
      children: [
        AppPressable(
          haptic: AppPressableHaptic.selection,
          child: IconButton.filledTonal(
            key: const Key('home_menu_button'),
            onPressed: onMenu,
            tooltip: MaterialLocalizations.of(context).openAppDrawerTooltip,
            style: IconButton.styleFrom(
              minimumSize: const Size.square(48),
              backgroundColor: Colors.white,
              foregroundColor: AppColors.primaryDark,
            ),
            icon: const Icon(Icons.menu_rounded),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: AppPressable(
            key: const Key('home_location_area'),
            haptic: AppPressableHaptic.selection,
            onTap: onLocation,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.yourLocation,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                Row(
                  children: [
                    Flexible(
                      child: AnimatedBuilder(
                        animation: locationController,
                        builder: (context, _) => Text(
                          locationController.location?.displayName ??
                              context.l10n.locationNotSelected,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    const SizedBox(width: 3),
                    const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 19,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 4),
        const HomeNotificationBell(),
        const SizedBox(width: 4),
        _HomeAvatar(
          photoPath: photoPath,
          onTap: () => Navigator.of(context).pushNamed(AppRoutes.profile),
        ),
      ],
    );
  }
}

class _HomeAvatar extends StatelessWidget {
  const _HomeAvatar({required this.photoPath, required this.onTap});

  final String? photoPath;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final file = photoPath == null ? null : File(photoPath!);
    final imageAvailable = file != null && file.existsSync();
    return AppPressable(
      onTap: onTap,
      child: Container(
        width: 46,
        height: 46,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.18)),
        ),
        child: ClipOval(
          child: imageAvailable
              ? Image.file(
                  file,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const _AvatarFallback(),
                )
              : const _AvatarFallback(),
        ),
      ),
    );
  }
}

class _AvatarFallback extends StatelessWidget {
  const _AvatarFallback();

  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: AppColors.lightGreen,
    child: Icon(Icons.person_rounded, color: AppColors.primary, size: 27),
  );
}

class _HomeMenuSheet extends StatelessWidget {
  const _HomeMenuSheet();

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.eco_outlined, context.l10n.navMyCrops, AppRoutes.myCrop),
      (
        Icons.auto_awesome_outlined,
        context.l10n.navAiAssistant,
        AppRoutes.aiAssistant,
      ),
      (Icons.storefront_outlined, context.l10n.navMarket, AppRoutes.market),
      (
        Icons.person_outline_rounded,
        context.l10n.navProfile,
        AppRoutes.profile,
      ),
    ];
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Krishi Sech',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 10),
            for (final item in items)
              ListTile(
                minTileHeight: 52,
                leading: Icon(item.$1, color: AppColors.primary),
                title: Text(
                  item.$2,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.of(context).pop();
                  Navigator.of(context).pushNamed(item.$3);
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _HomeSectionHeader extends StatelessWidget {
  const _HomeSectionHeader({
    required this.title,
    required this.actionLabel,
    required this.onAction,
    required this.secondaryLabel,
    required this.onSecondary,
  });

  final String title;
  final String actionLabel;
  final VoidCallback onAction;
  final String secondaryLabel;
  final VoidCallback onSecondary;

  @override
  Widget build(BuildContext context) {
    final titleWidget = Text(
      title,
      style: Theme.of(context).textTheme.titleLarge?.copyWith(
        color: AppColors.primaryDark,
        fontWeight: FontWeight.w800,
      ),
    );
    final actions = Wrap(
      alignment: WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 2,
      children: [
        AppPressable(
          haptic: AppPressableHaptic.selection,
          child: TextButton(onPressed: onAction, child: Text(actionLabel)),
        ),
        AppPressable(
          haptic: AppPressableHaptic.selection,
          child: FilledButton.tonalIcon(
            key: const Key('home_header_add_crop'),
            onPressed: onSecondary,
            style: FilledButton.styleFrom(
              minimumSize: const Size(48, 44),
              padding: const EdgeInsets.symmetric(horizontal: 10),
            ),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: Text(secondaryLabel),
          ),
        ),
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 330) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              titleWidget,
              SizedBox(width: constraints.maxWidth, child: actions),
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: titleWidget),
            actions,
          ],
        );
      },
    );
  }
}

@visibleForTesting
class LocationBottomSheet extends StatefulWidget {
  const LocationBottomSheet({
    super.key,
    this.environment = AppEnvironment.appEnv,
  });

  final String environment;

  @override
  State<LocationBottomSheet> createState() => _LocationBottomSheetState();
}

class _LocationBottomSheetState extends State<LocationBottomSheet> {
  bool _refreshing = false;
  LocationFailureType? _locationFailure;

  Future<void> _refreshLocation() async {
    final controller = LocationScope.of(context);
    setState(() {
      _refreshing = true;
      _locationFailure = null;
    });

    final failure = await controller.detectCurrentLocation(force: true);
    if (mounted) {
      setState(() {
        _refreshing = false;
        _locationFailure = failure;
      });
    }
  }

  Future<void> _openManualSelection() async {
    final controller = LocationScope.of(context);
    final locationBefore = controller.location;
    await Navigator.of(context).pushNamed(AppRoutes.manualLocation);
    if (mounted && !identical(locationBefore, controller.location)) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = LocationScope.of(context);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: SingleChildScrollView(
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: AnimatedBuilder(
                animation: controller,
                builder: (context, _) {
                  final location = controller.location;
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        context.l10n.yourLocationTitle,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const CircleAvatar(
                            radius: 24,
                            backgroundColor: AppColors.lightGreen,
                            child: Icon(
                              Icons.my_location,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 13),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  location?.displayName ??
                                      context.l10n.locationNotSelected,
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  location == null
                                      ? context.l10n.locationPermissionHint
                                      : location.accuracyMeters == null
                                      ? context.l10n.usingSavedLocation
                                      : context.l10n.locationAccuracy(
                                          location.accuracyMeters!.round(),
                                        ),
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onSurfaceVariant,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (location != null) ...[
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _LocationDetail(
                                label: context.l10n.city,
                                value: location.city,
                              ),
                            ),
                            Expanded(
                              child: _LocationDetail(
                                label: context.l10n.district,
                                value: location.district,
                              ),
                            ),
                            Expanded(
                              child: _LocationDetail(
                                label: context.l10n.state,
                                value: location.state,
                              ),
                            ),
                          ],
                        ),
                        if (AppEnvironment.locationDebugEnabledFor(
                              widget.environment,
                            ) &&
                            location.latitude != null &&
                            location.longitude != null) ...[
                          const SizedBox(height: 16),
                          _LocationDebugSection(location: location),
                        ],
                      ],
                      if (_locationFailure != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _locationFailureMessage(context, _locationFailure!),
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                        if (_locationFailure ==
                                LocationFailureType.serviceDisabled ||
                            _locationFailure ==
                                LocationFailureType.reducedAccuracy ||
                            _locationFailure ==
                                LocationFailureType.permissionPermanentlyDenied)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton(
                              onPressed: () {
                                if (_locationFailure ==
                                    LocationFailureType.serviceDisabled) {
                                  controller.openLocationSettings();
                                } else {
                                  controller.openAppSettings();
                                }
                              },
                              child: Text(
                                _locationFailure ==
                                        LocationFailureType.serviceDisabled
                                    ? context.l10n.openLocationSettings
                                    : context.l10n.openAppSettings,
                              ),
                            ),
                          ),
                      ],
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        key: const Key('refresh_current_location'),
                        onPressed: _refreshing ? null : _refreshLocation,
                        icon: _refreshing
                            ? const SizedBox.square(
                                dimension: 17,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.gps_fixed),
                        label: Text(context.l10n.refreshCurrentLocation),
                      ),
                      const SizedBox(height: 8),
                      ListTile(
                        key: const Key('add_change_location'),
                        onTap: _openManualSelection,
                        contentPadding: EdgeInsets.zero,
                        leading: const CircleAvatar(
                          backgroundColor: AppColors.lightGreen,
                          child: Icon(
                            Icons.add_location_alt_outlined,
                            color: AppColors.primary,
                          ),
                        ),
                        title: Text(
                          context.l10n.addChangeLocation,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String _locationFailureMessage(
  BuildContext context,
  LocationFailureType failure,
) {
  return switch (failure) {
    LocationFailureType.serviceDisabled =>
      context.l10n.locationServicesDisabled,
    LocationFailureType.reducedAccuracy => context.l10n.preciseLocationRequired,
    LocationFailureType.permissionPermanentlyDenied =>
      context.l10n.locationPermissionPermanentlyDenied,
    LocationFailureType.detectionTimedOut =>
      context.l10n.locationDetectionTimedOut,
    LocationFailureType.addressUnavailable =>
      context.l10n.locationAddressUnavailable,
    LocationFailureType.permissionDenied => context.l10n.locationDeniedFriendly,
  };
}

class _LocationDebugSection extends StatelessWidget {
  const _LocationDebugSection({required this.location});

  final FarmLocation location;

  Future<void> _copyCoordinates(BuildContext context) async {
    final coordinates = '${location.latitude}, ${location.longitude}';
    await Clipboard.setData(ClipboardData(text: coordinates));
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Coordinates copied')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = <(String, String)>[
      ('Latitude', location.latitude!.toStringAsFixed(7)),
      ('Longitude', location.longitude!.toStringAsFixed(7)),
      (
        'Accuracy',
        location.accuracyMeters == null
            ? 'Unavailable'
            : '${location.accuracyMeters!.toStringAsFixed(1)} m',
      ),
      (
        'GPS timestamp',
        location.gpsTimestamp?.toIso8601String() ?? 'Unavailable',
      ),
      ('Detected locality', location.detectedLocality ?? location.city),
      ('Detected district', location.district),
      ('Detected state', location.state),
      ('Full formatted address', location.fullAddress ?? location.displayName),
    ];

    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Location debug',
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            for (final row in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Text(
                  '${row.$1}: ${row.$2}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            const SizedBox(height: 4),
            OutlinedButton.icon(
              key: const Key('copy_location_coordinates'),
              onPressed: () => _copyCoordinates(context),
              icon: const Icon(Icons.copy, size: 18),
              label: const Text('Copy Coordinates'),
            ),
          ],
        ),
      ),
    );
  }
}

class _LocationDetail extends StatelessWidget {
  const _LocationDetail({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _GreetingSection extends StatelessWidget {
  const _GreetingSection();

  @override
  Widget build(BuildContext context) {
    final name =
        ProfileScope.maybeOf(context)?.greetingName ?? context.l10n.farmer;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n.goodMorning,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '$name! 👋',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            color: AppColors.primaryDark,
            fontWeight: FontWeight.w900,
            height: 1.12,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          context.l10n.productiveFarm,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class HomeWeatherCard extends StatelessWidget {
  const HomeWeatherCard({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = WeatherScope.of(context);
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: AnimatedBuilder(
          animation: controller,
          builder: (context, _) {
            final weather = controller.weather;
            final isLoading = controller.status == WeatherStatus.loading;
            final hasError = controller.status == WeatherStatus.error;
            final cached = controller.isUsingCachedData;
            final temperature = weather == null
                ? '--°C'
                : '${weather.temperatureCelsius.round()}°C';
            final condition = weather != null
                ? _weatherCondition(context, weather.weatherCode)
                : hasError
                ? kDebugMode && controller.errorReason != null
                      ? controller.errorReason!
                      : context.l10n.weatherUnavailable
                : isLoading
                ? context.l10n.loadingWeather
                : weather == null
                ? context.l10n.weatherLocationRequired
                : context.l10n.weatherUnavailable;
            final details = weather == null
                ? (hasError ? context.l10n.pullToRefresh : '')
                : context.l10n.humidityWindValues(
                    weather.humidityPercent,
                    weather.windSpeedKmh.round(),
                  );

            final VoidCallback? onTap = isLoading
                ? null
                : weather == null
                ? controller.refresh
                : () =>
                      Navigator.of(context).pushNamed(AppRoutes.weatherDetails);

            return AppPressable(
              key: const Key('weather_card'),
              enabled: onTap != null,
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Container(
                      width: 62,
                      height: 62,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF4D6),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Icon(
                        Icons.wb_sunny_outlined,
                        color: AppColors.warning,
                        size: 36,
                      ),
                    ),
                    const ColoredBox(
                      key: Key('weather_card_empty_space'),
                      color: Colors.transparent,
                      child: SizedBox(width: 16, height: 62),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final temperatureText = Text(
                                key: const Key('weather_temperature'),
                                temperature,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.headlineSmall
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              );
                              final conditionText = Text(
                                condition,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              );
                              if (constraints.maxWidth < 150) {
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [temperatureText, conditionText],
                                );
                              }
                              return Row(
                                children: [
                                  Flexible(child: temperatureText),
                                  const SizedBox(width: 9),
                                  Expanded(child: conditionText),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 5),
                          LayoutBuilder(
                            builder: (context, constraints) => Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  weather?.rainProbabilityPercent == null
                                      ? details
                                      : '$details • ${context.l10n.rainProbability} ${weather!.rainProbabilityPercent}%',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                if (cached) ...[
                                  const SizedBox(height: 4),
                                  ConstrainedBox(
                                    constraints: BoxConstraints(
                                      maxWidth: constraints.maxWidth,
                                    ),
                                    child: _WeatherBadge(
                                      label: context.l10n.smartOfflineData,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (weather?.updatedAt != null)
                            Text(
                              '${context.l10n.lastUpdated}: ${TimeOfDay.fromDateTime(weather!.updatedAt!.toLocal()).format(context)}',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                        ],
                      ),
                    ),
                    if (isLoading)
                      const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    else
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Semantics(
                            button: true,
                            label: context.l10n.refreshWeather,
                            child: IconButton(
                              key: const Key('weather_refresh_action'),
                              tooltip: context.l10n.refreshWeather,
                              onPressed: controller.refresh,
                              icon: const Icon(Icons.refresh),
                              constraints: const BoxConstraints(
                                minWidth: 48,
                                minHeight: 48,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right,
                            key: Key('weather_card_arrow'),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _WeatherBadge extends StatelessWidget {
  const _WeatherBadge({required this.label});
  final String label;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    decoration: BoxDecoration(
      color: AppColors.lightGreen,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.labelSmall,
    ),
  );
}

String _weatherCondition(BuildContext context, int code) {
  if (code == 0) return context.l10n.weatherClear;
  if (code == 1) return context.l10n.weatherMainlyClear;
  if (code == 2) return context.l10n.partlyCloudy;
  if (code == 3) return context.l10n.weatherOvercast;
  if (code == 45 || code == 48) return context.l10n.weatherFog;
  if (code >= 51 && code <= 57) return context.l10n.weatherDrizzle;
  if (code >= 71 && code <= 77 || code >= 85 && code <= 86) {
    return context.l10n.weatherSnow;
  }
  if (code >= 61 && code <= 82) return context.l10n.weatherRain;
  if (code >= 95) return context.l10n.weatherThunderstorm;
  return context.l10n.weatherUnavailable;
}

class _FarmingBanner extends StatelessWidget {
  const _FarmingBanner();

  @override
  Widget build(BuildContext context) {
    final controller = SeasonalAdviceScope.of(context);
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final advice = controller.advice;
        final isLoading = controller.status == SeasonalAdviceStatus.loading;
        final hasError = controller.status == SeasonalAdviceStatus.error;
        final isReady =
            controller.status == SeasonalAdviceStatus.loaded && advice != null;
        final title = isLoading
            ? context.l10n.loadingAdvice
            : hasError
            ? context.l10n.adviceUnavailable
            : advice?.title(context) ?? context.l10n.adviceLocationRequired;
        final description = isReady
            ? advice.description(context)
            : hasError
            ? context.l10n.pullToRefresh
            : context.l10n.adviceWaitingForWeather;
        void handleTap() =>
            Navigator.of(context).pushNamed(AppRoutes.seasonalAdviceDetails);

        final campaigns = [
          HomeHeroCampaign(
            id: 'seasonal_advice',
            title: _betterFarmingTitle(context),
            subtitle: description,
            contextText: title,
            label: advice?.category(context) ?? context.l10n.seasonalAdvice,
            imageAsset: 'assets/images/splash_farmland.png',
            icon: advice?.icon ?? Icons.agriculture_rounded,
            ctaLabel: isLoading
                ? context.l10n.loadingAdvice
                : _exploreNow(context),
            destination: AppRoutes.seasonalAdviceDetails,
            enabled: !isLoading,
            priority: 30,
          ),
          HomeHeroCampaign(
            id: 'weather_ready',
            title: _weatherReadyTitle(context),
            subtitle: _weatherReadySubtitle(context),
            label: context.l10n.weather,
            imageAsset: 'assets/images/splash_farmland.png',
            icon: Icons.cloud_outlined,
            ctaLabel: _viewWeather(context),
            destination: AppRoutes.weatherDetails,
            priority: 20,
          ),
          HomeHeroCampaign(
            id: 'crop_planning',
            title: _cropPlanningTitle(context),
            subtitle: _cropPlanningSubtitle(context),
            label: context.l10n.myCrops,
            icon: Icons.spa_rounded,
            ctaLabel: context.l10n.viewAll,
            destination: AppRoutes.myCrop,
            priority: 10,
          ),
        ];

        return KeyedSubtree(
          key: const Key('seasonal_advice_card'),
          child: HomeHeroCarousel(
            campaigns: campaigns,
            sponsoredLabel: _sponsored(context),
            onCampaignTap: (campaign) {
              if (campaign.id == 'seasonal_advice') {
                if (!isLoading) handleTap();
                return;
              }
              Navigator.of(context).pushNamed(campaign.destination);
            },
          ),
        );
      },
    );
  }

  String _betterFarmingTitle(BuildContext context) =>
      switch (Localizations.localeOf(context).languageCode) {
        'bn' => 'উন্নত কৃষি, উন্নত ভবিষ্যৎ',
        'hi' => 'बेहतर खेती, बेहतर भविष्य',
        _ => 'Better Farming, Better Future',
      };

  String _exploreNow(BuildContext context) =>
      switch (Localizations.localeOf(context).languageCode) {
        'bn' => 'এখনই দেখুন',
        'hi' => 'अभी देखें',
        _ => 'Explore Now',
      };

  String _weatherReadyTitle(BuildContext context) =>
      switch (Localizations.localeOf(context).languageCode) {
        'bn' => 'আবহাওয়া বুঝে চাষ করুন',
        'hi' => 'मौसम देखकर खेती करें',
        _ => 'Farm with the Weather',
      };

  String _weatherReadySubtitle(BuildContext context) =>
      switch (Localizations.localeOf(context).languageCode) {
        'bn' => 'মাঠের কাজের আগে আজকের আবহাওয়া দেখে নিন।',
        'hi' => 'खेत के काम से पहले आज का मौसम देखें।',
        _ => "Check today's weather before heading to the field.",
      };

  String _viewWeather(BuildContext context) =>
      switch (Localizations.localeOf(context).languageCode) {
        'bn' => 'আবহাওয়া দেখুন',
        'hi' => 'मौसम देखें',
        _ => 'View Weather',
      };

  String _cropPlanningTitle(BuildContext context) =>
      switch (Localizations.localeOf(context).languageCode) {
        'bn' => 'ফসলের কাজ সহজে সামলান',
        'hi' => 'फसल का काम आसानी से संभालें',
        _ => 'Keep Every Crop on Track',
      };

  String _cropPlanningSubtitle(BuildContext context) =>
      switch (Localizations.localeOf(context).languageCode) {
        'bn' => 'ফসলের পর্যায় ও পরবর্তী কাজ এক জায়গায় দেখুন।',
        'hi' => 'फसल की अवस्था और अगला काम एक जगह देखें।',
        _ => 'See crop stages and upcoming farm tasks in one place.',
      };

  String _sponsored(BuildContext context) =>
      switch (Localizations.localeOf(context).languageCode) {
        'bn' => 'স্পনসরড',
        'hi' => 'प्रायोजित',
        _ => 'Sponsored',
      };
}

class _AiAssistantCard extends StatelessWidget {
  const _AiAssistantCard();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: AppPressable(
        key: const Key('home_ai_assistant_card'),
        onTap: () => Navigator.of(context).pushNamed(AppRoutes.aiAssistant),
        child: Ink(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFE9F8EE), Color(0xFFDDF2E5)],
            ),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.13),
            ),
            borderRadius: BorderRadius.circular(24),
          ),
          padding: const EdgeInsets.all(17),
          child: Row(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: AppColors.primaryDark,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.smart_toy_outlined,
                  color: Colors.white,
                  size: 31,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            context.l10n.navAiAssistant,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  color: AppColors.primaryDark,
                                  fontWeight: FontWeight.w900,
                                ),
                          ),
                        ),
                        const SizedBox(width: 7),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            'BETA',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.7,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      context.l10n.askKrishiAiSubtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.arrow_forward_rounded,
                  color: Colors.white,
                  size: 21,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HorizontalList extends StatelessWidget {
  const _HorizontalList({
    required this.height,
    required this.itemCount,
    required this.itemBuilder,
  });

  final double height;
  final int itemCount;
  final Widget Function(int index) itemBuilder;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: itemCount,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, index) => itemBuilder(index),
      ),
    );
  }
}

class _CropPreviewEmptyState extends StatelessWidget {
  const _CropPreviewEmptyState();

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('home_crop_empty_state'),
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
    ),
    child: Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.lightGreen,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(
            Icons.eco_outlined,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Text(
            context.l10n.noCropsYet,
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(width: 8),
        AppPressable(
          haptic: AppPressableHaptic.selection,
          child: OutlinedButton.icon(
            key: const Key('home_add_crop_button'),
            onPressed: () => Navigator.of(context).pushNamed(AppRoutes.addCrop),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(48, 44),
              padding: const EdgeInsets.symmetric(horizontal: 10),
            ),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: Text(context.l10n.addCrop),
          ),
        ),
      ],
    ),
  );
}

class _CropCard extends StatelessWidget {
  const _CropCard({required this.crop});

  final Crop crop;

  @override
  Widget build(BuildContext context) => AppPressable(
    key: ValueKey<String>('home_crop_card_${crop.id}'),
    onTap: () => Navigator.of(
      context,
    ).pushNamed(AppRoutes.cropDetails, arguments: crop.id),
    child: Container(
      width: 254,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 72,
            height: double.infinity,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFE7F6EA), Color(0xFFCFEAD7)],
              ),
              borderRadius: BorderRadius.circular(17),
            ),
            child: Icon(
              _cropIcon(crop.kind),
              color: AppColors.primary,
              size: 38,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  cropKindLabel(context, crop),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.primaryDark,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  growthStageLabel(context, crop.growthStage),
                  maxLines: 1,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: AppColors.primary),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: _healthColor(crop.health).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    cropHealthLabel(context, crop.health),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _healthColor(crop.health),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  cropTaskLabel(context, crop.nextTask),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                ),
                Text(
                  _daysRemaining(context, crop.daysUntilNextTask),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  IconData _cropIcon(CropKind kind) => switch (kind) {
    CropKind.tomato => Icons.local_florist_rounded,
    CropKind.potato || CropKind.onion => Icons.spa_rounded,
    CropKind.other => Icons.eco_rounded,
    _ => Icons.grass_rounded,
  };

  Color _healthColor(CropHealth health) => switch (health) {
    CropHealth.healthy => AppColors.primary,
    CropHealth.moderate => AppColors.warning,
    CropHealth.needsAttention => Colors.red.shade700,
  };

  String _daysRemaining(BuildContext context, int days) =>
      switch (Localizations.localeOf(context).languageCode) {
        'bn' => '$days দিন বাকি',
        'hi' => '$days दिन शेष',
        _ => '$days days remaining',
      };
}

class _MarketPricesCard extends StatelessWidget {
  const _MarketPricesCard({required this.items});

  final List<_MarketItem> items;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Column(
        children: [
          for (var index = 0; index < items.length; index++) ...[
            _MarketPriceRow(item: items[index]),
            if (index != items.length - 1)
              const Divider(height: 1, indent: 66, endIndent: 16),
          ],
        ],
      ),
    );
  }
}

class _MarketPriceRow extends StatelessWidget {
  const _MarketPriceRow({required this.item});

  final _MarketItem item;

  @override
  Widget build(BuildContext context) {
    final isUp = item.change.startsWith('+');
    final trendColor = isUp ? AppColors.primary : Colors.red.shade700;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFE8F6EB), Color(0xFFD5EDD9)],
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(item.icon, color: AppColors.primary, size: 23),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              item.name,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                item.price,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              Container(
                key: Key('home_market_trend_${isUp ? 'up' : 'down'}'),
                margin: const EdgeInsets.only(top: 3),
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: trendColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isUp
                          ? Icons.arrow_upward_rounded
                          : Icons.arrow_downward_rounded,
                      size: 13,
                      color: trendColor,
                    ),
                    const SizedBox(width: 2),
                    Text(
                      context.l10n.priceToday(item.change),
                      style: TextStyle(
                        color: trendColor,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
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
}

class _TasksEmptyState extends StatelessWidget {
  const _TasksEmptyState();

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('home_tasks_empty_state'),
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
    decoration: BoxDecoration(
      color: AppColors.lightGreen.withValues(alpha: 0.7),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(13),
          ),
          child: const Icon(
            Icons.task_alt_rounded,
            color: AppColors.primary,
            size: 25,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _allCaughtUp(context),
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 2),
              Text(
                context.l10n.noTasksToday,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({
    required this.task,
    required this.cropName,
    required this.onChanged,
  });

  final CropTask task;
  final String cropName;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        leading: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: AppColors.lightGreen,
            borderRadius: BorderRadius.circular(15),
          ),
          child: Icon(
            cropTaskReminderIcon(task.type),
            color: AppColors.primary,
          ),
        ),
        title: Text(
          cropTaskReminderLabel(context, task.type),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          [
            if (cropName.isNotEmpty) cropName,
            MaterialLocalizations.of(context).formatMediumDate(task.dueDate),
          ].join(' • '),
        ),
        trailing: AppPressable(
          haptic: AppPressableHaptic.selection,
          child: Checkbox(
            value: task.isCompleted,
            onChanged: (_) => onChanged(),
          ),
        ),
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({required this.service});

  final _ServiceItem service;

  @override
  Widget build(BuildContext context) {
    return AppPressable(
      key: Key('home_quick_service_${service.kind.name}'),
      onTap: () {},
      child: LayoutBuilder(
        builder: (context, constraints) => Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(19),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryDark.withValues(alpha: 0.06),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 9),
          child: Row(
            children: [
              _ServiceIcon(service: service),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      service.label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.08,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      service.supportingText,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 10.5,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
              if (constraints.maxWidth >= 180)
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: service.iconColor.withValues(alpha: 0.72),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ServiceIcon extends StatelessWidget {
  const _ServiceIcon({required this.service});

  final _ServiceItem service;

  @override
  Widget build(BuildContext context) => Container(
    width: 44,
    height: 44,
    decoration: BoxDecoration(
      color: service.iconBackground,
      borderRadius: BorderRadius.circular(15),
    ),
    child: Icon(service.icon, color: service.iconColor, size: 26),
  );
}

class _MarketItem {
  const _MarketItem(this.name, this.price, this.change, this.icon);

  final String name;
  final String price;
  final String change;
  final IconData icon;
}

class _ServiceItem {
  const _ServiceItem(
    this.label,
    this.supportingText,
    this.icon,
    this.iconBackground,
    this.iconColor,
    this.kind,
  );

  final String label;
  final String supportingText;
  final IconData icon;
  final Color iconBackground;
  final Color iconColor;
  final _ServiceKind kind;
}

enum _ServiceKind { cropDoctor, weather, mandi, tips }

String _serviceSupportingText(BuildContext context, _ServiceKind kind) {
  final language = Localizations.localeOf(context).languageCode;
  return switch ((language, kind)) {
    ('bn', _ServiceKind.cropDoctor) => 'ফসলের স্বাস্থ্য দেখুন',
    ('bn', _ServiceKind.weather) => 'পূর্বাভাস ও সতর্কতা',
    ('bn', _ServiceKind.mandi) => 'সর্বশেষ দাম',
    ('bn', _ServiceKind.tips) => 'স্মার্ট পরামর্শ',
    ('hi', _ServiceKind.cropDoctor) => 'फसल की सेहत जाँचें',
    ('hi', _ServiceKind.weather) => 'पूर्वानुमान और चेतावनी',
    ('hi', _ServiceKind.mandi) => 'नवीनतम भाव',
    ('hi', _ServiceKind.tips) => 'स्मार्ट सलाह',
    (_, _ServiceKind.cropDoctor) => 'Check crop health',
    (_, _ServiceKind.weather) => 'Forecast & alerts',
    (_, _ServiceKind.mandi) => 'Latest prices',
    (_, _ServiceKind.tips) => 'Smart advice',
  };
}

String _allCaughtUp(BuildContext context) =>
    switch (Localizations.localeOf(context).languageCode) {
      'bn' => 'আজকের সব কাজ শেষ',
      'hi' => 'आज के सभी काम पूरे हैं',
      _ => "You're all caught up",
    };

List<SponsoredAdvertisement> _developmentSponsoredAdvertisements(
  BuildContext context,
) {
  if (!AppEnvironment.developmentDemoLoginEnabled) return const [];
  final language = Localizations.localeOf(context).languageCode;
  String preview(String category) => switch (language) {
    'bn' => '$category বিজ্ঞাপন প্রিভিউ',
    'hi' => '$category विज्ञापन पूर्वावलोकन',
    _ => '$category advertisement preview',
  };
  final seeds = switch (language) {
    'bn' => 'বীজ',
    'hi' => 'बीज',
    _ => 'Seeds',
  };
  final fertilizer = switch (language) {
    'bn' => 'সার',
    'hi' => 'उर्वरक',
    _ => 'Fertilizer',
  };
  final equipment = switch (language) {
    'bn' => 'কৃষি সরঞ্জাম',
    'hi' => 'कृषि उपकरण',
    _ => 'Farm equipment',
  };

  return [
    SponsoredAdvertisement(
      id: 'seeds_preview',
      advertiserName: preview(seeds),
      accessibilityLabel: preview(seeds),
      fallbackIcon: Icons.grass_rounded,
      fallbackColor: const Color(0xFF287A45),
      priority: 30,
    ),
    SponsoredAdvertisement(
      id: 'fertilizer_preview',
      advertiserName: preview(fertilizer),
      accessibilityLabel: preview(fertilizer),
      fallbackIcon: Icons.compost_rounded,
      fallbackColor: const Color(0xFF8A681F),
      priority: 20,
    ),
    SponsoredAdvertisement(
      id: 'equipment_preview',
      advertiserName: preview(equipment),
      accessibilityLabel: preview(equipment),
      fallbackIcon: Icons.agriculture_rounded,
      fallbackColor: const Color(0xFF376B82),
      priority: 10,
    ),
  ];
}

String _sponsoredLabel(BuildContext context) =>
    switch (Localizations.localeOf(context).languageCode) {
      'bn' => 'স্পনসরড',
      'hi' => 'प्रायोजित',
      _ => 'Sponsored',
    };
