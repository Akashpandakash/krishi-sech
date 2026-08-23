import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:krishi_sech/app/router/app_routes.dart';
import 'package:krishi_sech/app/theme/app_colors.dart';
import 'package:krishi_sech/app/theme/app_motion.dart';
import 'package:krishi_sech/l10n/l10n.dart';
import 'package:krishi_sech/shared/presentation/widgets/app_pressable.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 760),
    )..forward();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [0, 0.62, 1],
            colors: [Color(0xFFFFFFFF), Color(0xFFF7FBF7), Color(0xFFEDF7EE)],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxHeight < 700;
              final narrow = constraints.maxWidth < 360;
              final horizontalPadding = narrow ? 18.0 : 24.0;
              final contentWidth = math.min(constraints.maxWidth, 620.0);
              final heroHeight = (constraints.maxHeight * 0.35).clamp(
                compact ? 206.0 : 232.0,
                320.0,
              );

              return Stack(
                children: [
                  const _CornerLeaf(
                    alignment: Alignment.topLeft,
                    rotation: -0.28,
                  ),
                  const _CornerLeaf(
                    alignment: Alignment.topRight,
                    rotation: 0.24,
                    mirror: true,
                  ),
                  Column(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          physics: const ClampingScrollPhysics(),
                          padding: EdgeInsets.fromLTRB(
                            horizontalPadding,
                            compact ? 4 : 8,
                            horizontalPadding,
                            compact ? 12 : 18,
                          ),
                          child: Center(
                            child: SizedBox(
                              width: contentWidth,
                              child: Column(
                                children: [
                                  _Entrance(
                                    controller: _entranceController,
                                    interval: const Interval(0, 0.46),
                                    offset: const Offset(0, -0.025),
                                    child: const _TopBar(),
                                  ),
                                  SizedBox(height: compact ? 14 : 18),
                                  _Entrance(
                                    controller: _entranceController,
                                    interval: const Interval(0.1, 0.62),
                                    child: const _Introduction(),
                                  ),
                                  SizedBox(height: compact ? 16 : 22),
                                  _Entrance(
                                    controller: _entranceController,
                                    interval: const Interval(0.2, 0.74),
                                    child: _FarmVisual(height: heroHeight),
                                  ),
                                  SizedBox(height: compact ? 14 : 18),
                                  _Entrance(
                                    controller: _entranceController,
                                    interval: const Interval(0.32, 0.86),
                                    child: const _Benefits(),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      Center(
                        child: SizedBox(
                          width: contentWidth,
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                              horizontalPadding,
                              compact ? 8 : 12,
                              horizontalPadding,
                              compact ? 14 : 18,
                            ),
                            child: _Entrance(
                              controller: _entranceController,
                              interval: const Interval(0.46, 1),
                              offset: const Offset(0, 0.025),
                              child: const _BottomActions(),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.1)),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryDark.withValues(alpha: 0.08),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Image.asset('assets/logo/krishi_sech_logo.png'),
        ),
        const SizedBox(width: 11),
        const Expanded(
          child: Text(
            'KRISHI SECH',
            maxLines: 1,
            overflow: TextOverflow.fade,
            style: TextStyle(
              color: AppColors.primaryDark,
              fontSize: 15,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.25,
            ),
          ),
        ),
        TextButton(
          key: const Key('onboarding_skip'),
          onPressed: () {
            Navigator.of(context).pushReplacementNamed(AppRoutes.login);
          },
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primary,
            minimumSize: const Size(64, 48),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            textStyle: const TextStyle(fontWeight: FontWeight.w700),
          ),
          child: Text(context.l10n.skip),
        ),
      ],
    );
  }
}

class _Introduction extends StatelessWidget {
  const _Introduction();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          'Plan Better.\nGrow Better.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.displaySmall?.copyWith(
            color: AppColors.primaryDark,
            fontSize: 42,
            fontWeight: FontWeight.w900,
            height: 1.04,
            letterSpacing: -1.25,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: 44,
          height: 3,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(99),
          ),
        ),
        const SizedBox(height: 12),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Text(
            'Manage your crops, get smart farming guidance, and make better decisions every day.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: const Color(0xFF53645A),
              fontSize: 16.5,
              height: 1.48,
            ),
          ),
        ),
      ],
    );
  }
}

class _FarmVisual extends StatelessWidget {
  const _FarmVisual({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: 0.15),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/images/splash_farmland.png',
              fit: BoxFit.cover,
              alignment: Alignment.center,
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0, 0.55, 1],
                  colors: [
                    Color(0x12FFFFFF),
                    Color(0x0014532D),
                    Color(0x66103320),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 16,
              bottom: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.eco_rounded, color: AppColors.primary, size: 18),
                    SizedBox(width: 7),
                    Text(
                      'Your farm. Your future.',
                      style: TextStyle(
                        color: AppColors.primaryDark,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Benefits extends StatelessWidget {
  const _Benefits();

  @override
  Widget build(BuildContext context) {
    const benefits = [
      _BenefitData(Icons.calendar_month_outlined, 'Plan Your\nCrops'),
      _BenefitData(Icons.auto_awesome_outlined, 'Get Smart\nAdvice'),
      _BenefitData(Icons.trending_up_rounded, 'Improve Your\nYield'),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.08)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var index = 0; index < benefits.length; index++) ...[
            Expanded(child: _BenefitItem(data: benefits[index])),
            if (index != benefits.length - 1)
              Container(
                width: 1,
                height: 76,
                margin: const EdgeInsets.only(top: 4),
                color: AppColors.primary.withValues(alpha: 0.1),
              ),
          ],
        ],
      ),
    );
  }
}

class _BenefitItem extends StatelessWidget {
  const _BenefitItem({required this.data});

  final _BenefitData data;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 54,
          height: 54,
          decoration: const BoxDecoration(
            color: AppColors.lightGreen,
            shape: BoxShape.circle,
          ),
          child: Icon(data.icon, color: AppColors.primary, size: 27),
        ),
        const SizedBox(height: 9),
        Text(
          data.label,
          textAlign: TextAlign.center,
          maxLines: 2,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: AppColors.primaryDark,
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            height: 1.2,
          ),
        ),
      ],
    );
  }
}

class _BottomActions extends StatelessWidget {
  const _BottomActions();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const _StepDot(active: true),
            const SizedBox(width: 7),
            const _StepDot(),
            const SizedBox(width: 7),
            const _StepDot(),
            const SizedBox(width: 12),
            Text(
              'Step 1 of 3',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: const Color(0xFF65736A),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        AppPressable(
          haptic: AppPressableHaptic.selection,
          child: SizedBox(
            width: double.infinity,
            height: 60,
            child: FilledButton(
              key: const Key('onboarding_next'),
              onPressed: () {
                Navigator.of(
                  context,
                ).pushReplacementNamed(AppRoutes.onboardingSecond);
              },
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 2,
                shadowColor: AppColors.primaryDark.withValues(alpha: 0.24),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                textStyle: const TextStyle(
                  fontSize: 17.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(context.l10n.next),
                  const SizedBox(width: 9),
                  const Icon(Icons.arrow_forward_rounded, size: 21),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _StepDot extends StatelessWidget {
  const _StepDot({this.active = false});

  final bool active;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: AppMotion.standard,
      curve: AppMotion.standardCurve,
      width: active ? 25 : 7,
      height: 7,
      decoration: BoxDecoration(
        color: active
            ? AppColors.primary
            : AppColors.primary.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(99),
      ),
    );
  }
}

class _Entrance extends StatelessWidget {
  const _Entrance({
    required this.controller,
    required this.interval,
    required this.child,
    this.offset = const Offset(0, 0.035),
  });

  final AnimationController controller;
  final Interval interval;
  final Offset offset;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (AppMotion.reduceMotion(context)) return child;
    final animation = CurvedAnimation(
      parent: controller,
      curve: Interval(
        interval.begin,
        interval.end,
        curve: AppMotion.emphasizedCurve,
      ),
    );
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: offset,
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    );
  }
}

class _CornerLeaf extends StatelessWidget {
  const _CornerLeaf({
    required this.alignment,
    required this.rotation,
    this.mirror = false,
  });

  final Alignment alignment;
  final double rotation;
  final bool mirror;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: Align(
          alignment: alignment,
          child: Transform.translate(
            offset: Offset(mirror ? 42 : -42, -38),
            child: Transform.rotate(
              angle: rotation,
              child: Transform.flip(
                flipX: mirror,
                child: Icon(
                  Icons.eco_rounded,
                  size: 136,
                  color: AppColors.primary.withValues(alpha: 0.045),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BenefitData {
  const _BenefitData(this.icon, this.label);

  final IconData icon;
  final String label;
}
