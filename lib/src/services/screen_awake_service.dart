import 'package:wakelock_plus/wakelock_plus.dart';

/// External boundary for keeping the screen from turning off automatically.
///
/// [WakelockScreenAwakeService] in production; replaced with a spy in tests.
abstract interface class ScreenAwakeService {
  Future<void> enable();

  Future<void> disable();
}

/// [ScreenAwakeService] implementation backed by wakelock_plus.
class WakelockScreenAwakeService implements ScreenAwakeService {
  const WakelockScreenAwakeService();

  @override
  Future<void> enable() => WakelockPlus.enable();

  @override
  Future<void> disable() => WakelockPlus.disable();
}
