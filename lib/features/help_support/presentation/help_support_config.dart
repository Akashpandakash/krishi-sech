abstract final class HelpSupportConfig {
  static const supportEmail = 'Krishisech@gmail.com';
  static const supportPhone = '';
  static const appVersion = String.fromEnvironment(
    'APP_VERSION',
    defaultValue: '1.0.0+1',
  );

  static bool get hasSupportEmail => supportEmail.trim().isNotEmpty;
  static bool get hasSupportPhone => supportPhone.trim().isNotEmpty;
  static bool get hasProductionContact => hasSupportEmail || hasSupportPhone;
}
