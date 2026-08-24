import 'package:flutter/material.dart';
import 'package:krishi_sech/app/router/app_routes.dart';
import 'package:krishi_sech/app/theme/app_colors.dart';
import 'package:krishi_sech/app/theme/app_motion.dart';
import 'package:krishi_sech/l10n/l10n.dart';
import 'package:krishi_sech/shared/presentation/widgets/app_pressable.dart';

class OnboardingSecondPlaceholderPage extends StatelessWidget {
  const OnboardingSecondPlaceholderPage({super.key});

  void _openLogin(BuildContext context) {
    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paleGreen,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxHeight < 700;
            final horizontalPadding = constraints.maxWidth < 360 ? 18.0 : 24.0;
            final heroHeight = (constraints.maxHeight * 0.31).clamp(
              compact ? 204.0 : 226.0,
              310.0,
            );

            return Stack(
              children: [
                const _CornerLeaves(
                  alignment: Alignment.topLeft,
                  rotation: -0.28,
                ),
                const _CornerLeaves(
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
                          4,
                          horizontalPadding,
                          compact ? 12 : 18,
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 620),
                            child: Column(
                              children: [
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    key: const Key('onboarding_second_skip'),
                                    onPressed: () => _openLogin(context),
                                    style: TextButton.styleFrom(
                                      minimumSize: const Size(64, 48),
                                      foregroundColor: AppColors.primary,
                                      textStyle: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    child: Text(context.l10n.skip),
                                  ),
                                ),
                                SizedBox(height: compact ? 2 : 8),
                                const _Heading(),
                                SizedBox(height: compact ? 10 : 14),
                                ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 470,
                                  ),
                                  child: Text(
                                    context.l10n.onboarding2Description,
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context).textTheme.bodyLarge
                                        ?.copyWith(
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.onSurfaceVariant,
                                          fontSize: 15.5,
                                          height: 1.42,
                                        ),
                                  ),
                                ),
                                SizedBox(height: compact ? 16 : 22),
                                _FarmerVisual(height: heroHeight),
                                SizedBox(height: compact ? 14 : 18),
                                const _FeatureCard(),
                                const SizedBox(height: 12),
                                const _AiAssistantCard(),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 620),
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            horizontalPadding,
                            compact ? 8 : 12,
                            horizontalPadding,
                            compact ? 14 : 18,
                          ),
                          child: _BottomNavigation(
                            onBack: () {
                              Navigator.of(
                                context,
                              ).pushReplacementNamed(AppRoutes.onboarding);
                            },
                            onNext: () {
                              Navigator.of(
                                context,
                              ).pushReplacementNamed(AppRoutes.onboardingThird);
                            },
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
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading();

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.headlineLarge?.copyWith(
      fontWeight: FontWeight.w900,
      letterSpacing: -0.8,
      height: 1.05,
    );

    return Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            context.l10n.onboarding2HeadingLine1,
            style: style?.copyWith(color: AppColors.primaryDark),
          ),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            context.l10n.onboarding2HeadingLine2,
            style: style?.copyWith(color: AppColors.primary),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: 46,
          height: 4,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      ],
    );
  }
}

class _FarmerVisual extends StatelessWidget {
  const _FarmerVisual({required this.height});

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
            color: AppColors.primaryDark.withValues(alpha: 0.14),
            blurRadius: 24,
            offset: const Offset(0, 11),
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
              alignment: const Alignment(0, 0.12),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0, 0.52, 1],
                  colors: [
                    Color(0x0FFFFFFF),
                    Color(0x0014532D),
                    Color(0x66103320),
                  ],
                ),
              ),
            ),
            const Positioned.fill(
              child: Padding(
                padding: EdgeInsets.fromLTRB(8, 30, 8, 0),
                child: _FarmerAiInteraction(),
              ),
            ),
            const Positioned(top: 14, right: 14, child: _PlantDoctorCard()),
          ],
        ),
      ),
    );
  }
}

class _FarmerAiInteraction extends StatelessWidget {
  const _FarmerAiInteraction();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final farmerWidth = (constraints.maxWidth * 0.39).clamp(118.0, 190.0);
        final robotSize = (constraints.maxWidth * 0.17).clamp(54.0, 78.0);
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: constraints.maxWidth * 0.12,
              bottom: -2,
              width: farmerWidth,
              height: constraints.maxHeight * 0.88,
              child: const CustomPaint(painter: _IndianFarmerPainter()),
            ),
            Positioned(
              left: constraints.maxWidth * 0.46,
              bottom: constraints.maxHeight * 0.29,
              width: constraints.maxWidth * 0.22,
              height: constraints.maxHeight * 0.25,
              child: const CustomPaint(painter: _GuidancePainter()),
            ),
            Positioned(
              right: constraints.maxWidth * 0.13,
              bottom: constraints.maxHeight * 0.18,
              child: _AiRobotBadge(size: robotSize),
            ),
            Positioned(
              right: constraints.maxWidth * 0.03,
              bottom: 10,
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.92),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.2),
                  ),
                ),
                child: const Icon(
                  Icons.eco_rounded,
                  color: AppColors.primary,
                  size: 24,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _IndianFarmerPainter extends CustomPainter {
  const _IndianFarmerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 160;
    final sy = size.height / 190;
    canvas.save();
    canvas.scale(sx, sy);

    final outline = Paint()
      ..color = const Color(0xFF173629)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final shirt = Paint()..color = const Color(0xFF185B35);
    final shirtLight = Paint()..color = const Color(0xFF2D7B49);
    final skin = Paint()..color = const Color(0xFFB8754D);
    final skinShade = Paint()..color = const Color(0xFF8E4E34);
    final turban = Paint()..color = const Color(0xFFE09A3E);
    final turbanShade = Paint()..color = const Color(0xFFB96E29);

    final body = Path()
      ..moveTo(34, 190)
      ..lineTo(39, 137)
      ..quadraticBezierTo(53, 119, 78, 116)
      ..quadraticBezierTo(106, 118, 123, 137)
      ..lineTo(132, 190)
      ..close();
    canvas.drawPath(body, shirt);
    canvas.drawPath(body, outline);

    final shoulder = Path()
      ..moveTo(43, 139)
      ..quadraticBezierTo(62, 127, 78, 142)
      ..quadraticBezierTo(96, 126, 121, 140)
      ..lineTo(124, 158)
      ..quadraticBezierTo(100, 142, 79, 157)
      ..quadraticBezierTo(60, 142, 39, 158)
      ..close();
    canvas.drawPath(shoulder, shirtLight);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(67, 103, 24, 27),
        const Radius.circular(8),
      ),
      skinShade,
    );
    final face = Path()
      ..moveTo(54, 52)
      ..quadraticBezierTo(80, 37, 106, 54)
      ..lineTo(103, 88)
      ..quadraticBezierTo(98, 113, 80, 118)
      ..quadraticBezierTo(60, 111, 55, 88)
      ..close();
    canvas.drawPath(face, skin);
    canvas.drawOval(const Rect.fromLTWH(49, 69, 10, 18), skinShade);
    canvas.drawOval(const Rect.fromLTWH(101, 69, 10, 18), skinShade);

    final turbanTop = Path()
      ..moveTo(45, 58)
      ..quadraticBezierTo(48, 20, 80, 15)
      ..quadraticBezierTo(108, 20, 111, 57)
      ..quadraticBezierTo(79, 47, 45, 58)
      ..close();
    canvas.drawPath(turbanTop, turban);
    canvas.drawPath(turbanTop, outline);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(46, 49, 66, 18),
        const Radius.circular(10),
      ),
      turbanShade,
    );
    canvas.drawPath(
      Path()
        ..moveTo(61, 23)
        ..quadraticBezierTo(73, 38, 63, 55)
        ..moveTo(84, 17)
        ..quadraticBezierTo(92, 34, 85, 52),
      outline..color = const Color(0xFFB8661F),
    );

    final features = Paint()
      ..color = const Color(0xFF39271F)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(63, 77), const Offset(69, 77), features);
    canvas.drawLine(const Offset(91, 77), const Offset(97, 77), features);
    final moustache = Path()
      ..moveTo(65, 95)
      ..quadraticBezierTo(75, 88, 80, 97)
      ..quadraticBezierTo(86, 88, 97, 95)
      ..quadraticBezierTo(88, 102, 80, 99)
      ..quadraticBezierTo(73, 102, 65, 95)
      ..close();
    canvas.drawPath(moustache, features..style = PaintingStyle.fill);
    final beard = Path()
      ..moveTo(59, 96)
      ..quadraticBezierTo(64, 119, 80, 125)
      ..quadraticBezierTo(98, 118, 102, 96)
      ..quadraticBezierTo(96, 115, 80, 118)
      ..quadraticBezierTo(65, 114, 59, 96)
      ..close();
    canvas.drawPath(beard, Paint()..color = const Color(0x66342620));
    canvas.drawPath(
      Path()
        ..moveTo(73, 106)
        ..quadraticBezierTo(81, 111, 89, 106),
      outline..color = const Color(0xFF7D3F2B),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _IndianFarmerPainter oldDelegate) => false;
}

class _GuidancePainter extends CustomPainter {
  const _GuidancePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.9)
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    for (var index = 0; index < 5; index++) {
      final progress = index / 5;
      final x = size.width * progress;
      final y = size.height * (0.68 - (0.42 * progress));
      canvas.drawCircle(Offset(x, y), 2.2, paint);
    }
    canvas.drawLine(
      Offset(size.width * 0.78, size.height * 0.3),
      Offset(size.width, size.height * 0.18),
      paint,
    );
    canvas.drawLine(
      Offset(size.width, size.height * 0.18),
      Offset(size.width * 0.87, size.height * 0.14),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _GuidancePainter oldDelegate) => false;
}

class _AiRobotBadge extends StatelessWidget {
  const _AiRobotBadge({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.95),
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFF9EE2B0), width: 2),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: 0.18),
            blurRadius: 14,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(
            Icons.smart_toy_outlined,
            color: AppColors.primary,
            size: size * 0.52,
          ),
          Positioned(
            right: size * 0.05,
            top: size * 0.04,
            child: Icon(
              Icons.auto_awesome,
              color: const Color(0xFFF2A33A),
              size: size * 0.25,
            ),
          ),
        ],
      ),
    );
  }
}

class _PlantDoctorCard extends StatelessWidget {
  const _PlantDoctorCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(11, 9, 12, 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 12,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircleAvatar(
            radius: 16,
            backgroundColor: AppColors.lightGreen,
            child: Icon(
              Icons.health_and_safety_outlined,
              size: 18,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n.plantDoctor,
                style: const TextStyle(
                  color: AppColors.primaryDark,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                context.l10n.cropLooksHealthy,
                style: const TextStyle(fontSize: 8.5, color: AppColors.primary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard();

  @override
  Widget build(BuildContext context) {
    final features = [
      _FeatureData(Icons.camera_alt_outlined, context.l10n.diseaseDetection),
      _FeatureData(Icons.cloud_outlined, context.l10n.weatherAlerts),
      _FeatureData(Icons.water_drop_outlined, context.l10n.irrigationAdvice),
      _FeatureData(Icons.science_outlined, context.l10n.fertilizerGuide),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.1)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: features
            .map((feature) => Expanded(child: _FeatureColumn(data: feature)))
            .toList(),
      ),
    );
  }
}

class _FeatureColumn extends StatelessWidget {
  const _FeatureColumn({required this.data});

  final _FeatureData data;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: const BoxDecoration(
            color: AppColors.lightGreen,
            shape: BoxShape.circle,
          ),
          child: Icon(data.icon, color: AppColors.primary, size: 25),
        ),
        const SizedBox(height: 8),
        Text(
          data.title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.primaryDark,
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            height: 1.15,
          ),
        ),
      ],
    );
  }
}

class _AiAssistantCard extends StatelessWidget {
  const _AiAssistantCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDark],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 19,
            backgroundColor: Colors.white24,
            child: Icon(Icons.smart_toy_outlined, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.aiAssistant247,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  context.l10n.aiAssistant247Subtitle,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12.5,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.auto_awesome_outlined, color: Colors.white70),
        ],
      ),
    );
  }
}

class _BottomNavigation extends StatelessWidget {
  const _BottomNavigation({required this.onBack, required this.onNext});

  final VoidCallback onBack;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const _PageIndicators(activeIndex: 1),
        const SizedBox(height: 7),
        const Text(
          'Step 2 of 3',
          style: TextStyle(
            color: Color(0xFF65736A),
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: AppPressable(
                haptic: AppPressableHaptic.selection,
                child: SizedBox(
                  height: 54,
                  child: OutlinedButton.icon(
                    key: const Key('onboarding_second_back'),
                    onPressed: onBack,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primaryDark,
                      side: BorderSide(
                        color: AppColors.primary.withValues(alpha: 0.2),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    icon: const Icon(Icons.arrow_back_rounded, size: 20),
                    label: Text(context.l10n.back),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppPressable(
                haptic: AppPressableHaptic.selection,
                child: SizedBox(
                  height: 54,
                  child: FilledButton.icon(
                    key: const Key('onboarding_second_next'),
                    onPressed: onNext,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 2,
                      shadowColor: AppColors.primaryDark.withValues(
                        alpha: 0.24,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    label: Text(context.l10n.next),
                    iconAlignment: IconAlignment.end,
                    icon: const Icon(Icons.arrow_forward_rounded, size: 20),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PageIndicators extends StatelessWidget {
  const _PageIndicators({required this.activeIndex});

  final int activeIndex;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(3, (index) {
        final active = index == activeIndex;
        return AnimatedContainer(
          duration: AppMotion.standard,
          curve: AppMotion.standardCurve,
          width: active ? 22 : 7,
          height: 7,
          margin: const EdgeInsets.symmetric(horizontal: 3),
          decoration: BoxDecoration(
            color: active
                ? AppColors.primary
                : AppColors.primary.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(8),
          ),
        );
      }),
    );
  }
}

class _CornerLeaves extends StatelessWidget {
  const _CornerLeaves({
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

class _FeatureData {
  const _FeatureData(this.icon, this.title);

  final IconData icon;
  final String title;
}
