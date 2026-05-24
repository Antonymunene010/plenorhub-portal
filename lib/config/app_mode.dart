/// Build-time app mode flag.
///
/// Pass `--dart-define=APP_MODE=admin` to build the admin portal.
/// Defaults to merchant mode if not specified.
enum AppMode { merchant, admin }

class AppModeConfig {
  static const _modeStr =
      String.fromEnvironment('APP_MODE', defaultValue: 'merchant');

  static AppMode get current =>
      _modeStr == 'admin' ? AppMode.admin : AppMode.merchant;

  static bool get isAdmin => current == AppMode.admin;
  static bool get isMerchant => current == AppMode.merchant;

  static String get appTitle =>
      isAdmin ? 'PlenorHub Admin' : 'PlenorHub Merchant';
}
