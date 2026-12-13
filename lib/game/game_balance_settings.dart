import 'night_difficulty.dart';

class GameBalanceSettings {
  final double speedMultiplier;
  final double energyMultiplier;

  const GameBalanceSettings({
    this.speedMultiplier = 1.0,
    this.energyMultiplier = 1.0,
  });

  factory GameBalanceSettings.fromMap(Map<String, dynamic> map) {
    return GameBalanceSettings(
      speedMultiplier: (map['speed_multiplier'] as num).toDouble(),
      energyMultiplier: (map['energy_multiplier'] as num).toDouble(),
    );
  }

  NightDifficulty applyTo(NightDifficulty base) {
    return NightDifficulty(
      speedMultiplier: base.speedMultiplier * speedMultiplier,
      energyMultiplier: base.energyMultiplier * energyMultiplier,
      activationDelays: base.activationDelays,
    );
  }
}
