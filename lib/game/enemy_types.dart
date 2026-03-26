import 'dart:math';
import '../utils/constants.dart';
import 'enemy.dart';

// ── Enemigos base ────────────────────────────────────────────────────────────

class Imp extends Enemy {
  Imp({required double x, required double y, int tier = 1})
      : super(
          x: x, y: y,
          health: 40 + (tier - 1) * 20,
          speed: 90.0 + (tier - 1) * 15,
          contactDamage: 8, projectileDamage: 10,
          attackCooldown: 1.5, radius: 11.0,
          canShoot: true, scoreValue: 100 * tier,
          typeName: 'Imp',
        );
}

class Demon extends Enemy {
  Demon({required double x, required double y, int tier = 1})
      : super(
          x: x, y: y,
          health: 120 + (tier - 1) * 60,
          speed: 55.0 + (tier - 1) * 10,
          contactDamage: 25, projectileDamage: 0,
          attackCooldown: 0.8, radius: 16.0,
          canShoot: false, scoreValue: 200 * tier,
          typeName: 'Demon',
        );
}

class Cacodemon extends Enemy {
  Cacodemon({required double x, required double y, int tier = 1})
      : super(
          x: x, y: y,
          health: 80 + (tier - 1) * 40,
          speed: 65.0 + (tier - 1) * 12,
          contactDamage: 12, projectileDamage: 15,
          attackCooldown: 2.0, radius: 18.0,
          canShoot: true, scoreValue: 300 * tier,
          typeName: 'Cacodemon',
        );
}

// ── Nuevos enemigos ──────────────────────────────────────────────────────────

/// Phantom: invisible hasta que ataca, dispara en ráfaga
class Phantom extends Enemy {
  double _fadeTimer = 0;
  bool isVisible = false;

  Phantom({required double x, required double y, int tier = 1})
      : super(
          x: x, y: y,
          health: 60 + (tier - 1) * 30,
          speed: 100.0,
          contactDamage: 10, projectileDamage: 18,
          attackCooldown: 2.5, radius: 13.0,
          canShoot: true, scoreValue: 400 * tier,
          typeName: 'Phantom',
        );

  @override
  void update(double dt, double playerX, double playerY) {
    super.update(dt, playerX, playerY);
    _fadeTimer += dt;
    // Aparece cada 3s durante 1s
    isVisible = (_fadeTimer % 4.0) < 1.0;
  }
}

/// VoidBeast: tanque con escudo de energía (inmune 50% del tiempo)
class VoidBeast extends Enemy {
  bool shieldActive = true;
  double _shieldTimer = 0;
  static const double shieldCycle = 4.0;

  VoidBeast({required double x, required double y, int tier = 1})
      : super(
          x: x, y: y,
          health: 200 + (tier - 1) * 100,
          speed: 45.0,
          contactDamage: 30, projectileDamage: 20,
          attackCooldown: 1.2, radius: 20.0,
          canShoot: true, scoreValue: 600 * tier,
          typeName: 'VoidBeast',
        );

  @override
  void update(double dt, double playerX, double playerY) {
    super.update(dt, playerX, playerY);
    _shieldTimer += dt;
    shieldActive = (_shieldTimer % shieldCycle) < shieldCycle * 0.5;
  }

  @override
  void takeDamage(int amount) {
    if (shieldActive) {
      // Absorbe 70% del daño cuando escudo activo
      super.takeDamage((amount * 0.3).round());
    } else {
      super.takeDamage(amount);
    }
  }
}

// ── Boss base ────────────────────────────────────────────────────────────────

abstract class Boss extends Enemy {
  int phase = 1;
  int maxPhases;
  BossType bossType;
  double enrageTimer = 0;
  bool isEnraged = false;

  Boss({
    required double x, required double y,
    required int health,
    required double speed,
    required int contactDamage,
    required int projectileDamage,
    required double attackCooldown,
    required double radius,
    required int scoreValue,
    required String typeName,
    required this.bossType,
    this.maxPhases = 2,
  }) : super(
          x: x, y: y,
          health: health, speed: speed,
          contactDamage: contactDamage,
          projectileDamage: projectileDamage,
          attackCooldown: attackCooldown,
          radius: radius,
          canShoot: true,
          scoreValue: scoreValue,
          typeName: typeName,
        );

  double get phaseHealthThreshold => 1.0 - (phase / maxPhases);

  @override
  void update(double dt, double playerX, double playerY) {
    super.update(dt, playerX, playerY);
    enrageTimer += dt;
    // Boss se enrabia si lleva >30s en combate
    if (enrageTimer > 30 && !isEnraged) {
      isEnraged = true;
      speed *= 1.3;
    }
    // Cambio de fase
    if (phase < maxPhases && healthPercent < phaseHealthThreshold) {
      phase++;
      speed *= 1.2;
      attackCooldown *= 0.75;
    }
  }
}

/// Boss 1 – InfernoGuardian (niveles 10)
class InfernoGuardian extends Boss {
  InfernoGuardian({required double x, required double y, int tier = 1})
      : super(
          x: x, y: y,
          health: 500 + (tier - 1) * 200,
          speed: 70.0,
          contactDamage: 40, projectileDamage: 25,
          attackCooldown: 1.0, radius: 28.0,
          scoreValue: 2000 * tier,
          typeName: 'InfernoGuardian',
          bossType: BossType.infernoGuardian,
          maxPhases: 2,
        );
}

/// Boss 2 – VoidColossus (niveles 20)
class VoidColossus extends Boss {
  VoidColossus({required double x, required double y, int tier = 1})
      : super(
          x: x, y: y,
          health: 900 + (tier - 1) * 300,
          speed: 55.0,
          contactDamage: 55, projectileDamage: 35,
          attackCooldown: 0.9, radius: 36.0,
          scoreValue: 4000 * tier,
          typeName: 'VoidColossus',
          bossType: BossType.voidColossus,
          maxPhases: 3,
        );
}

/// Boss 3 – AbyssLord (nivel 30 / final)
class AbyssLord extends Boss {
  double summonTimer = 0;

  AbyssLord({required double x, required double y, int tier = 1})
      : super(
          x: x, y: y,
          health: 1500 + (tier - 1) * 500,
          speed: 80.0,
          contactDamage: 70, projectileDamage: 45,
          attackCooldown: 0.7, radius: 40.0,
          scoreValue: 8000 * tier,
          typeName: 'AbyssLord',
          bossType: BossType.abyssLord,
          maxPhases: 3,
        );

  bool get shouldSummon {
    return summonTimer <= 0 && phase >= 2;
  }

  void resetSummonTimer() {
    summonTimer = 8.0;
  }

  @override
  void update(double dt, double playerX, double playerY) {
    super.update(dt, playerX, playerY);
    summonTimer -= dt;
    if (summonTimer < 0) summonTimer = 0;
  }
}
