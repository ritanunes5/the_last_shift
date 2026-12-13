import 'package:flutter_test/flutter_test.dart';

import 'package:the_last_shift/game/animatronic.dart';
import 'package:the_last_shift/game/night_timer.dart';
import 'package:the_last_shift/game/power_system.dart';
import 'package:the_last_shift/game/night_difficulty.dart';
import 'package:the_last_shift/game/game_balance_settings.dart';
import 'package:the_last_shift/models/game_notification.dart';

void main() {
  group('NightTimer', () {
    test('Estado inicial, arranque, pausa e reinicialização', () {
      final timer = NightTimer();

      addTearDown(timer.dispose);

      expect(timer.elapsedSeconds, 0);
      expect(timer.formattedTime, '00:00');
      expect(timer.progress, 0.0);
      expect(timer.isRunning, isFalse);
      expect(timer.isFinished, isFalse);
      expect(NightTimer.totalSeconds, 360);

      timer.start();

      expect(timer.isRunning, isTrue);

      timer.pause();

      expect(timer.isRunning, isFalse);

      timer.resume();

      expect(timer.isRunning, isTrue);

      timer.reset();

      expect(timer.elapsedSeconds, 0);
      expect(timer.formattedTime, '00:00');
      expect(timer.progress, 0.0);
      expect(timer.isRunning, isFalse);
      expect(timer.isFinished, isFalse);
    });
  });

  group('PowerSystem', () {
    test('Consumo normal de energia durante um minuto', () {
      final power = PowerSystem();

      addTearDown(power.dispose);

      expect(power.energy, 100.0);
      expect(power.percentage, 100);
      expect(power.hasPower, isTrue);
      expect(power.usageLevel, 1);

      power.update(60);

      expect(power.energy, closeTo(90.0, 0.0001));
      expect(power.percentage, 90);
      expect(power.progress, closeTo(0.9, 0.0001));
      expect(power.hasPower, isTrue);
    });

    test('Câmaras aumentam o consumo de energia', () {
      final power = PowerSystem();

      addTearDown(power.dispose);

      power.setCamerasOpen(true);

      expect(power.camerasOpen, isTrue);
      expect(power.usageLevel, 2);
      expect(power.consumptionPerMinute, 22.0);

      power.update(60);

      expect(power.energy, closeTo(78.0, 0.0001));

      power.setCamerasOpen(false);

      expect(power.camerasOpen, isFalse);
      expect(power.consumptionPerMinute, 10.0);
      expect(power.usageLevel, 1);
    });

    test('Energia não ultrapassa os limites permitidos', () {
      final power = PowerSystem();

      addTearDown(power.dispose);

      power.setCamerasOpen(true);

      power.update(600);

      expect(power.energy, 0.0);
      expect(power.hasPower, isFalse);
      expect(power.camerasOpen, isFalse);
      expect(power.emergencyLightsOn, isFalse);
      expect(power.isLowPower, isTrue);
      expect(power.usageLevel, 0);

      power.setCamerasOpen(true);

      expect(power.camerasOpen, isFalse);

      power.restoreEnergy(150);

      expect(power.energy, 100.0);
      expect(power.hasPower, isTrue);
      expect(power.isLowPower, isFalse);

      power.update(60);
      power.reset();

      expect(power.energy, 100.0);
      expect(power.camerasOpen, isFalse);
    });
  });

  group('NightDifficulty', () {
    test('Dificuldade aumenta progressivamente entre as noites', () {
      final easy = NightDifficulty.forNight(1);
      final medium = NightDifficulty.forNight(2);
      final hard = NightDifficulty.forNight(3);

      expect(easy.speedMultiplier, 1.0);

      expect(medium.speedMultiplier, greaterThan(easy.speedMultiplier));

      expect(hard.speedMultiplier, greaterThan(medium.speedMultiplier));

      expect(medium.energyMultiplier, greaterThan(easy.energyMultiplier));

      expect(hard.energyMultiplier, greaterThan(medium.energyMultiplier));

      expect(easy.activationDelayFor(AnimatronicType.freddy), double.infinity);

      expect(
        medium.activationDelayFor(AnimatronicType.freddy),
        double.infinity,
      );

      expect(hard.activationDelayFor(AnimatronicType.freddy), 180.0);

      expect(easy.activationDelayFor(AnimatronicType.foxy), double.infinity);

      expect(medium.activationDelayFor(AnimatronicType.foxy), 210.0);

      expect(hard.activationDelayFor(AnimatronicType.foxy), 135.0);
    });

    test('Números de noites inválidos são rejeitados', () {
      expect(() => NightDifficulty.forNight(0), throwsArgumentError);

      expect(() => NightDifficulty.forNight(4), throwsArgumentError);

      expect(() => NightDifficulty.forNight(-1), throwsArgumentError);
    });
  });

  group('GameBalanceSettings', () {
    test('Configuração remota modifica a dificuldade base', () {
      final settings = GameBalanceSettings.fromMap({
        'speed_multiplier': 1.5,
        'energy_multiplier': 2,
      });

      final base = NightDifficulty.forNight(2);

      final difficulty = settings.applyTo(base);

      expect(difficulty.speedMultiplier, closeTo(1.8, 0.0001));

      expect(difficulty.energyMultiplier, closeTo(2.3, 0.0001));

      expect(difficulty.activationDelays, equals(base.activationDelays));

      expect(base.speedMultiplier, 1.2);
      expect(base.energyMultiplier, 1.15);

      final power = PowerSystem(
        consumptionMultiplier: difficulty.energyMultiplier,
      );

      addTearDown(power.dispose);

      power.update(60);

      expect(power.energy, closeTo(77.0, 0.0001));
    });
  });

  group('GameNotification', () {
    test('Dados do Supabase são convertidos corretamente', () {
      final notification = GameNotification.fromMap({
        'id': 42,
        'player_id': 'test-player-id',
        'title': 'Nova noite desbloqueada!',
        'message': 'Desbloqueaste a Noite 2!',
        'type': 'night_unlocked',
        'target_route': '/select-night',
        'is_read': false,
        'created_at': '2026-12-13T00:00:00Z',
      });

      expect(notification.id, 42);
      expect(notification.playerId, 'test-player-id');
      expect(notification.title, 'Nova noite desbloqueada!');
      expect(notification.message, 'Desbloqueaste a Noite 2!');
      expect(notification.type, 'night_unlocked');
      expect(notification.targetRoute, '/select-night');
      expect(notification.isRead, isFalse);

      expect(notification.createdAt.toUtc(), DateTime.utc(2026, 12, 13));
    });
  });
}
