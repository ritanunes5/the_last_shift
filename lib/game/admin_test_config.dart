import 'animatronic.dart';

class AdminTestConfig {
  final int nightNumber;
  final String characterAsset;
  final Set<AnimatronicType> activeAnimatronics;

  final bool invulnerable;
  final bool fastActivation;
  final bool infiniteEnergy;
  final bool unlimitedTime;
  final bool debugLogs;

  AdminTestConfig({
    required this.nightNumber,
    required this.characterAsset,
    required Set<AnimatronicType> activeAnimatronics,
    required this.invulnerable,
    required this.fastActivation,
    required this.infiniteEnergy,
    this.unlimitedTime = false,
    required this.debugLogs,
  }) : activeAnimatronics = Set.unmodifiable(activeAnimatronics);

  double activationDelayFor(AnimatronicType type, double normalDelay) {
    if (!activeAnimatronics.contains(type)) {
      return double.infinity;
    }

    if (fastActivation) {
      return 10.0;
    }

    return normalDelay.isFinite ? normalDelay : 180.0;
  }
}
