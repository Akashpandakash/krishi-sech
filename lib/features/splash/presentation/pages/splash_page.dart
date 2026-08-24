import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:krishi_sech/app/router/app_routes.dart';
import 'package:krishi_sech/app/theme/app_colors.dart';
import 'package:krishi_sech/core/config/app_environment.dart';
import 'package:krishi_sech/core/localization/locale_scope.dart';
import 'package:krishi_sech/features/login/presentation/auth_scope.dart';
import 'package:krishi_sech/l10n/l10n.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animationController;
  late final Animation<double> _brandFade;
  late final Animation<double> _brandScale;
  late final Animation<double> _loadingFade;
  Timer? _navigationTimer;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1250),
    );
    _brandFade = CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0, 0.68, curve: Curves.easeOutCubic),
    );
    _brandScale = Tween<double>(begin: 0.95, end: 1).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0, 0.78, curve: Curves.easeOutCubic),
      ),
    );
    _loadingFade = CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.52, 1, curve: Curves.easeOut),
    );
    _animationController.forward();
    _navigationTimer = Timer(const Duration(seconds: 3), _openNextScreen);
  }

  void _openNextScreen() {
    if (!mounted) return;
    final authController = AuthScope.of(context);
    if (authController.isLoading) {
      _navigationTimer = Timer(
        const Duration(milliseconds: 250),
        _openNextScreen,
      );
      return;
    }
    final hasSavedLocale = LocaleScope.of(context).hasSavedLocale;
    Navigator.of(context).pushReplacementNamed(
      AppEnvironment.forceOnboardingForDebug
          ? AppRoutes.onboarding
          : authController.isAuthenticated
          ? AppRoutes.home
          : hasSavedLocale
          ? AppRoutes.login
          : AppRoutes.onboarding,
    );
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _animationController.dispose();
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
            stops: [0, 0.48, 1],
            colors: [Color(0xFFFFFFFF), Color(0xFFF8FCF8), Color(0xFFEAF6EC)],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxHeight < 680;
              final veryCompact = constraints.maxHeight < 580;
              final contentWidth = math.min(constraints.maxWidth, 620.0);
              final fieldHeight =
                  (constraints.maxHeight * (compact ? 0.42 : 0.45)).clamp(
                    210.0,
                    430.0,
                  );

              return Stack(
                fit: StackFit.expand,
                children: [
                  const _LeafDecoration(
                    alignment: Alignment.topLeft,
                    rotation: -0.18,
                  ),
                  const _LeafDecoration(
                    alignment: Alignment.topRight,
                    rotation: 0.2,
                    mirrored: true,
                  ),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: SizedBox(
                      height: fieldHeight,
                      child: const _FarmlandVisual(),
                    ),
                  ),
                  Align(
                    alignment: Alignment.topCenter,
                    child: SizedBox(
                      width: contentWidth,
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          24,
                          veryCompact
                              ? 12
                              : compact
                              ? 22
                              : 40,
                          24,
                          fieldHeight - (compact ? 52 : 46),
                        ),
                        child: Center(
                          child: FadeTransition(
                            opacity: _brandFade,
                            child: ScaleTransition(
                              scale: _brandScale,
                              child: _Brand(
                                compact: compact,
                                veryCompact: veryCompact,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: FadeTransition(
                      opacity: _loadingFade,
                      child: Padding(
                        padding: EdgeInsets.only(bottom: compact ? 34 : 46),
                        child: const _LoadingStatus(),
                      ),
                    ),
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

class _Brand extends StatelessWidget {
  const _Brand({required this.compact, required this.veryCompact});

  final bool compact;
  final bool veryCompact;

  @override
  Widget build(BuildContext context) {
    final logoSize = veryCompact
        ? 96.0
        : compact
        ? 112.0
        : 134.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Logo(size: logoSize),
        SizedBox(
          height: veryCompact
              ? 10
              : compact
              ? 13
              : 16,
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            context.l10n.splashTitle,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineLarge?.copyWith(
              color: AppColors.primaryDark,
              fontSize: veryCompact
                  ? 28
                  : compact
                  ? 32
                  : 38,
              fontWeight: FontWeight.w800,
              height: 1.05,
              letterSpacing: 2.4,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: 42,
          height: 2.5,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(99),
          ),
        ),
        SizedBox(height: veryCompact ? 8 : 10),
        Text(
          context.l10n.splashTagline,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: const Color(0xFF52705C),
            fontSize: veryCompact ? 14 : 16,
            fontWeight: FontWeight.w500,
            height: 1.35,
            letterSpacing: 0.15,
          ),
        ),
      ],
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.045),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(size * 0.25),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.08)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: 0.09),
            blurRadius: 28,
            spreadRadius: -8,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.2),
        child: Image.asset(
          'assets/logo/krishi_sech_logo.png',
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
        ),
      ),
    );
  }
}

class _FarmlandVisual extends StatelessWidget {
  const _FarmlandVisual();

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ColorFiltered(
          colorFilter: const ColorFilter.matrix([
            1.06,
            0,
            0,
            0,
            -4,
            0,
            1.08,
            0,
            0,
            -3,
            0,
            0,
            1.02,
            0,
            -2,
            0,
            0,
            0,
            1,
            0,
          ]),
          child: Image.asset(
            'assets/images/splash_farmland.png',
            fit: BoxFit.cover,
            alignment: const Alignment(0, 0.08),
            filterQuality: FilterQuality.high,
          ),
        ),
        IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0, 0.15, 0.34, 0.72, 1],
                colors: [
                  const Color(0xFFEAF6EC),
                  const Color(0xFFEAF6EC).withValues(alpha: 0.92),
                  const Color(0xFFEAF6EC).withValues(alpha: 0),
                  const Color(0xFF173F26).withValues(alpha: 0.04),
                  const Color(0xFF092C19).withValues(alpha: 0.62),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _LoadingStatus extends StatelessWidget {
  const _LoadingStatus();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.l10n.loading,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox.square(
            dimension: 21,
            child: CircularProgressIndicator(
              color: Color(0xFFF4FFF6),
              strokeWidth: 2,
              strokeCap: StrokeCap.round,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            context.l10n.loading,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Colors.white.withValues(alpha: 0.92),
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _LeafDecoration extends StatelessWidget {
  const _LeafDecoration({
    required this.alignment,
    required this.rotation,
    this.mirrored = false,
  });

  final Alignment alignment;
  final double rotation;
  final bool mirrored;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: Transform.translate(
        offset: Offset(mirrored ? 34 : -34, -32),
        child: Transform.scale(
          scaleX: mirrored ? -1 : 1,
          child: Transform.rotate(
            angle: rotation,
            child: Opacity(
              opacity: 0.34,
              child: SizedBox(
                width: 124,
                height: 118,
                child: Stack(
                  children: [
                    Positioned(
                      left: 12,
                      top: 8,
                      child: Transform.rotate(
                        angle: -0.42,
                        child: const Icon(
                          Icons.eco_rounded,
                          size: 72,
                          color: Color(0xFFB8DDBD),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 8,
                      bottom: 8,
                      child: Transform.rotate(
                        angle: 0.36,
                        child: const Icon(
                          Icons.eco_rounded,
                          size: 56,
                          color: Color(0xFFD2EAD5),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
