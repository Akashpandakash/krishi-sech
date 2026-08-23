import 'dart:async';

import 'package:flutter/material.dart';
import 'package:krishi_sech/app/theme/app_colors.dart';
import 'package:krishi_sech/app/theme/app_motion.dart';
import 'package:krishi_sech/shared/presentation/widgets/app_pressable.dart';

@immutable
class SponsoredAdvertisement {
  const SponsoredAdvertisement({
    required this.id,
    required this.advertiserName,
    required this.accessibilityLabel,
    this.imageAsset,
    this.destination,
    this.fallbackIcon = Icons.campaign_rounded,
    this.fallbackColor = AppColors.primary,
    this.priority = 0,
    this.active = true,
  });

  final String id;
  final String? imageAsset;
  final String advertiserName;
  final String accessibilityLabel;
  final String? destination;
  final IconData fallbackIcon;
  final Color fallbackColor;
  final int priority;
  final bool active;
}

class SponsoredAdsCarousel extends StatefulWidget {
  const SponsoredAdsCarousel({
    super.key,
    required this.advertisements,
    required this.sponsoredLabel,
    this.onAdvertisementTap,
    this.autoSlideInterval = const Duration(milliseconds: 4700),
  });

  final List<SponsoredAdvertisement> advertisements;
  final String sponsoredLabel;
  final ValueChanged<SponsoredAdvertisement>? onAdvertisementTap;
  final Duration autoSlideInterval;

  @override
  State<SponsoredAdsCarousel> createState() => _SponsoredAdsCarouselState();
}

class _SponsoredAdsCarouselState extends State<SponsoredAdsCarousel> {
  static const _loopMultiplier = 10000;
  static const _artworkAspectRatio = 1536 / 518;

  late final PageController _controller;
  late int _physicalPage;
  Timer? _autoSlideTimer;
  int _logicalPage = 0;

  List<SponsoredAdvertisement> get _advertisements {
    final active = widget.advertisements
        .where((advertisement) => advertisement.active)
        .toList();
    active.sort((a, b) => b.priority.compareTo(a.priority));
    return active;
  }

  @override
  void initState() {
    super.initState();
    final count = _advertisements.length;
    _physicalPage = count > 1 ? count * _loopMultiplier : 0;
    _controller = PageController(initialPage: _physicalPage);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _restartTimer();
  }

  @override
  void didUpdateWidget(SponsoredAdsCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldCount = oldWidget.advertisements
        .where((advertisement) => advertisement.active)
        .length;
    final count = _advertisements.length;
    if (oldCount != count) {
      _logicalPage = 0;
      _physicalPage = count > 1 ? count * _loopMultiplier : 0;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && count > 0 && _controller.hasClients) {
          _controller.jumpToPage(_physicalPage);
        }
      });
    }
    if (oldCount != count ||
        oldWidget.autoSlideInterval != widget.autoSlideInterval) {
      _restartTimer();
    }
  }

  void _restartTimer() {
    _autoSlideTimer?.cancel();
    if (_advertisements.length < 2 || AppMotion.reduceMotion(context)) return;
    _autoSlideTimer = Timer(widget.autoSlideInterval, _showNext);
  }

  void _showNext() {
    if (!mounted || !_controller.hasClients || _advertisements.length < 2) {
      return;
    }
    _controller.animateToPage(
      _physicalPage + 1,
      duration: AppMotion.page,
      curve: AppMotion.emphasizedCurve,
    );
  }

  void _onPageChanged(int page) {
    _physicalPage = page;
    final logicalPage = page % _advertisements.length;
    if (_logicalPage != logicalPage) {
      setState(() => _logicalPage = logicalPage);
    }
    _restartTimer();
  }

  @override
  void dispose() {
    _autoSlideTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final advertisements = _advertisements;
    if (advertisements.isEmpty) return const SizedBox.shrink();

    return Column(
      key: const Key('home_sponsored_ads_carousel'),
      mainAxisSize: MainAxisSize.min,
      children: [
        AspectRatio(
          aspectRatio: _artworkAspectRatio,
          child: PageView.builder(
            key: const Key('sponsored_ads_page_view'),
            controller: _controller,
            itemCount: advertisements.length == 1 ? 1 : null,
            onPageChanged: _onPageChanged,
            itemBuilder: (context, index) {
              final advertisement =
                  advertisements[index % advertisements.length];
              return _SponsoredAdvertisementCard(
                advertisement: advertisement,
                sponsoredLabel: widget.sponsoredLabel,
                onTap:
                    advertisement.destination == null ||
                        widget.onAdvertisementTap == null
                    ? null
                    : () => widget.onAdvertisementTap!(advertisement),
              );
            },
          ),
        ),
        if (advertisements.length > 1) ...[
          const SizedBox(height: 7),
          Semantics(
            label: '${_logicalPage + 1} of ${advertisements.length}',
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                advertisements.length,
                (index) => AnimatedContainer(
                  key: Key('sponsored_ad_dot_$index'),
                  duration: AppMotion.standard,
                  width: index == _logicalPage ? 16 : 6,
                  height: 6,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: index == _logicalPage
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

class _SponsoredAdvertisementCard extends StatelessWidget {
  const _SponsoredAdvertisementCard({
    required this.advertisement,
    required this.sponsoredLabel,
    required this.onTap,
  });

  final SponsoredAdvertisement advertisement;
  final String sponsoredLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    label: advertisement.accessibilityLabel,
    button: onTap != null,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 1),
      child: AppPressable(
        key: Key('sponsored_ad_${advertisement.id}'),
        enabled: onTap != null,
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            fit: StackFit.expand,
            children: [
              _AdvertisementArtwork(advertisement: advertisement),
              Positioned(
                top: 9,
                left: 9,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.62),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    sponsoredLabel,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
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

class _AdvertisementArtwork extends StatelessWidget {
  const _AdvertisementArtwork({required this.advertisement});

  final SponsoredAdvertisement advertisement;

  @override
  Widget build(BuildContext context) {
    final fallback = _AdvertisementFallback(advertisement: advertisement);
    final asset = advertisement.imageAsset;
    if (asset == null || asset.isEmpty) return fallback;
    return Image.asset(
      asset,
      fit: BoxFit.cover,
      filterQuality: FilterQuality.medium,
      frameBuilder: (context, child, frame, _) =>
          frame == null ? fallback : child,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}

class _AdvertisementFallback extends StatelessWidget {
  const _AdvertisementFallback({required this.advertisement});

  final SponsoredAdvertisement advertisement;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    key: Key('sponsored_ad_fallback_${advertisement.id}'),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          advertisement.fallbackColor.withValues(alpha: 0.92),
          advertisement.fallbackColor.withValues(alpha: 0.64),
        ],
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              advertisement.advertiserName,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Icon(
            advertisement.fallbackIcon,
            size: 50,
            color: Colors.white.withValues(alpha: 0.86),
          ),
        ],
      ),
    ),
  );
}
