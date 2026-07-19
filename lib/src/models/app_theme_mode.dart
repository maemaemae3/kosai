/// The app-wide appearance theme options.
enum AppThemeMode {
  /// Follows the device's system setting.
  system('システム'),

  /// Always displays the light theme.
  light('ライト'),

  /// Always displays the dark theme.
  dark('ダーク');

  const AppThemeMode(this.label);

  /// Display name on the settings screen.
  final String label;
}
