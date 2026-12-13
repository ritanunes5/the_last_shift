
import 'package:flutter/foundation.dart';

class PowerSystem extends ChangeNotifier {
  static const double maxEnergy = 100.0;

  static const double baseConsumptionPerMinute = 10.0;
  static const double cameraConsumptionPerMinute = 12.0;

  final double consumptionMultiplier;

  PowerSystem({
    this.consumptionMultiplier = 1.0,
  }) : assert(consumptionMultiplier > 0);

  double _energy = maxEnergy;

  bool _camerasOpen = false;

  double get energy => _energy;

  int get percentage => _energy.ceil();

  double get progress => _energy / maxEnergy;

  bool get hasPower => _energy > 0;

  bool get camerasOpen => _camerasOpen;

  bool get emergencyLightsOn => hasPower;

  bool get isLowPower => _energy <= 20;

  double get consumptionPerMinute {
    if (!hasPower) return 0;

    final consumption =
        baseConsumptionPerMinute +
            (_camerasOpen ? cameraConsumptionPerMinute : 0);

    return consumption * consumptionMultiplier;
  }

  int get usageLevel {
    if (!hasPower) return 0;

    return _camerasOpen ? 2 : 1;
  }

  void setCamerasOpen(bool open) {
    final newState = open && hasPower;

    if (_camerasOpen == newState) return;

    _camerasOpen = newState;
    notifyListeners();
  }

  void update(double deltaSeconds) {
    if (!deltaSeconds.isFinite ||
        deltaSeconds <= 0 ||
        !hasPower) {
      return;
    }

    final consumption =
        consumptionPerMinute * deltaSeconds / 60;

    _energy = (_energy - consumption)
        .clamp(0.0, maxEnergy)
        .toDouble();

    if (!hasPower) {
      _camerasOpen = false;
    }

    notifyListeners();
  }

  void restoreEnergy(double amount) {
    if (!amount.isFinite || amount <= 0) return;

    final newEnergy = (_energy + amount)
        .clamp(0.0, maxEnergy)
        .toDouble();

    if (newEnergy == _energy) return;

    _energy = newEnergy;
    notifyListeners();
  }

  void reset() {
    _energy = maxEnergy;
    _camerasOpen = false;

    notifyListeners();
  }
}
