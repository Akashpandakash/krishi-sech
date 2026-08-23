import 'package:flutter/material.dart';
import 'package:krishi_sech/core/config/app_environment.dart';
import 'package:krishi_sech/app/router/app_routes.dart';
import 'package:krishi_sech/app/theme/app_colors.dart';
import 'package:krishi_sech/app/theme/app_motion.dart';
import 'package:krishi_sech/features/login/domain/repositories/auth_repository.dart';
import 'package:krishi_sech/features/login/presentation/auth_scope.dart';
import 'package:krishi_sech/l10n/l10n.dart';
import 'package:krishi_sech/shared/presentation/widgets/app_pressable.dart';

class OtpPageArguments {
  const OtpPageArguments({required this.phone, this.debugOtp});
  final String phone;
  final String? debugOtp;
}

class OtpPage extends StatefulWidget {
  const OtpPage({super.key, required this.arguments});
  final OtpPageArguments arguments;

  @override
  State<OtpPage> createState() => _OtpPageState();
}

class _OtpPageState extends State<OtpPage> {
  final _otpController = TextEditingController();
  final _otpFocusNode = FocusNode();
  bool _isVerifying = false;

  @override
  void initState() {
    super.initState();
    final debugOtp = widget.arguments.debugOtp;
    if (AppEnvironment.demoModeEnabled &&
        debugOtp != null &&
        RegExp(r'^\d{6}$').hasMatch(debugOtp)) {
      _otpController.text = debugOtp;
    }
    _otpController.addListener(_refreshOtpBoxes);
    _otpFocusNode.addListener(_refreshOtpBoxes);
  }

  void _refreshOtpBoxes() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _otpController
      ..removeListener(_refreshOtpBoxes)
      ..dispose();
    _otpFocusNode
      ..removeListener(_refreshOtpBoxes)
      ..dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (_isVerifying) return;
    final otp = _otpController.text.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(otp)) {
      _showFailure(context.l10n.authInvalidOtp);
      return;
    }
    setState(() => _isVerifying = true);
    final controller = AuthScope.of(context);
    final isDemo =
        AppEnvironment.demoModeEnabled &&
        widget.arguments.phone == '+919999999999';
    try {
      final verified = isDemo
          ? await controller.verifyDemoOtp(otp)
          : await controller.verifyOtp(widget.arguments.phone, otp);
      if (!mounted) return;
      final failure = controller.failure;
      if (!verified || failure != null) {
        _showFailure(_failureMessage(failure), retry: _verify);
        return;
      }
      Navigator.of(
        context,
      ).pushNamedAndRemoveUntil(AppRoutes.home, (_) => false);
    } finally {
      if (mounted) setState(() => _isVerifying = false);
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
    AuthFailureType.validation =>
      failure?.message ?? context.l10n.authInvalidOtp,
    _ => context.l10n.authRequestFailed,
  };

  @override
  Widget build(BuildContext context) {
    final authController = AuthScope.of(context);
    final isSubmitting = _isVerifying || authController.isLoading;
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
                const _OtpBackground(),
                Column(
                  children: [
                    _OtpHeader(onBack: () => Navigator.of(context).maybePop()),
                    Expanded(
                      child: SingleChildScrollView(
                        key: const Key('otp_scroll_view'),
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: EdgeInsets.fromLTRB(
                          horizontalPadding,
                          compact ? 4 : 12,
                          horizontalPadding,
                          24 + keyboardInset,
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 520),
                            child: TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0, end: 1),
                              duration: reduceMotion
                                  ? Duration.zero
                                  : AppMotion.page,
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
                                  _OtpBrand(compact: compact),
                                  SizedBox(height: compact ? 14 : 20),
                                  Text(
                                    _verifyHeading(context),
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineMedium
                                        ?.copyWith(
                                          color: AppColors.primaryDark,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: -0.55,
                                        ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _sentMessage(context),
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context).textTheme.bodyLarge
                                        ?.copyWith(
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.onSurfaceVariant,
                                        ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    _maskedPhone(widget.arguments.phone),
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                          color: AppColors.primaryDark,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.35,
                                        ),
                                  ),
                                  Center(
                                    child: TextButton(
                                      key: const Key('otp_change_number'),
                                      onPressed: () =>
                                          Navigator.of(context).maybePop(),
                                      style: TextButton.styleFrom(
                                        foregroundColor: AppColors.primary,
                                        minimumSize: const Size(48, 44),
                                        textStyle: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      child: Text(_changeNumber(context)),
                                    ),
                                  ),
                                  SizedBox(height: compact ? 8 : 14),
                                  _OtpCard(
                                    controller: _otpController,
                                    focusNode: _otpFocusNode,
                                    isSubmitting: isSubmitting,
                                    onVerify: _verify,
                                  ),
                                  const SizedBox(height: 15),
                                  _SecurityMessage(
                                    message: _securityMessage(context),
                                  ),
                                ],
                              ),
                            ),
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

  String _verifyHeading(BuildContext context) =>
      switch (Localizations.localeOf(context).languageCode) {
        'bn' => 'আপনার নম্বর যাচাই করুন',
        'hi' => 'अपना नंबर सत्यापित करें',
        _ => 'Verify Your Number',
      };

  String _sentMessage(BuildContext context) =>
      switch (Localizations.localeOf(context).languageCode) {
        'bn' => 'আমরা ৬ সংখ্যার OTP পাঠিয়েছি',
        'hi' => 'हमने 6 अंकों का OTP भेजा है',
        _ => "We've sent a 6-digit OTP to",
      };

  String _changeNumber(BuildContext context) =>
      switch (Localizations.localeOf(context).languageCode) {
        'bn' => 'নম্বর পরিবর্তন করুন',
        'hi' => 'नंबर बदलें',
        _ => 'Change Number',
      };

  String _securityMessage(BuildContext context) =>
      switch (Localizations.localeOf(context).languageCode) {
        'bn' => 'আপনার নম্বর নিরাপদভাবে যাচাই করা হয়',
        'hi' => 'आपका नंबर सुरक्षित रूप से सत्यापित किया जाता है',
        _ => 'Your number is securely verified',
      };

  String _maskedPhone(String phone) {
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    final local = digits.length > 10
        ? digits.substring(digits.length - 10)
        : digits;
    if (local.length < 4) return phone;
    return '+91 ${local.substring(0, 2)}XXXXXX${local.substring(local.length - 2)}';
  }
}

class _OtpHeader extends StatelessWidget {
  const _OtpHeader({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
      child: Row(
        children: [
          AppPressable(
            haptic: AppPressableHaptic.selection,
            child: IconButton(
              key: const Key('otp_back'),
              onPressed: onBack,
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              icon: const Icon(Icons.arrow_back_rounded),
              color: AppColors.primaryDark,
            ),
          ),
          const Spacer(),
          if (AppEnvironment.demoModeEnabled)
            Container(
              key: const Key('otp_demo_mode_label'),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.lightGreen,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.14),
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
      ),
    );
  }
}

class _OtpBrand extends StatelessWidget {
  const _OtpBrand({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 56.0 : 64.0;
    return Center(
      child: Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(21),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.12)),
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryDark.withValues(alpha: 0.09),
              blurRadius: 18,
              offset: const Offset(0, 7),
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
    );
  }
}

class _OtpCard extends StatelessWidget {
  const _OtpCard({
    required this.controller,
    required this.focusNode,
    required this.isSubmitting,
    required this.onVerify,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool isSubmitting;
  final VoidCallback onVerify;

  @override
  Widget build(BuildContext context) {
    final digits = controller.text.replaceAll(RegExp(r'\D'), '');
    final activeIndex = digits.length.clamp(0, 5);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.97),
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
            context.l10n.authOtpLabel,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppColors.primaryDark,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 13),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: focusNode.requestFocus,
            child: SizedBox(
              height: 58,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Opacity(
                      opacity: 0.01,
                      child: TextField(
                        key: const Key('otp_field'),
                        controller: controller,
                        focusNode: focusNode,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => onVerify(),
                        maxLength: 6,
                        autofillHints: const [AutofillHints.oneTimeCode],
                        decoration: const InputDecoration(
                          counterText: '',
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Row(
                        children: List.generate(6, (index) {
                          final filled = index < digits.length;
                          final active =
                              focusNode.hasFocus &&
                              (index == activeIndex ||
                                  (digits.length == 6 && index == 5));
                          return Expanded(
                            child: AnimatedContainer(
                              key: Key('otp_digit_$index'),
                              duration: AppMotion.fast,
                              curve: AppMotion.standardCurve,
                              margin: EdgeInsets.only(left: index == 0 ? 0 : 6),
                              decoration: BoxDecoration(
                                color: filled
                                    ? AppColors.lightGreen
                                    : const Color(0xFFF9FCF9),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: active
                                      ? AppColors.primary
                                      : AppColors.primary.withValues(
                                          alpha: filled ? 0.28 : 0.14,
                                        ),
                                  width: active ? 1.7 : 1,
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  filled ? digits[index] : '',
                                  style: const TextStyle(
                                    color: AppColors.primaryDark,
                                    fontSize: 23,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          AppPressable(
            enabled: !isSubmitting,
            haptic: AppPressableHaptic.medium,
            child: FilledButton.icon(
              key: const Key('verify_otp_button'),
              onPressed: isSubmitting ? null : onVerify,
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
              label: isSubmitting
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : Text(_verifyButtonLabel(context)),
              iconAlignment: IconAlignment.end,
              icon: isSubmitting
                  ? const SizedBox.shrink()
                  : const Icon(Icons.arrow_forward_rounded, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  String _verifyButtonLabel(BuildContext context) =>
      switch (Localizations.localeOf(context).languageCode) {
        'bn' => 'যাচাই করে এগিয়ে যান',
        'hi' => 'सत्यापित करें और जारी रखें',
        _ => 'Verify & Continue',
      };
}

class _SecurityMessage extends StatelessWidget {
  const _SecurityMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(
          Icons.verified_user_outlined,
          color: AppColors.primary,
          size: 17,
        ),
        const SizedBox(width: 7),
        Flexible(
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _OtpBackground extends StatelessWidget {
  const _OtpBackground();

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
          right: -48,
          child: Icon(
            Icons.eco_rounded,
            size: 148,
            color: AppColors.primary.withValues(alpha: 0.05),
          ),
        ),
        Positioned(
          left: -32,
          top: 178,
          child: Transform.rotate(
            angle: 0.35,
            child: Icon(
              Icons.spa_rounded,
              size: 96,
              color: AppColors.primary.withValues(alpha: 0.04),
            ),
          ),
        ),
      ],
    );
  }
}
