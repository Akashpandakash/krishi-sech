import 'dart:async';

import 'package:flutter/material.dart';
import 'package:krishi_sech/app/theme/app_colors.dart';
import 'package:krishi_sech/app/theme/app_motion.dart';
import 'package:krishi_sech/shared/presentation/widgets/app_pressable.dart';

@immutable
class HomeHeroCampaign {
  const HomeHeroCampaign({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.label,
    required this.ctaLabel,
    required this.destination,
    this.contextText,
    this.imageAsset,
    this.icon = Icons.agriculture_rounded,
    this.active = true,
    this.enabled = true,
    this.sponsored = false,
    this.priority = 0,
  });

  final String id;
  final String title;
  final String subtitle;
  final String label;
  final String ctaLabel;
  final String destination;
  final String? contextText;
  final String? imageAsset;
  final IconData icon;
  final bool active;
  final bool enabled;
  final bool sponsored;
  final int priority;
}

class HomeHeroCarousel extends StatefulWidget {
  const HomeHeroCarousel({
    super.key,
    required this.campaigns,
    required this.onCampaignTap,
    required this.sponsoredLabel,
    this.autoSlideInterval = const Duration(milliseconds: 4500),
  });

  final List<HomeHeroCampaign> campaigns;
  final ValueChanged<HomeHeroCampaign> onCampaignTap;
  final String sponsoredLabel;
  final Duration autoSlideInterval;

  @override
  State<HomeHeroCarousel> createState() => _HomeHeroCarouselState();
}

class _HomeHeroCarouselState extends State<HomeHeroCarousel> {
  static const _loopMultiplier = 10000;

  late final PageController _pageController;
  Timer? _autoSlideTimer;
  int _currentPage = 0;
  late int _physicalPage;

  List<HomeHeroCampaign> get _campaigns {
    final active = widget.campaigns.where((item) => item.active).toList();
    active.sort((a, b) => b.priority.compareTo(a.priority));
    return active;
  }

  @override
  void initState() {
    super.initState();
    final campaignCount = _campaigns.length;
    _physicalPage = campaignCount > 1 ? campaignCount * _loopMultiplier : 0;
    _pageController = PageController(initialPage: _physicalPage);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _restartAutoSlide();
  }

  @override
  void didUpdateWidget(HomeHeroCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldActiveCount = oldWidget.campaigns
        .where((campaign) => campaign.active)
        .length;
    final activeCount = _campaigns.length;
    if (oldActiveCount != activeCount ||
        oldWidget.autoSlideInterval != widget.autoSlideInterval) {
      if (oldActiveCount != activeCount) {
        _currentPage = 0;
        _physicalPage = activeCount > 1 ? activeCount * _loopMultiplier : 0;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _pageController.hasClients && activeCount > 0) {
            _pageController.jumpToPage(_physicalPage);
          }
        });
      }
      _restartAutoSlide();
    }
  }

  void _restartAutoSlide() {
    _autoSlideTimer?.cancel();
    if (_campaigns.length < 2 || AppMotion.reduceMotion(context)) return;
    _autoSlideTimer = Timer(widget.autoSlideInterval, _showNextCampaign);
  }

  void _showNextCampaign() {
    if (!mounted || !_pageController.hasClients || _campaigns.length < 2) {
      return;
    }
    _pageController.animateToPage(
      _physicalPage + 1,
      duration: AppMotion.page,
      curve: AppMotion.emphasizedCurve,
    );
  }

  void _onPageChanged(int page) {
    _physicalPage = page;
    final logicalPage = page % _campaigns.length;
    if (_currentPage != logicalPage) {
      setState(() => _currentPage = logicalPage);
    }
    _restartAutoSlide();
  }

  @override
  void dispose() {
    _autoSlideTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final campaigns = _campaigns;
    if (campaigns.isEmpty) return const SizedBox.shrink();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 244,
          child: PageView.builder(
            key: const Key('home_hero_carousel'),
            controller: _pageController,
            itemCount: campaigns.length == 1 ? 1 : null,
            onPageChanged: _onPageChanged,
            itemBuilder: (context, index) {
              final logicalIndex = index % campaigns.length;
              return _HeroCampaignCard(
                campaign: campaigns[logicalIndex],
                sponsoredLabel: widget.sponsoredLabel,
                onTap: () => widget.onCampaignTap(campaigns[logicalIndex]),
              );
            },
          ),
        ),
        if (campaigns.length > 1) ...[
          const SizedBox(height: 9),
          Semantics(
            label: '${_currentPage + 1} of ${campaigns.length}',
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                campaigns.length,
                (index) => AnimatedContainer(
                  key: Key('home_hero_dot_$index'),
                  duration: AppMotion.standard,
                  curve: AppMotion.standardCurve,
                  width: index == _currentPage ? 20 : 7,
                  height: 7,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: index == _currentPage
                        ? AppColors.primary
                        : AppColors.primary.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _HeroCampaignCard extends StatelessWidget {
  const _HeroCampaignCard({
    required this.campaign,
    required this.sponsoredLabel,
    required this.onTap,
  });

  final HomeHeroCampaign campaign;
  final String sponsoredLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 1),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(26),
        clipBehavior: Clip.antiAlias,
        child: AppPressable(
          key: Key('home_hero_${campaign.id}'),
          enabled: campaign.enabled,
          onTap: campaign.enabled ? onTap : null,
          child: Ink(
            decoration: const BoxDecoration(color: AppColors.primaryDark),
            child: Stack(
              fit: StackFit.expand,
              children: [
                _CampaignVisual(campaign: campaign),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [Color(0xF2184F30), Color(0x99184F30)],
                    ),
                  ),
                ),
                Positioned(
                  right: 16,
                  top: 16,
                  child: Icon(
                    campaign.icon,
                    size: 48,
                    color: Colors.white.withValues(alpha: 0.78),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(child: _CampaignLabel(campaign.label)),
                          if (campaign.sponsored) ...[
                            const SizedBox(width: 7),
                            _CampaignLabel(sponsoredLabel),
                          ],
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        campaign.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              height: 1.08,
                            ),
                      ),
                      if (campaign.contextText case final contextText?) ...[
                        const SizedBox(height: 5),
                        Text(
                          contextText,
                          key: campaign.id == 'seasonal_advice'
                              ? const Key('seasonal_advice_title')
                              : null,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                      const SizedBox(height: 4),
                      Text(
                        campaign.subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                          height: 1.25,
                        ),
                      ),
                      const Spacer(),
                      FilledButton.icon(
                        key: campaign.id == 'seasonal_advice'
                            ? const Key('view_seasonal_recommendation')
                            : Key('home_hero_cta_${campaign.id}'),
                        onPressed: campaign.enabled ? onTap : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.primaryDark,
                          minimumSize: const Size(0, 44),
                        ),
                        icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                        label: Text(campaign.ctaLabel),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CampaignVisual extends StatelessWidget {
  const _CampaignVisual({required this.campaign});

  final HomeHeroCampaign campaign;

  @override
  Widget build(BuildContext context) {
    final asset = campaign.imageAsset;
    if (asset == null || asset.isEmpty) return _fallback();
    return Image.asset(
      asset,
      fit: BoxFit.cover,
      alignment: const Alignment(0, 0.2),
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, _, _) => _fallback(),
    );
  }

  Widget _fallback() => DecoratedBox(
    key: Key('home_hero_fallback_${campaign.id}'),
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF2E7D4F), Color(0xFF123F29)],
      ),
    ),
    child: Align(
      alignment: const Alignment(0.82, 0.2),
      child: Icon(
        campaign.icon,
        size: 112,
        color: Colors.white.withValues(alpha: 0.12),
      ),
    ),
  );
}

class _CampaignLabel extends StatelessWidget {
  const _CampaignLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.18),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.5,
      ),
    ),
  );
}
