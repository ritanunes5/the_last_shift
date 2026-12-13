import 'animatronic.dart';

class NightDifficulty {
  final double speedMultiplier;
  final double energyMultiplier;

  final Map<AnimatronicType, double> activationDelays;

  const NightDifficulty({
    required this.speedMultiplier,
    required this.energyMultiplier,
    required this.activationDelays,
  });

  // NOITE 1 — FÁCIL
  static const easy = NightDifficulty(
    speedMultiplier: 1.0,
    energyMultiplier: 1.0,
    activationDelays: {
      AnimatronicType.bonnie: 120,
      AnimatronicType.chica: 180,
      AnimatronicType.foxy: double.infinity,
      AnimatronicType.freddy: double.infinity,
    },
  );

  // NOITE 2 — MÉDIA
  static const medium = NightDifficulty(
    speedMultiplier: 1.20,
    energyMultiplier: 1.15,
    activationDelays: {
      AnimatronicType.bonnie: 90,
      AnimatronicType.chica: 135,
      AnimatronicType.foxy: 210,
      AnimatronicType.freddy: double.infinity,
    },
  );

  // NOITE 3 — DIFÍCIL (FINAL BOSS)
  static const hard = NightDifficulty(
    speedMultiplier: 1.45,
    energyMultiplier: 1.30,
    activationDelays: {
      AnimatronicType.bonnie: 60,
      AnimatronicType.chica: 90,
      AnimatronicType.foxy: 135,
      AnimatronicType.freddy: 180,
    },
  );

  static NightDifficulty forNight(int nightNumber) {
    switch (nightNumber) {
      case 1:
        return easy;

      case 2:
        return medium;

      case 3:
        return hard;

      default:
        throw ArgumentError.value(
          nightNumber,
          'nightNumber',
          'Noite inválida.',
        );
    }
  }

  double activationDelayFor(AnimatronicType type) {
    return activationDelays[type]!;
  }
}