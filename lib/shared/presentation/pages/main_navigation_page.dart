import 'package:flutter/material.dart';
import 'package:krishi_sech/features/ai_assistant/presentation/pages/ai_assistant_page.dart';
import 'package:krishi_sech/features/home/presentation/pages/home_page.dart';
import 'package:krishi_sech/features/market/presentation/pages/market_page.dart';
import 'package:krishi_sech/features/my_crop/presentation/pages/my_crop_page.dart';
import 'package:krishi_sech/features/profile/presentation/pages/profile_page.dart';
import 'package:krishi_sech/app/theme/app_motion.dart';
import 'package:krishi_sech/l10n/l10n.dart';
import 'package:krishi_sech/shared/presentation/widgets/app_pressable.dart';

class MainNavigationPage extends StatefulWidget {
  const MainNavigationPage({
    this.initialIndex = 0,
    this.marketInitialTab = 0,
    super.key,
  });

  final int initialIndex;
  final int marketInitialTab;

  @override
  State<MainNavigationPage> createState() => _MainNavigationPageState();
}

class _MainNavigationPageState extends State<MainNavigationPage> {
  late int _currentIndex;
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = [
      const HomePage(),
      const MyCropPage(),
      const AiAssistantPage(),
      MarketPage(initialTab: widget.marketInitialTab),
      const ProfilePage(),
    ];
    _currentIndex = widget.initialIndex.clamp(0, _pages.length - 1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _AnimatedTabStack(index: _currentIndex, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() => _currentIndex = index);
        },
        destinations: [
          AppPressable(
            haptic: AppPressableHaptic.selection,
            child: NavigationDestination(
              icon: const _NavigationIcon(icon: Icons.home_outlined),
              selectedIcon: const _NavigationIcon(
                icon: Icons.home,
                selected: true,
              ),
              label: context.l10n.navHome,
            ),
          ),
          AppPressable(
            haptic: AppPressableHaptic.selection,
            child: NavigationDestination(
              icon: const _NavigationIcon(icon: Icons.eco_outlined),
              selectedIcon: const _NavigationIcon(
                icon: Icons.eco,
                selected: true,
              ),
              label: context.l10n.navMyCrops,
            ),
          ),
          AppPressable(
            haptic: AppPressableHaptic.selection,
            child: NavigationDestination(
              icon: const _NavigationIcon(icon: Icons.auto_awesome_outlined),
              selectedIcon: const _NavigationIcon(
                icon: Icons.auto_awesome,
                selected: true,
                highlighted: true,
              ),
              label: context.l10n.navAiAssistant,
            ),
          ),
          AppPressable(
            haptic: AppPressableHaptic.selection,
            child: NavigationDestination(
              icon: const _NavigationIcon(icon: Icons.storefront_outlined),
              selectedIcon: const _NavigationIcon(
                icon: Icons.storefront,
                selected: true,
              ),
              label: context.l10n.navMarket,
            ),
          ),
          AppPressable(
            haptic: AppPressableHaptic.selection,
            child: NavigationDestination(
              icon: const _NavigationIcon(icon: Icons.person_outline),
              selectedIcon: const _NavigationIcon(
                icon: Icons.person,
                selected: true,
              ),
              label: context.l10n.navProfile,
            ),
          ),
        ],
      ),
    );
  }
}

class _AnimatedTabStack extends StatefulWidget {
  const _AnimatedTabStack({required this.index, required this.children});

  final int index;
  final List<Widget> children;

  @override
  State<_AnimatedTabStack> createState() => _AnimatedTabStackState();
}

class _AnimatedTabStackState extends State<_AnimatedTabStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppMotion.standard,
      value: 1,
    );
    _opacity = CurvedAnimation(
      parent: _controller,
      curve: AppMotion.standardCurve,
    ).drive(Tween<double>(begin: 0.9, end: 1));
  }

  @override
  void didUpdateWidget(covariant _AnimatedTabStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index != oldWidget.index) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = AppMotion.reduceMotion(context);
    final stack = IndexedStack(index: widget.index, children: widget.children);
    if (reduceMotion) return stack;
    return FadeTransition(opacity: _opacity, child: stack);
  }
}

class _NavigationIcon extends StatelessWidget {
  const _NavigationIcon({
    required this.icon,
    this.selected = false,
    this.highlighted = false,
  });

  final IconData icon;
  final bool selected;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = AppMotion.reduceMotion(context);
    return AnimatedScale(
      scale: selected && !reduceMotion ? 1.08 : 1,
      duration: reduceMotion ? Duration.zero : AppMotion.standard,
      curve: AppMotion.emphasizedCurve,
      child: AnimatedContainer(
        duration: reduceMotion ? Duration.zero : AppMotion.standard,
        curve: AppMotion.standardCurve,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: highlighted && selected
              ? [
                  BoxShadow(
                    color: Theme.of(
                      context,
                    ).colorScheme.primary.withValues(alpha: 0.18),
                    blurRadius: 12,
                    spreadRadius: 1,
                  ),
                ]
              : const [],
        ),
        child: Icon(icon),
      ),
    );
  }
}
