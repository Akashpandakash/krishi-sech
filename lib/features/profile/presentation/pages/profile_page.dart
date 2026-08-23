import 'dart:io';

import 'package:flutter/material.dart';
import 'package:krishi_sech/app/theme/app_motion.dart';
import 'package:krishi_sech/app/router/app_routes.dart';
import 'package:krishi_sech/app/theme/app_colors.dart';
import 'package:krishi_sech/core/localization/app_language.dart';
import 'package:krishi_sech/core/localization/fallback_language_notice.dart';
import 'package:krishi_sech/core/localization/locale_scope.dart';
import 'package:krishi_sech/features/login/presentation/auth_scope.dart';
import 'package:krishi_sech/features/my_crop/domain/entities/crop.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_labels.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_health_record_scope.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_scope.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_task_scope.dart';
import 'package:krishi_sech/features/profile/domain/entities/farm_profile.dart';
import 'package:krishi_sech/features/profile/domain/entities/user_profile.dart';
import 'package:krishi_sech/features/profile/data/repositories/in_memory_profile_repository.dart';
import 'package:krishi_sech/features/profile/data/repositories/local_profile_photo_repository.dart';
import 'package:krishi_sech/features/profile/domain/repositories/profile_photo_repository.dart';
import 'package:krishi_sech/features/profile/presentation/controllers/profile_controller.dart';
import 'package:krishi_sech/features/profile/presentation/profile_scope.dart';
import 'package:krishi_sech/l10n/l10n.dart';
import 'package:krishi_sech/shared/presentation/widgets/app_pressable.dart';
import 'package:krishi_sech/shared/presentation/widgets/responsive_content.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({this.photoRepository, super.key});

  final ProfilePhotoRepository? photoRepository;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool _requestedLoad = false;
  ProfileController? _profileController;
  bool _ownsProfileController = false;

  ProfileController get _controller => _profileController!;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scopedController = ProfileScope.maybeOf(context);
    if (scopedController != null &&
        !identical(_profileController, scopedController)) {
      if (_ownsProfileController) _profileController?.dispose();
      _profileController = scopedController;
      _ownsProfileController = false;
      _requestedLoad = false;
    } else if (_profileController == null) {
      _profileController = ProfileController(InMemoryProfileRepository());
      _ownsProfileController = true;
    }
    final controller = _controller;
    if (!_requestedLoad &&
        controller.user == null &&
        (AuthScope.maybeOf(context)?.isAuthenticated ?? false)) {
      _requestedLoad = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !identical(_profileController, controller)) return;
        controller.load();
      });
    }
  }

  @override
  void dispose() {
    if (_ownsProfileController) _profileController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final user = controller.user;
    final authController = AuthScope.maybeOf(context);
    final activity = _ProfileActivityData.fromContext(context);
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: controller.load,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ResponsiveContent(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 44),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.l10n.profile,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                    IconButton(
                      tooltip: context.l10n.retry,
                      onPressed: controller.isLoading ? null : controller.load,
                      icon: const Icon(Icons.refresh),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _ProfileIdentityCard(
                  user: user,
                  displayName: controller.greetingName,
                  unavailableLabel: context.l10n.profileUnavailable,
                  farmerBadge: controller.farm?.farmerType,
                  onEdit: user == null ? null : () => _editUser(context, user),
                  onAvatarTap: user == null
                      ? null
                      : () => _pickPhoto(context, user),
                ),
                if (controller.isLoading)
                  const Padding(
                    padding: EdgeInsets.only(top: 16),
                    child: LinearProgressIndicator(),
                  ),
                if (controller.failure != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      context.l10n.profileLoadError,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                if (user != null) ...[
                  const SizedBox(height: 14),
                  _ProfileCompletionCard(percent: _profileCompletion(user)),
                ],
                const SizedBox(height: 18),
                _SectionTitle(title: context.l10n.myFarm),
                const SizedBox(height: 9),
                _FarmSummaryCard(
                  farm: controller.farm,
                  activeCrops: activity.activeCrops,
                  onTap: () => _editFarm(context, controller.farm),
                ),
                const SizedBox(height: 18),
                _SectionTitle(title: context.l10n.myActivity),
                const SizedBox(height: 9),
                _ActivityGrid(
                  items: [
                    _ProfileActionData(
                      key: const Key('profile_activity_crops'),
                      icon: Icons.eco_outlined,
                      label: context.l10n.myCrops,
                      value: activity.cropCount,
                      onTap: () =>
                          Navigator.of(context).pushNamed(AppRoutes.myCrop),
                    ),
                    _ProfileActionData(
                      key: const Key('profile_activity_health'),
                      icon: Icons.health_and_safety_outlined,
                      label: context.l10n.cropHealthRecord,
                      value: activity.healthRecordCount,
                      onTap: activity.firstCropId == null
                          ? null
                          : () => Navigator.of(context).pushNamed(
                              AppRoutes.cropHealthRecords,
                              arguments: activity.firstCropId,
                            ),
                    ),
                    _ProfileActionData(
                      key: const Key('profile_activity_tasks'),
                      icon: Icons.calendar_month_outlined,
                      label: context.l10n.cropCalendar,
                      value: activity.upcomingTaskCount,
                      onTap: () => Navigator.of(
                        context,
                      ).pushNamed(AppRoutes.cropCalendar),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _SectionTitle(title: context.l10n.marketActivity),
                const SizedBox(height: 9),
                _MarketActivityCard(
                  onMyListings: () =>
                      Navigator.of(context).pushNamed(AppRoutes.marketSell),
                ),
                const SizedBox(height: 18),
                _SectionTitle(title: context.l10n.quickActions),
                const SizedBox(height: 9),
                _QuickActions(
                  actions: [
                    _ProfileActionData(
                      icon: Icons.eco_outlined,
                      label: context.l10n.myCrops,
                      onTap: () =>
                          Navigator.of(context).pushNamed(AppRoutes.myCrop),
                    ),
                    _ProfileActionData(
                      icon: Icons.event_note_outlined,
                      label: context.l10n.cropCalendar,
                      onTap: () => Navigator.of(
                        context,
                      ).pushNamed(AppRoutes.cropCalendar),
                    ),
                    _ProfileActionData(
                      icon: Icons.storefront_outlined,
                      label: context.l10n.krishiMarket,
                      onTap: () =>
                          Navigator.of(context).pushNamed(AppRoutes.market),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _SectionTitle(title: context.l10n.accountPreferences),
                const SizedBox(height: 9),
                _ProfileSettingsCard(
                  children: [
                    _ProfileTile(
                      key: const Key('personal_details_tile'),
                      icon: Icons.person_outline,
                      title: context.l10n.personalDetails,
                      subtitle: user?.fullName,
                      onTap: user == null
                          ? null
                          : () => _editUser(context, user),
                    ),
                    _ProfileTile(
                      key: const Key('farm_details_tile'),
                      icon: Icons.agriculture_outlined,
                      title: context.l10n.farmDetails,
                      subtitle:
                          controller.farm?.farmName ??
                          context.l10n.notAvailable,
                      onTap: () => _editFarm(context, controller.farm),
                    ),
                    _ProfileTile(
                      key: const Key('profile_language_tile'),
                      icon: Icons.language,
                      title: context.l10n.language,
                      subtitle: _languageName(context),
                      onTap: () => _showLanguagePicker(context),
                    ),
                    _ProfileTile(
                      icon: Icons.notifications_outlined,
                      title: context.l10n.notifications,
                      onTap: () => Navigator.of(
                        context,
                      ).pushNamed(AppRoutes.notifications),
                    ),
                    _ProfileTile(
                      icon: Icons.location_on_outlined,
                      title: context.l10n.farmLocation,
                      onTap: () => Navigator.of(
                        context,
                      ).pushNamed(AppRoutes.manualLocation),
                    ),
                    _ProfileTile(
                      key: const Key('profile_help_support_tile'),
                      icon: Icons.help_outline,
                      title: context.l10n.helpSupport,
                      onTap: () => Navigator.of(
                        context,
                      ).pushNamed(AppRoutes.helpSupport),
                    ),
                    _ProfileTile(
                      key: const Key('profile_privacy_policy_tile'),
                      icon: Icons.privacy_tip_outlined,
                      title: context.l10n.privacyPolicy,
                      onTap: () => Navigator.of(
                        context,
                      ).pushNamed(AppRoutes.privacyPolicy),
                    ),
                    _ProfileTile(
                      key: const Key('profile_terms_conditions_tile'),
                      icon: Icons.description_outlined,
                      title: context.l10n.termsAndConditions,
                      onTap: () => Navigator.of(
                        context,
                      ).pushNamed(AppRoutes.termsAndConditions),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                AppPressable(
                  enabled: !(authController?.isLoading ?? false),
                  haptic: AppPressableHaptic.medium,
                  child: OutlinedButton.icon(
                    key: const Key('profile_logout_button'),
                    onPressed:
                        authController == null || authController.isLoading
                        ? null
                        : () async {
                            await authController.logout();
                            if (!context.mounted) return;
                            Navigator.of(
                              context,
                              rootNavigator: true,
                            ).pushNamedAndRemoveUntil(
                              AppRoutes.login,
                              (_) => false,
                            );
                          },
                    icon: const Icon(Icons.logout),
                    label: Text(context.l10n.logOut),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      foregroundColor: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _languageName(BuildContext context) {
    final language = AppLanguageCatalog.fromCode(
      LocaleScope.of(context).locale.languageCode,
    );
    return '${language.englishName} • ${languageAvailabilityLabel(context, language)}';
  }

  Future<void> _pickPhoto(BuildContext context, UserProfile user) async {
    try {
      final path =
          await (widget.photoRepository ?? LocalProfilePhotoRepository())
              .selectAndPersist(userId: user.id);
      if (path == null || !context.mounted) return;
      final ok = await _controller.saveProfilePhoto(path);
      if (!ok && context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.profileLoadError)));
      }
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.profileLoadError)));
    }
  }

  Future<void> _editUser(BuildContext context, UserProfile user) async {
    await AppMotion.showDialog<void>(
      context: context,
      builder: (_) =>
          _PersonalDetailsDialog(user: user, profileController: _controller),
    );
  }

  Future<void> _editFarm(BuildContext context, FarmProfile? farm) async {
    await AppMotion.showDialog<void>(
      context: context,
      builder: (_) =>
          _FarmDetailsDialog(farm: farm, profileController: _controller),
    );
  }

  Future<void> _showLanguagePicker(BuildContext context) async {
    final locale = LocaleScope.of(context);
    final profileController = _controller;
    var query = '';
    await AppMotion.showBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          final languages = AppLanguageCatalog.search(query);
          return SafeArea(
            child: FractionallySizedBox(
              heightFactor: 0.78,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                    child: TextField(
                      key: const Key('profile_language_search'),
                      onChanged: (value) => setSheetState(() => query = value),
                      decoration: InputDecoration(
                        hintText: sheetContext.l10n.searchLanguages,
                        prefixIcon: const Icon(Icons.search),
                      ),
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      key: const Key('profile_language_list'),
                      itemCount: languages.length,
                      itemBuilder: (context, index) {
                        final option = languages[index];
                        return ListTile(
                          key: Key('profile_language_${option.code}'),
                          leading: Icon(
                            locale.locale.languageCode == option.code
                                ? Icons.radio_button_checked
                                : Icons.radio_button_off,
                            color: AppColors.primary,
                          ),
                          title: Text(option.englishName),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Directionality(
                                textDirection: option.textDirection,
                                child: Text(option.nativeName),
                              ),
                              Text(
                                languageAvailabilityLabel(sheetContext, option),
                                style: Theme.of(
                                  sheetContext,
                                ).textTheme.labelSmall,
                              ),
                            ],
                          ),
                          onTap: () async {
                            final value = option.code;
                            await locale.setLocale(option.locale);
                            final current = profileController.user;
                            if (current != null) {
                              await profileController.saveUser(
                                UserProfile(
                                  id: current.id,
                                  phone: current.phone,
                                  fullName: current.fullName,
                                  preferredLanguage: value,
                                  profilePhotoPath: current.profilePhotoPath,
                                  profilePhotoUrl: current.profilePhotoUrl,
                                  state: current.state,
                                  district: current.district,
                                  village: current.village,
                                  updatedAt: current.updatedAt,
                                ),
                              );
                            }
                            if (sheetContext.mounted) {
                              Navigator.pop(sheetContext);
                            }
                            if (!context.mounted) return;
                            await showFallbackLanguageNotice(
                              context,
                              controller: locale,
                              language: option,
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

int _profileCompletion(UserProfile user) {
  final fields = <bool>[
    user.fullName?.trim().isNotEmpty == true,
    user.phone.trim().isNotEmpty,
    user.state?.trim().isNotEmpty == true,
    user.district?.trim().isNotEmpty == true,
    user.village?.trim().isNotEmpty == true,
    user.profilePhotoPath?.trim().isNotEmpty == true ||
        user.profilePhotoUrl?.trim().isNotEmpty == true,
  ];
  return (fields.where((filled) => filled).length * 100 / fields.length)
      .round();
}

class _ProfileActivityData {
  const _ProfileActivityData({
    this.cropCount,
    this.activeCrops,
    this.healthRecordCount,
    this.upcomingTaskCount,
    this.firstCropId,
  });

  final int? cropCount;
  final int? activeCrops;
  final int? healthRecordCount;
  final int? upcomingTaskCount;
  final String? firstCropId;

  factory _ProfileActivityData.fromContext(BuildContext context) {
    final crops = context
        .dependOnInheritedWidgetOfExactType<CropScope>()
        ?.notifier;
    final tasks = context
        .dependOnInheritedWidgetOfExactType<CropTaskScope>()
        ?.notifier;
    final health = context
        .dependOnInheritedWidgetOfExactType<CropHealthRecordScope>()
        ?.notifier;
    final saved = crops?.savedCrops ?? const <Crop>[];
    final healthCount = health == null
        ? null
        : saved.fold<int>(
            0,
            (total, crop) => total + health.recordsForCrop(crop.id).length,
          );
    return _ProfileActivityData(
      cropCount: crops == null ? null : saved.length,
      activeCrops: crops == null
          ? null
          : saved
                .where((crop) => crop.growthStage != GrowthStage.harvested)
                .length,
      healthRecordCount: healthCount,
      upcomingTaskCount: tasks?.upcomingCount,
      firstCropId: saved.isEmpty ? null : saved.first.id,
    );
  }
}

class _ProfileIdentityCard extends StatelessWidget {
  const _ProfileIdentityCard({
    required this.user,
    required this.displayName,
    required this.unavailableLabel,
    this.farmerBadge,
    this.onEdit,
    this.onAvatarTap,
  });

  final UserProfile? user;
  final String displayName;
  final String unavailableLabel;
  final String? farmerBadge;
  final VoidCallback? onEdit;
  final VoidCallback? onAvatarTap;

  @override
  Widget build(BuildContext context) {
    final location = [
      user?.village,
      user?.district,
      user?.state,
    ].whereType<String>().where((value) => value.trim().isNotEmpty).join(', ');
    return Container(
      key: const Key('profile_identity_card'),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF165D31), Color(0xFF2E8B4D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x2914532D),
            blurRadius: 22,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _ProfileAvatar(user: user, onTap: onAvatarTap),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    displayName,
                    key: const Key('profile_header_name'),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (farmerBadge?.trim().isNotEmpty == true) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.17),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        farmerBadge!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 7),
                  if (user == null)
                    Text(
                      unavailableLabel,
                      style: const TextStyle(color: Colors.white70),
                    )
                  else ...[
                    _ProfileContactLine(
                      icon: Icons.phone_outlined,
                      value: _maskedPhone(user!.phone),
                      valueKey: const Key('profile_mobile_value'),
                      light: true,
                    ),
                    if (location.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      _ProfileContactLine(
                        icon: Icons.location_on_outlined,
                        value: location,
                        valueKey: const Key('profile_location_value'),
                        light: true,
                      ),
                    ],
                  ],
                  if (onEdit != null) ...[
                    const SizedBox(height: 8),
                    OutlinedButton(
                      key: const Key('profile_edit_button'),
                      onPressed: onEdit,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white70),
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      child: Text(context.l10n.editProfile),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _maskedPhone(String value) {
  final digits = value.replaceAll(RegExp(r'\D'), '');
  if (digits.length < 10) return value;
  final local = digits.substring(digits.length - 10);
  final prefix = digits.length > 10
      ? '+${digits.substring(0, digits.length - 10)} '
      : '';
  return '$prefix${local.substring(0, 2)}XXXX${local.substring(6)}';
}

class _ProfileContactLine extends StatelessWidget {
  const _ProfileContactLine({
    required this.icon,
    required this.value,
    this.valueKey,
    this.light = false,
  });

  final IconData icon;
  final String value;
  final Key? valueKey;
  final bool light;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(
        icon,
        size: 19,
        color: light ? Colors.white70 : Theme.of(context).colorScheme.primary,
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Text(
          value,
          key: valueKey,
          softWrap: true,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: light
                ? Colors.white.withValues(alpha: 0.88)
                : Theme.of(context).colorScheme.onSurfaceVariant,
            height: 1.35,
          ),
        ),
      ),
    ],
  );
}

class _FarmSummaryCard extends StatelessWidget {
  const _FarmSummaryCard({
    required this.farm,
    this.activeCrops,
    required this.onTap,
  });

  final FarmProfile? farm;
  final int? activeCrops;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final farm = this.farm;
    return Card(
      key: const Key('farm_summary_card'),
      margin: EdgeInsets.zero,
      color: farm == null ? AppColors.lightGreen : Colors.white,
      elevation: farm == null ? 0 : 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const _ProfileIconContainer(
                  icon: Icons.agriculture_outlined,
                  size: 42,
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    farm?.farmName ?? context.l10n.farmProfileNotAdded,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (farm != null)
                  IconButton(
                    key: const Key('profile_farm_edit'),
                    tooltip: context.l10n.editLabel,
                    onPressed: onTap,
                    icon: const Icon(Icons.edit_outlined),
                  ),
              ],
            ),
            if (farm == null) ...[
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(context.l10n.farmProfileNotAddedDescription),
              ),
              const SizedBox(height: 9),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: FilledButton(
                  key: const Key('profile_farm_edit'),
                  onPressed: onTap,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  child: Text(context.l10n.farmDetails),
                ),
              ),
            ] else ...[
              const SizedBox(height: 12),
              _ProfileContactLine(
                icon: Icons.landscape_outlined,
                value:
                    '${farm.totalLandArea} ${farm.landUnit} • ${farm.soilType}',
              ),
              if (farm.mainCrops.isNotEmpty) ...[
                const SizedBox(height: 8),
                _ProfileContactLine(
                  icon: Icons.eco_outlined,
                  value: farm.mainCrops.join(', '),
                ),
              ],
              if (farm.coarseLocation?.trim().isNotEmpty ?? false) ...[
                const SizedBox(height: 8),
                _ProfileContactLine(
                  icon: Icons.location_on_outlined,
                  value: farm.coarseLocation!.trim(),
                ),
              ],
              if (farm.updatedAt != null) ...[
                const SizedBox(height: 10),
                Text(
                  '${context.l10n.lastUpdated}: ${MaterialLocalizations.of(context).formatShortDate(farm.updatedAt!.toLocal())}',
                  softWrap: true,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ],
            if (activeCrops != null) ...[
              const SizedBox(height: 10),
              _ProfileContactLine(
                icon: Icons.eco_outlined,
                value: context.l10n.activeCropsCount(activeCrops!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ProfileCompletionCard extends StatelessWidget {
  const _ProfileCompletionCard({required this.percent});
  final int percent;

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('profile_completion_card'),
    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
    decoration: BoxDecoration(
      color: AppColors.lightGreen,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Row(
      children: [
        SizedBox.square(
          dimension: 42,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CircularProgressIndicator(
                value: percent / 100,
                strokeWidth: 4,
                backgroundColor: Colors.white,
              ),
              Text(
                '$percent%',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n.profileCompletion,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 2),
              Text(context.l10n.profileCompletePercent(percent)),
            ],
          ),
        ),
      ],
    ),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) => Text(
    title,
    style: Theme.of(context).textTheme.titleLarge?.copyWith(
      color: AppColors.primaryDark,
      fontWeight: FontWeight.w800,
    ),
  );
}

class _ProfileActionData {
  const _ProfileActionData({
    required this.icon,
    required this.label,
    this.value,
    this.onTap,
    this.key,
  });
  final IconData icon;
  final String label;
  final int? value;
  final VoidCallback? onTap;
  final Key? key;
}

class _ActivityGrid extends StatelessWidget {
  const _ActivityGrid({required this.items});
  final List<_ProfileActionData> items;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var index = 0; index < items.length; index++) ...[
        if (index > 0) const SizedBox(width: 8),
        Expanded(child: _ActivityCard(item: items[index])),
      ],
    ],
  );
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({required this.item});
  final _ProfileActionData item;

  @override
  Widget build(BuildContext context) => AppPressable(
    key: item.key,
    enabled: item.onTap != null,
    onTap: item.onTap,
    child: Container(
      constraints: const BoxConstraints(minHeight: 100),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x100E4423),
            blurRadius: 14,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ProfileIconContainer(icon: item.icon, size: 36, iconSize: 21),
          const SizedBox(height: 8),
          if (item.value != null)
            Text(
              '${item.value}',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.w900,
              ),
            ),
          Text(
            item.label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    ),
  );
}

class _MarketActivityCard extends StatelessWidget {
  const _MarketActivityCard({required this.onMyListings});
  final VoidCallback onMyListings;

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('profile_market_activity'),
    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      boxShadow: const [
        BoxShadow(
          color: Color(0x100E4423),
          blurRadius: 14,
          offset: Offset(0, 5),
        ),
      ],
    ),
    child: Material(
      color: Colors.transparent,
      child: Column(
        children: [
          _MarketStatusRow(
            key: const Key('profile_my_listings'),
            icon: Icons.inventory_2_outlined,
            label: context.l10n.myListings,
            onTap: onMyListings,
          ),
          const Divider(height: 14),
          Row(
            children: [
              Expanded(
                child: _CompactStatus(
                  icon: Icons.hourglass_top_outlined,
                  label: context.l10n.pendingReview,
                ),
              ),
              Expanded(
                child: _CompactStatus(
                  icon: Icons.visibility_outlined,
                  label: context.l10n.liveListings,
                ),
              ),
              Expanded(
                child: _CompactStatus(
                  icon: Icons.check_circle_outline,
                  label: context.l10n.sold,
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _MarketStatusRow extends StatelessWidget {
  const _MarketStatusRow({
    required this.icon,
    required this.label,
    required this.onTap,
    super.key,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    minTileHeight: 48,
    leading: _ProfileIconContainer(icon: icon, size: 38, iconSize: 21),
    title: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
    trailing: const Icon(Icons.chevron_right),
    onTap: onTap,
  );
}

class _CompactStatus extends StatelessWidget {
  const _CompactStatus({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      _ProfileIconContainer(icon: icon, size: 34, iconSize: 19),
      const SizedBox(height: 5),
      Text(
        label,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.labelMedium,
      ),
    ],
  );
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.actions});
  final List<_ProfileActionData> actions;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var index = 0; index < actions.length; index++) ...[
        if (index > 0) const SizedBox(width: 8),
        Expanded(
          child: AppPressable(
            onTap: actions[index].onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 82),
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.lightGreen,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _ProfileIconContainer(
                    icon: actions[index].icon,
                    size: 36,
                    iconSize: 21,
                    backgroundColor: Colors.white,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    actions[index].label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ],
  );
}

class _ProfileSettingsCard extends StatelessWidget {
  const _ProfileSettingsCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    child: Column(
      children: [
        for (var index = 0; index < children.length; index++) ...[
          children[index],
          if (index < children.length - 1) const Divider(height: 1, indent: 62),
        ],
      ],
    ),
  );
}

InputDecoration _profileInputDecoration(String label, IconData icon) =>
    InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, size: 21),
      filled: true,
      fillColor: Colors.white,
    );

class _FormSectionLabel extends StatelessWidget {
  const _FormSectionLabel({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        Icon(icon, size: 19, color: AppColors.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: AppColors.primaryDark,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    ),
  );
}

class _PersonalDetailsDialog extends StatefulWidget {
  const _PersonalDetailsDialog({
    required this.user,
    required this.profileController,
  });

  final UserProfile user;
  final ProfileController profileController;

  @override
  State<_PersonalDetailsDialog> createState() => _PersonalDetailsDialogState();
}

class _PersonalDetailsDialogState extends State<_PersonalDetailsDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _state;
  late final TextEditingController _district;
  late final TextEditingController _village;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final user = widget.user;
    _name = TextEditingController(text: user.fullName);
    _state = TextEditingController(text: user.state);
    _district = TextEditingController(text: user.district);
    _village = TextEditingController(text: user.village);
  }

  @override
  void dispose() {
    _name.dispose();
    _state.dispose();
    _district.dispose();
    _village.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    final languageCode = LocaleScope.of(context).locale.languageCode;
    setState(() => _saving = true);
    final user = widget.user;
    final ok = await widget.profileController.saveUser(
      UserProfile(
        id: user.id,
        phone: user.phone,
        fullName: _name.text.trim(),
        preferredLanguage: languageCode,
        profilePhotoPath: user.profilePhotoPath,
        profilePhotoUrl: user.profilePhotoUrl,
        state: _state.text.trim(),
        district: _district.text.trim(),
        village: _village.text.trim(),
        updatedAt: user.updatedAt,
      ),
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    key: const Key('personal_details_dialog'),
    scrollable: true,
    insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
    constraints: const BoxConstraints(maxWidth: 560),
    backgroundColor: const Color(0xFFF7FBF8),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    title: Row(
      children: [
        const _ProfileIconContainer(icon: Icons.person_outline),
        const SizedBox(width: 11),
        Expanded(child: Text(context.l10n.personalDetails)),
      ],
    ),
    titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
    contentPadding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
    content: SizedBox(
      width: 480,
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              key: const Key('personal_details_name'),
              controller: _name,
              textInputAction: TextInputAction.next,
              decoration: _profileInputDecoration(
                context.l10n.fullName,
                Icons.badge_outlined,
              ),
              validator: (value) => (value?.trim().length ?? 0) < 2
                  ? context.l10n.requiredField
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('personal_details_phone'),
              initialValue: widget.user.phone,
              readOnly: true,
              decoration: _profileInputDecoration(
                context.l10n.mobileNumber,
                Icons.phone_outlined,
              ).copyWith(suffixIcon: const Icon(Icons.verified_outlined)),
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('personal_details_state'),
              controller: _state,
              textInputAction: TextInputAction.next,
              decoration: _profileInputDecoration(
                context.l10n.state,
                Icons.map_outlined,
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('personal_details_district'),
              controller: _district,
              textInputAction: TextInputAction.next,
              decoration: _profileInputDecoration(
                context.l10n.district,
                Icons.location_city_outlined,
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('personal_details_village'),
              controller: _village,
              textInputAction: TextInputAction.done,
              decoration: _profileInputDecoration(
                context.l10n.villageOptional,
                Icons.home_work_outlined,
              ),
              onFieldSubmitted: (_) => _save(),
            ),
          ],
        ),
      ),
    ),
    actionsPadding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
    actionsOverflowButtonSpacing: 8,
    actions: [
      TextButton(
        key: const Key('personal_details_cancel'),
        onPressed: _saving ? null : () => Navigator.of(context).pop(),
        child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
      ),
      FilledButton(
        key: const Key('personal_details_save'),
        onPressed: _saving ? null : _save,
        style: FilledButton.styleFrom(minimumSize: const Size(132, 48)),
        child: _saving
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Text(context.l10n.save),
      ),
    ],
  );
}

class _FarmDetailsDialog extends StatefulWidget {
  const _FarmDetailsDialog({
    required this.farm,
    required this.profileController,
  });

  final FarmProfile? farm;
  final ProfileController profileController;

  @override
  State<_FarmDetailsDialog> createState() => _FarmDetailsDialogState();
}

class _FarmDetailsDialogState extends State<_FarmDetailsDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _farmName;
  late final TextEditingController _farmerType;
  late final TextEditingController _area;
  late final TextEditingController _irrigation;
  late final TextEditingController _location;
  late String _unitValue;
  String? _soilValue;
  late List<String> _selectedCrops;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final farm = widget.farm;
    _farmName = TextEditingController(text: farm?.farmName);
    _farmerType = TextEditingController(text: farm?.farmerType);
    _area = TextEditingController(text: farm?.totalLandArea.toString());
    _unitValue = farm?.landUnit.trim().isNotEmpty == true
        ? farm!.landUnit.trim()
        : LandAreaUnit.acre.name;
    _soilValue = farm?.soilType.trim().isNotEmpty == true
        ? farm!.soilType.trim()
        : null;
    _irrigation = TextEditingController(text: farm?.irrigationSource);
    _selectedCrops = List<String>.from(farm?.mainCrops ?? const []);
    _location = TextEditingController(text: farm?.coarseLocation);
  }

  @override
  void dispose() {
    _farmName.dispose();
    _farmerType.dispose();
    _area.dispose();
    _irrigation.dispose();
    _location.dispose();
    super.dispose();
  }

  TextFormField _requiredField(
    TextEditingController controller,
    String label,
    IconData icon,
  ) => TextFormField(
    controller: controller,
    textInputAction: TextInputAction.next,
    decoration: _profileInputDecoration(label, icon),
    validator: (value) =>
        (value?.trim().isEmpty ?? true) ? context.l10n.requiredField : null,
  );

  List<String> _optionsWithCurrent(Iterable<String> values, String? current) {
    final result = values.toList(growable: true);
    if (current != null && !result.contains(current)) {
      result.insert(0, current);
    }
    return result;
  }

  String _unitLabel(BuildContext context, String value) {
    for (final unit in LandAreaUnit.values) {
      if (unit.name == value) return areaUnitLabel(context, unit);
    }
    return value;
  }

  String _soilLabel(BuildContext context, String value) {
    for (final type in SoilType.values) {
      if (type.name == value) return soilTypeLabel(context, type);
    }
    return value;
  }

  String _cropStorageValue(CropKind kind) {
    final name = kind.name;
    return '${name[0].toUpperCase()}${name.substring(1)}';
  }

  String _cropDisplayValue(BuildContext context, String value) {
    for (final kind in CropKind.values) {
      if (_cropStorageValue(kind).toLowerCase() == value.toLowerCase()) {
        return cropKindOptionLabel(context, kind);
      }
    }
    return value;
  }

  Future<void> _pickMainCrops() async {
    final selected = List<String>.from(_selectedCrops);
    var query = '';
    final result = await AppMotion.showBottomSheet<List<String>>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          final options = CropKind.values
              .where((kind) {
                final display = cropKindOptionLabel(sheetContext, kind);
                return display.toLowerCase().contains(query.toLowerCase());
              })
              .toList(growable: false);
          return SafeArea(
            child: FractionallySizedBox(
              heightFactor: 0.72,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 2, 20, 12),
                    child: Text(
                      sheetContext.l10n.mainCrops,
                      style: Theme.of(sheetContext).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: TextField(
                      key: const Key('farm_crop_search'),
                      onChanged: (value) =>
                          setSheetState(() => query = value.trim()),
                      decoration: _profileInputDecoration(
                        sheetContext.l10n.mainCrops,
                        Icons.search,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: ListView.builder(
                      key: const Key('farm_crop_options'),
                      itemCount: options.length,
                      itemBuilder: (context, index) {
                        final kind = options[index];
                        final stored = _cropStorageValue(kind);
                        final isSelected = selected.any(
                          (value) =>
                              value.toLowerCase() == stored.toLowerCase(),
                        );
                        return CheckboxListTile(
                          key: Key('farm_crop_${kind.name}'),
                          value: isSelected,
                          secondary: const Icon(
                            Icons.eco_outlined,
                            color: AppColors.primary,
                          ),
                          title: Text(cropKindOptionLabel(context, kind)),
                          onChanged: (checked) {
                            setSheetState(() {
                              selected.removeWhere(
                                (value) =>
                                    value.toLowerCase() == stored.toLowerCase(),
                              );
                              if (checked ?? false) selected.add(stored);
                            });
                          },
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: FilledButton(
                      key: const Key('farm_crop_picker_done'),
                      onPressed: () => Navigator.pop(sheetContext, selected),
                      child: Text(sheetContext.l10n.save),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (!mounted || result == null) return;
    setState(() => _selectedCrops = result);
  }

  Future<void> _save() async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final ok = await widget.profileController.saveFarm(
      FarmProfile(
        farmName: _farmName.text.trim(),
        farmerType: _farmerType.text.trim(),
        totalLandArea: double.parse(_area.text),
        landUnit: _unitValue,
        soilType: _soilValue!,
        irrigationSource: _irrigation.text.trim(),
        mainCrops: List<String>.unmodifiable(_selectedCrops),
        coarseLocation: _location.text.trim().isEmpty
            ? null
            : _location.text.trim(),
        updatedAt: widget.farm?.updatedAt,
      ),
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    key: const Key('farm_details_dialog'),
    scrollable: true,
    insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
    constraints: const BoxConstraints(maxWidth: 560),
    backgroundColor: const Color(0xFFF7FBF8),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    title: Row(
      children: [
        const _ProfileIconContainer(icon: Icons.agriculture_outlined),
        const SizedBox(width: 11),
        Expanded(child: Text(context.l10n.farmDetails)),
      ],
    ),
    titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
    contentPadding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
    content: SizedBox(
      width: 480,
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _FormSectionLabel(
              icon: Icons.agriculture_outlined,
              label: context.l10n.farmDetails,
            ),
            _requiredField(
              _farmName,
              context.l10n.farmName,
              Icons.home_work_outlined,
            ),
            const SizedBox(height: 12),
            _requiredField(
              _farmerType,
              context.l10n.farmerType,
              Icons.person_outline,
            ),
            const SizedBox(height: 18),
            _FormSectionLabel(
              icon: Icons.landscape_outlined,
              label: context.l10n.landArea,
            ),
            TextFormField(
              controller: _area,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              textInputAction: TextInputAction.next,
              decoration: _profileInputDecoration(
                context.l10n.totalLandArea,
                Icons.straighten_outlined,
              ),
              validator: (value) => (double.tryParse(value ?? '') ?? 0) <= 0
                  ? context.l10n.landAreaGreaterThanZero
                  : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: const Key('farm_land_unit_selector'),
              initialValue: _unitValue,
              isExpanded: true,
              decoration: _profileInputDecoration(
                context.l10n.landAreaUnit,
                Icons.square_foot_outlined,
              ),
              items:
                  _optionsWithCurrent(
                        LandAreaUnit.values.map((value) => value.name),
                        _unitValue,
                      )
                      .map(
                        (value) => DropdownMenuItem(
                          value: value,
                          child: Text(
                            _unitLabel(context, value),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(growable: false),
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _unitValue = value!),
            ),
            const SizedBox(height: 18),
            _FormSectionLabel(
              icon: Icons.grass_outlined,
              label: context.l10n.soilType,
            ),
            DropdownButtonFormField<String>(
              key: const Key('farm_soil_type_selector'),
              initialValue: _soilValue,
              isExpanded: true,
              hint: Text(context.l10n.selectSoilType),
              decoration: _profileInputDecoration(
                context.l10n.soilType,
                Icons.grass_outlined,
              ),
              items:
                  _optionsWithCurrent(
                        SoilType.values.map((value) => value.name),
                        _soilValue,
                      )
                      .map(
                        (value) => DropdownMenuItem(
                          value: value,
                          child: Text(
                            _soilLabel(context, value),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(growable: false),
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _soilValue = value!),
              validator: (value) =>
                  value == null ? context.l10n.requiredField : null,
            ),
            const SizedBox(height: 12),
            _requiredField(
              _irrigation,
              context.l10n.irrigationSource,
              Icons.water_drop_outlined,
            ),
            const SizedBox(height: 18),
            _FormSectionLabel(
              icon: Icons.eco_outlined,
              label: context.l10n.mainCrops,
            ),
            FormField<List<String>>(
              key: const Key('farm_main_crops_field'),
              initialValue: _selectedCrops,
              validator: (_) =>
                  _selectedCrops.isEmpty ? context.l10n.requiredField : null,
              builder: (field) => InkWell(
                key: const Key('farm_main_crops_picker'),
                borderRadius: BorderRadius.circular(16),
                onTap: _saving
                    ? null
                    : () async {
                        await _pickMainCrops();
                        field.didChange(_selectedCrops);
                      },
                child: InputDecorator(
                  decoration:
                      _profileInputDecoration(
                        context.l10n.mainCrops,
                        Icons.eco_outlined,
                      ).copyWith(
                        errorText: field.errorText,
                        suffixIcon: const Icon(Icons.arrow_drop_down),
                      ),
                  isEmpty: _selectedCrops.isEmpty,
                  child: _selectedCrops.isEmpty
                      ? Text(
                          context.l10n.selectCrops,
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        )
                      : Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final crop in _selectedCrops)
                              InputChip(
                                label: Text(_cropDisplayValue(context, crop)),
                                onDeleted: _saving
                                    ? null
                                    : () {
                                        setState(
                                          () => _selectedCrops.remove(crop),
                                        );
                                        field.didChange(_selectedCrops);
                                      },
                              ),
                          ],
                        ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _location,
              textInputAction: TextInputAction.done,
              decoration: _profileInputDecoration(
                context.l10n.coarseLocationOptional,
                Icons.location_on_outlined,
              ),
              onFieldSubmitted: (_) => _save(),
            ),
          ],
        ),
      ),
    ),
    actionsPadding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
    actionsOverflowButtonSpacing: 8,
    actions: [
      TextButton(
        key: const Key('farm_details_cancel'),
        onPressed: _saving ? null : () => Navigator.of(context).pop(),
        child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
      ),
      FilledButton(
        key: const Key('farm_details_save'),
        onPressed: _saving ? null : _save,
        style: FilledButton.styleFrom(minimumSize: const Size(132, 48)),
        child: _saving
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Text(context.l10n.save),
      ),
    ],
  );
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({required this.user, this.onTap});
  final UserProfile? user;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final path = user?.profilePhotoPath;
    return Center(
      child: AppPressable(
        onTap: onTap,
        child: Stack(
          children: [
            _ProfilePhoto(path: path),
            if (onTap != null)
              const Positioned(
                right: 0,
                bottom: 0,
                child: CircleAvatar(
                  radius: 14,
                  backgroundColor: AppColors.primary,
                  child: Icon(Icons.camera_alt, size: 17, color: Colors.white),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ProfilePhoto extends StatelessWidget {
  const _ProfilePhoto({required this.path});

  final String? path;

  @override
  Widget build(BuildContext context) {
    final file = path == null ? null : File(path!);
    final fallback = Container(
      key: const Key('profile_photo_fallback'),
      width: 76,
      height: 76,
      color: AppColors.lightGreen,
      alignment: Alignment.center,
      child: const Icon(Icons.person, size: 44, color: AppColors.primary),
    );
    return ClipOval(
      child: file == null || !file.existsSync()
          ? fallback
          : Image.file(
              file,
              key: ValueKey<String>('profile_photo_${file.path}'),
              width: 76,
              height: 76,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => fallback,
            ),
    );
  }
}

class _ProfileIconContainer extends StatelessWidget {
  const _ProfileIconContainer({
    required this.icon,
    this.size = 40,
    this.iconSize = 22,
    this.backgroundColor = AppColors.lightGreen,
  });

  final IconData icon;
  final double size;
  final double iconSize;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(size * 0.32),
    ),
    child: Icon(icon, size: iconSize, color: AppColors.primary),
  );
}

class _ProfileTile extends StatelessWidget {
  const _ProfileTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
  });
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
    minTileHeight: 58,
    minVerticalPadding: 8,
    leading: _ProfileIconContainer(icon: icon, size: 38, iconSize: 21),
    title: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis),
    subtitle: subtitle == null
        ? null
        : Text(subtitle!, maxLines: 3, overflow: TextOverflow.ellipsis),
    trailing: const Icon(Icons.chevron_right),
    onTap: onTap,
  );
}
