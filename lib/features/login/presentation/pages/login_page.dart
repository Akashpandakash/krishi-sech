import 'package:flutter/material.dart';
import 'package:krishi_sech/core/config/app_environment.dart';
import 'package:krishi_sech/app/router/app_router.dart';
import 'package:krishi_sech/app/router/app_routes.dart';
import 'package:krishi_sech/app/theme/app_colors.dart';
import 'package:krishi_sech/app/theme/app_motion.dart';
import 'package:krishi_sech/l10n/l10n.dart';
import 'package:krishi_sech/features/login/domain/repositories/auth_repository.dart';
import 'package:krishi_sech/features/login/presentation/auth_scope.dart';
import 'package:krishi_sech/features/login/presentation/pages/otp_page.dart';
import 'package:krishi_sech/shared/presentation/widgets/app_pressable.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  static const _demoPhone = '+919999999999';
  static const _demoOtp = '123456';

  final _phoneController = TextEditingController();
  final _phoneFocusNode = FocusNode();
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _phoneFocusNode.addListener(_refreshFocusState);
  }

  void _refreshFocusState() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _phoneFocusNode
      ..removeListener(_refreshFocusState)
      ..dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    if (_isSubmitting) return;
    final digits = _phoneController.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length != 10) {
      _showFailure(context.l10n.authInvalidPhone);
      return;
    }
    final phone = '+91$digits';
    if (AppEnvironment.demoModeEnabled && phone == _demoPhone) {
      _isSubmitting = false;
      AppRouter.navigatorKey.currentState?.pushNamed(
        AppRoutes.otp,
        arguments: const OtpPageArguments(
          phone: _demoPhone,
          debugOtp: _demoOtp,
        ),
      );
      return;
    }
    _isSubmitting = true;
    final controller = AuthScope.of(context);
    try {
      final dispatch = await controller.sendOtp(phone);
      final failure = controller.failure;
      if (dispatch == null || failure != null) {
        if (mounted) {
          _showFailure(_failureMessage(failure), retry: _continue);
        }
        return;
      }
      AppRouter.navigatorKey.currentState?.pushNamed(
        AppRoutes.otp,
        arguments: OtpPageArguments(phone: phone, debugOtp: dispatch.debugOtp),
      );
    } finally {
      if (mounted) _isSubmitting = false;
    }
  }

  Future<void> _continueWithDemo() async {
    if (_isSubmitting || !AppEnvironment.developmentDemoLoginEnabled) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _isSubmitting = true);
    final controller = AuthScope.of(context);
    try {
      final authenticated = await controller.createDevelopmentDemoSession();
      if (!mounted) return;
      if (!authenticated) {
        _showFailure(_failureMessage(controller.failure));
        return;
      }
      AppRouter.navigatorKey.currentState?.pushNamedAndRemoveUntil(
        AppRoutes.home,
        (_) => false,
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showFailure(String message, {VoidCallback? retry}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        action: retry == null
            ? null
            : SnackBarAction(label: context.l10n.retry, onPressed: retry),
      ),
    );
  }

  String _failureMessage(AuthFailure? failure) => switch (failure?.type) {
    AuthFailureType.offline => context.l10n.authOffline,
    AuthFailureType.timeout => context.l10n.authTimeout,
    AuthFailureType.validation => context.l10n.authRequestFailed,
    _ => context.l10n.authRequestFailed,
  };

  @override
  Widget build(BuildContext context) {
    final authController = AuthScope.of(context);
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final reduceMotion = AppMotion.reduceMotion(context);
    return Scaffold(
      backgroundColor: AppColors.paleGreen,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxHeight < 650;
            final horizontalPadding = constraints.maxWidth < 360 ? 18.0 : 24.0;
            return Stack(
              children: [
                const _BackgroundDecoration(),
                SingleChildScrollView(
                  key: const Key('login_scroll_view'),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    compact ? 12 : 22,
                    horizontalPadding,
                    24 + keyboardInset,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: 1),
                        duration: reduceMotion ? Duration.zero : AppMotion.page,
                        curve: AppMotion.standardCurve,
                        builder: (context, value, child) => Opacity(
                          opacity: value,
                          child: Transform.translate(
                            offset: Offset(0, 12 * (1 - value)),
                            child: child,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _BrandHeader(compact: compact),
                            SizedBox(height: compact ? 18 : 26),
                            Text(
                              context.l10n.loginWelcome,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.headlineMedium
                                  ?.copyWith(
                                    color: AppColors.primaryDark,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.55,
                                  ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _companionMessage(context),
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyLarge
                                  ?.copyWith(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                                    height: 1.38,
                                  ),
                            ),
                            SizedBox(height: compact ? 18 : 28),
                            _LoginCard(
                              phoneController: _phoneController,
                              phoneFocusNode: _phoneFocusNode,
                              focused: _phoneFocusNode.hasFocus,
                              loading:
                                  authController.isLoading || _isSubmitting,
                              onContinue: _continue,
                              showDemoLogin:
                                  AppEnvironment.developmentDemoLoginEnabled,
                              onDemoLogin: _continueWithDemo,
                            ),
                            const SizedBox(height: 16),
                            const _TrustRow(),
                            const SizedBox(height: 15),
                            Text(
                              context.l10n.termsNotice,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                                    height: 1.4,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  String _companionMessage(BuildContext context) {
    return switch (Localizations.localeOf(context).languageCode) {
      'bn' => 'আপনার স্মার্ট কৃষি সঙ্গী, প্রতিটি পদক্ষেপে।',
      'hi' => 'हर कदम पर आपका स्मार्ट खेती साथी।',
      _ => 'Your smart farming companion, every step of the way.',
    };
  }
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 64.0 : 74.0;
    return Column(
      children: [
        Container(
          width: size,
          height: size,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.12),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryDark.withValues(alpha: 0.1),
                blurRadius: 22,
                offset: const Offset(0, 9),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(size * 0.2),
            child: Image.asset(
              'assets/logo/krishi_sech_logo.png',
              fit: BoxFit.cover,
              filterQuality: FilterQuality.high,
            ),
          ),
        ),
        if (AppEnvironment.demoModeEnabled) ...[
          const SizedBox(height: 11),
          Container(
            key: const Key('demo_mode_label'),
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.lightGreen,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.15),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.science_outlined,
                  color: AppColors.primary,
                  size: 14,
                ),
                const SizedBox(width: 5),
                Text(
                  context.l10n.demoMode,
                  style: const TextStyle(
                    color: AppColors.primaryDark,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _LoginCard extends StatelessWidget {
  const _LoginCard({
    required this.phoneController,
    required this.phoneFocusNode,
    required this.focused,
    required this.loading,
    required this.onContinue,
    required this.showDemoLogin,
    required this.onDemoLogin,
  });

  final TextEditingController phoneController;
  final FocusNode phoneFocusNode;
  final bool focused;
  final bool loading;
  final VoidCallback onContinue;
  final bool showDemoLogin;
  final VoidCallback onDemoLogin;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.1)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.l10n.mobileNumber,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppColors.primaryDark,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          AnimatedContainer(
            duration: AppMotion.fast,
            curve: AppMotion.standardCurve,
            height: 60,
            decoration: BoxDecoration(
              color: const Color(0xFFF9FCF9),
              borderRadius: BorderRadius.circular(17),
              border: Border.all(
                color: focused
                    ? AppColors.primary
                    : AppColors.primary.withValues(alpha: 0.17),
                width: focused ? 1.6 : 1,
              ),
            ),
            child: Row(
              children: [
                const SizedBox(
                  width: 64,
                  child: Center(
                    child: Text(
                      '+91',
                      style: TextStyle(
                        color: AppColors.primaryDark,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                Container(
                  width: 1,
                  height: 28,
                  color: AppColors.primary.withValues(alpha: 0.16),
                ),
                Expanded(
                  child: TextField(
                    key: const Key('login_mobile_field'),
                    controller: phoneController,
                    focusNode: phoneFocusNode,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => onContinue(),
                    maxLength: 10,
                    style: const TextStyle(
                      color: AppColors.primaryDark,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                    ),
                    decoration: InputDecoration(
                      counterText: '',
                      hintText: _phoneHint(context),
                      hintStyle: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        letterSpacing: 0,
                      ),
                      prefixIcon: const Icon(
                        Icons.phone_outlined,
                        color: AppColors.primary,
                        size: 21,
                      ),
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 18),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              const Icon(
                Icons.lock_outline_rounded,
                color: AppColors.primary,
                size: 17,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  _otpMessage(context),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          AppPressable(
            enabled: !loading,
            haptic: AppPressableHaptic.medium,
            child: FilledButton.icon(
              key: const Key('login_continue'),
              onPressed: loading ? null : onContinue,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 2,
                shadowColor: AppColors.primaryDark.withValues(alpha: 0.22),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                textStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              label: loading
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : Text(context.l10n.continueLabel),
              iconAlignment: IconAlignment.end,
              icon: loading
                  ? const SizedBox.shrink()
                  : const Icon(Icons.arrow_forward_rounded, size: 20),
            ),
          ),
          if (showDemoLogin) ...[
            const SizedBox(height: 11),
            AppPressable(
              enabled: !loading,
              haptic: AppPressableHaptic.light,
              child: OutlinedButton.icon(
                key: const Key('login_demo_account'),
                onPressed: loading ? null : onDemoLogin,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                  foregroundColor: AppColors.primaryDark,
                  backgroundColor: AppColors.paleGreen.withValues(alpha: 0.65),
                  side: BorderSide(
                    color: AppColors.primary.withValues(alpha: 0.36),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                icon: const Icon(Icons.person_outline_rounded, size: 20),
                label: Text(_demoAccountLabel(context)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _phoneHint(BuildContext context) {
    return switch (Localizations.localeOf(context).languageCode) {
      'bn' => '১০ সংখ্যার মোবাইল নম্বর লিখুন',
      'hi' => '10 अंकों का मोबाइल नंबर दर्ज करें',
      _ => 'Enter 10-digit mobile number',
    };
  }

  String _otpMessage(BuildContext context) {
    return switch (Localizations.localeOf(context).languageCode) {
      'bn' => 'আপনার নম্বর যাচাই করতে আমরা একটি OTP পাঠাব।',
      'hi' => 'आपका नंबर सत्यापित करने के लिए हम OTP भेजेंगे।',
      _ => "We'll send an OTP to verify your number.",
    };
  }

  String _demoAccountLabel(BuildContext context) {
    return switch (Localizations.localeOf(context).languageCode) {
      'bn' => 'ডেমো অ্যাকাউন্ট দিয়ে চালিয়ে যান',
      'hi' => 'डेमो अकाउंट से जारी रखें',
      _ => 'Continue with Demo Account',
    };
  }
}

class _TrustRow extends StatelessWidget {
  const _TrustRow();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _TrustItem(
            icon: Icons.verified_user_outlined,
            label: _secureLogin(context),
          ),
        ),
        Container(
          width: 1,
          height: 18,
          margin: const EdgeInsets.symmetric(horizontal: 16),
          color: AppColors.primary.withValues(alpha: 0.16),
        ),
        Expanded(
          child: _TrustItem(
            icon: Icons.sms_outlined,
            label: _otpVerification(context),
          ),
        ),
      ],
    );
  }

  String _secureLogin(BuildContext context) =>
      switch (Localizations.localeOf(context).languageCode) {
        'bn' => 'নিরাপদ লগইন',
        'hi' => 'सुरक्षित लॉगिन',
        _ => 'Secure Login',
      };

  String _otpVerification(BuildContext context) =>
      switch (Localizations.localeOf(context).languageCode) {
        'bn' => 'OTP যাচাই',
        'hi' => 'OTP सत्यापन',
        _ => 'OTP Verification',
      };
}

class _TrustItem extends StatelessWidget {
  const _TrustItem({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: AppColors.primary, size: 17),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            maxLines: 2,
            style: const TextStyle(
              color: AppColors.primaryDark,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              height: 1.15,
            ),
          ),
        ),
      ],
    );
  }
}

class _BackgroundDecoration extends StatelessWidget {
  const _BackgroundDecoration();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFF9FCF8), Color(0xFFEFF8F0)],
              ),
            ),
          ),
        ),
        Positioned(
          top: -48,
          left: -54,
          child: Icon(
            Icons.eco_rounded,
            size: 150,
            color: AppColors.primary.withValues(alpha: 0.055),
          ),
        ),
        Positioned(
          right: -34,
          top: 118,
          child: Transform.rotate(
            angle: -0.35,
            child: Icon(
              Icons.spa_rounded,
              size: 102,
              color: AppColors.primary.withValues(alpha: 0.045),
            ),
          ),
        ),
      ],
    );
  }
}
