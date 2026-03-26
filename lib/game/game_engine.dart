import 'dart:math';
import '../utils/constants.dart';
import '../utils/audio_manager.dart';
import '../rendering/effects.dart';
import 'player.dart';
import 'enemy.dart';
import 'enemy_types.dart';
import 'projectile.dart';
import 'pickup.dart';
import 'weapon.dart';
import 'game_map.dart';
import 'levels.dart';
import 'collision.dart';
import 'procedural_generator.dart';

class GameEngine {
  GameState state = GameState.menu;
  GameMode mode = GameMode.online;
  late Player player;
  late GameMap currentMap;
  late CollisionSystem collision;
  late WeaponManager weaponManager;
  List<Projectile> projectiles = [];
  int currentLevel = 0;
  int killCount = 0;
  int totalKills = 0;

  List<ParticleEffect> particles = [];
  List<ShockwaveEffect> shockwaves = [];

  // Boss state
  Boss? activeBoss;
  bool bossDefeated = false;
  String? bossIntroName;
  double bossIntroTimer = 0;

  // Modo offline: generador procedural
  late ProceduralGenerator _procGen;
  int _offlineSeed = 0;

  final AudioManager audio = AudioManager();

  GameEngine() {
    player = Player(x: 0, y: 0);
    weaponManager = WeaponManager();
    _procGen = ProceduralGenerator(42);
    _loadLevel(0);
  }

  void _loadLevel(int level) {
    currentLevel = level;

    if (mode == GameMode.online) {
      currentMap = Levels.getLevel(level);
    } else {
      // Modo offline: generación procedural
      _procGen = ProceduralGenerator(_offlineSeed + level * 17);
      currentMap = _procGen.generate(level);
    }

    collision = CollisionSystem(currentMap);
    projectiles.clear();
    particles.clear();
    shockwaves.clear();
    killCount = 0;
    activeBoss = null;
    bossDefeated = false;

    player.reset(currentMap.playerSpawnX, currentMap.playerSpawnY);
    weaponManager = WeaponManager();

    // Configurar boss si aplica
    _setupBoss();
  }

  void _setupBoss() {
    bool isBossLevel = false;
    BossType bossType = BossType.none;

    if (mode == GameMode.online) {
      isBossLevel = Levels.isBossLevel(currentLevel);
      if (isBossLevel) {
        if (currentLevel == 9)  bossType = BossType.infernoGuardian;
        if (currentLevel == 19) bossType = BossType.voidColossus;
        if (currentLevel == 29) bossType = BossType.abyssLord;
      }
    } else {
      // Offline: boss cada 10 niveles
      isBossLevel = (currentLevel + 1) % 10 == 0;
      if (isBossLevel) {
        int arc = (currentLevel ~/ 10) % 3;
        bossType = BossType.values[arc + 1];
      }
    }

    if (isBossLevel) {
      double cx = currentMap.pixelWidth / 2;
      double cy = currentMap.pixelHeight / 3;
      switch (bossType) {
        case BossType.infernoGuardian:
          activeBoss = InfernoGuardian(x: cx, y: cy);
          bossIntroName = 'INFERNO GUARDIAN';
          break;
        case BossType.voidColossus:
          activeBoss = VoidColossus(x: cx, y: cy);
          bossIntroName = 'VOID COLOSSUS';
          break;
        case BossType.abyssLord:
          activeBoss = AbyssLord(x: cx, y: cy);
          bossIntroName = 'ABYSS LORD';
          break;
        default:
          break;
      }
      if (activeBoss != null) {
        currentMap.enemies.add(activeBoss!);
        bossIntroTimer = 3.0;
        state = GameState.bossIntro;
      }
    }
  }

  void startNewGame({GameMode gameMode = GameMode.online}) {
    mode = gameMode;
    currentLevel = 0;
    totalKills = 0;
    _offlineSeed = DateTime.now().millisecondsSinceEpoch;
    player.fullReset(0, 0);
    _loadLevel(0);
    state = GameState.playing;
    audio.playGameMusic();
  }

  void nextLevel() {
    bool isLastOnlineLevel = mode == GameMode.online &&
        currentLevel + 1 >= GameConstants.totalLevelsOnline;

    if (isLastOnlineLevel) {
      state = GameState.victory;
      audio.playLevelComplete();
      return;
    }

    totalKills += killCount;
    int savedScore = player.score;
    int savedHealth = player.health;

    // Guardar armas y munición entre niveles
    var savedWeapons = Map<WeaponType, bool>.from(player.weaponsOwned);
    var savedAmmo = Map<WeaponType, int>.from(player.ammo);

    _loadLevel(currentLevel + 1);

    player.score = savedScore;
    player.health = savedHealth;
    player.weaponsOwned = savedWeapons;
    player.ammo = savedAmmo;
    // Mantener la última arma equipada si la tiene
    if (player.weaponsOwned[player.currentWeapon] != true) {
      player.currentWeapon = WeaponType.pistol;
    }

    if (state != GameState.bossIntro) {
      state = GameState.playing;
    }
  }

  void update(double dt) {
    // Boss intro countdown
    if (state == GameState.bossIntro) {
      bossIntroTimer -= dt;
      if (bossIntroTimer <= 0) state = GameState.playing;
      return;
    }

    if (state != GameState.playing) return;

    player.update(dt);
    collision.resolvePlayerWallCollision(player);

    weaponManager.switchTo(player.currentWeapon);
    weaponManager.update(dt);

    if (player.isShooting && player.hasAmmo()) {
      List<Projectile> newBullets =
          weaponManager.tryFire(player.x, player.y, player.angle);
      if (newBullets.isNotEmpty) {
        projectiles.addAll(newBullets);
        player.consumeAmmo(weaponManager.current.ammoPerShot);
      }
    }

    // Actualizar enemigos
    for (var enemy in currentMap.enemies) {
      if (!enemy.isActive) continue;
      enemy.update(dt, player.x, player.y);
      collision.resolveEnemyWallCollision(enemy);

      if (enemy.shouldShoot(player.x, player.y)) {
        enemy.resetAttackTimer();
        _spawnEnemyProjectile(enemy);
      }

      // AbyssLord invoca minions
      if (enemy is AbyssLord && enemy.shouldSummon) {
        enemy.resetSummonTimer();
        _summonMinions(enemy.x, enemy.y);
      }
    }

    // Actualizar proyectiles
    for (var proj in projectiles) {
      proj.update(dt);
      if (!proj.isActive) continue;

      if (collision.projectileHitsWall(proj)) {
        proj.isActive = false;
        _spawnImpactParticles(proj.x, proj.y);
        // Rocket splash damage
        if (proj.weaponType == WeaponType.rocketLauncher) {
          _rocketSplash(proj.x, proj.y);
        }
        continue;
      }

      if (proj.isPlayerBullet) {
        Enemy? hitEnemy =
            collision.projectileHitsEnemy(proj, currentMap.enemies);
        if (hitEnemy != null) {
          // VoidBeast con escudo absorbe daño
          proj.isActive = proj.weaponType != WeaponType.rocketLauncher;
          hitEnemy.takeDamage(proj.damage);
          audio.playEnemyHit();
          _spawnImpactParticles(proj.x, proj.y);

          if (proj.weaponType == WeaponType.rocketLauncher) {
            _rocketSplash(proj.x, proj.y);
          }

          if (hitEnemy.isDying) {
            player.score += hitEnemy.scoreValue;
            killCount++;
            audio.playEnemyDeath();
            _spawnDeathParticles(hitEnemy.x, hitEnemy.y);
            // Verificar boss derrotado
            if (hitEnemy is Boss) {
              bossDefeated = true;
            }
          }
        }
      } else {
        if (collision.projectileHitsPlayer(proj, player)) {
          proj.isActive = false;
          player.takeDamage(proj.damage);
          audio.playPlayerHurt();
        }
      }
    }

    // Daño por contacto
    Enemy? touchedEnemy =
        collision.playerTouchesEnemy(player, currentMap.enemies);
    if (touchedEnemy != null && touchedEnemy.canAttack) {
      player.takeDamage(touchedEnemy.contactDamage);
      touchedEnemy.resetAttackTimer();
      audio.playPlayerHurt();
    }

    // Pickups
    Pickup? touchedPickup =
        collision.playerTouchesPickup(player, currentMap.pickups);
    if (touchedPickup != null) _handlePickup(touchedPickup);

    _checkDoors();

    // Verificar salida
    if (collision.playerOnExit(player)) {
      bool allEnemiesDead = currentMap.enemies.every((e) => e.isDead);
      if (allEnemiesDead) {
        audio.playLevelComplete();
        state = GameState.levelComplete;
      }
    }

    if (player.isDead) {
      state = GameState.gameOver;
      audio.playGameOver();
    }

    // Partículas y efectos
    for (var p in particles) p.update(dt);
    for (var s in shockwaves) s.update(dt);

    // Cleanup
    projectiles.removeWhere((p) => !p.isActive);
    currentMap.enemies.removeWhere((e) => e.isDead);
    currentMap.pickups.removeWhere((p) => !p.isActive);
    particles.removeWhere((p) => !p.isActive);
    shockwaves.removeWhere((s) => !s.isActive);
  }

  void _spawnEnemyProjectile(Enemy enemy) {
    int damage = enemy.projectileDamage;
    // Boss dispara en abanico en fase 2+
    if (enemy is Boss && enemy.phase >= 2) {
      for (double offset in [-0.3, 0.0, 0.3]) {
        double angle = atan2(player.y - enemy.y, player.x - enemy.x) + offset;
        projectiles.add(Projectile(
          x: enemy.x, y: enemy.y,
          dx: cos(angle), dy: sin(angle),
          speed: GameConstants.bulletSpeed * 0.65,
          damage: damage,
          isPlayerBullet: false,
          radius: 6.0,
        ));
      }
    } else {
      projectiles
          .add(Projectile.enemyBullet(enemy.x, enemy.y, player.x, player.y));
    }
  }

  void _summonMinions(double x, double y) {
    final rng = Random();
    for (int i = 0; i < 2; i++) {
      double angle = rng.nextDouble() * 2 * pi;
      double dist = 80 + rng.nextDouble() * 60;
      currentMap.enemies.add(Imp(
        x: x + cos(angle) * dist,
        y: y + sin(angle) * dist,
        tier: 2,
      ));
    }
  }

  void _rocketSplash(double x, double y) {
    double splashRadius = 80.0;
    for (var enemy in currentMap.enemies) {
      if (!enemy.isActive) continue;
      double dx = enemy.x - x, dy = enemy.y - y;
      if (sqrt(dx * dx + dy * dy) < splashRadius) {
        enemy.takeDamage(50);
        if (enemy.isDying) {
          player.score += enemy.scoreValue;
          killCount++;
          _spawnDeathParticles(enemy.x, enemy.y);
        }
      }
    }
    // Daño al jugador también si está cerca
    double px = player.x - x, py = player.y - y;
    if (sqrt(px * px + py * py) < splashRadius) {
      player.takeDamage(20);
    }
    // Gran onda expansiva
    shockwaves.add(ShockwaveEffect(
      x: x, y: y, maxRadius: 90.0, lifetime: 0.5,
      color: InfernoColors.rocketTrail,
    ));
  }

  void _handlePickup(Pickup pickup) {
    switch (pickup.type) {
      case PickupType.health:
        if (player.health < player.maxHealth) {
          player.heal(30);
          pickup.collect();
          audio.playPickup();
        }
        break;
      case PickupType.ammo:
        player.addAmmoForWeapon(player.currentWeapon, 20);
        pickup.collect();
        audio.playPickup();
        break;
      case PickupType.shotgunPickup:
        player.pickupWeapon(WeaponType.shotgun);
        pickup.collect();
        audio.playPickup();
        break;
      case PickupType.plasmaRiflePickup:
        player.pickupWeapon(WeaponType.plasmaRifle);
        pickup.collect();
        audio.playPickup();
        break;
      case PickupType.rocketPickup:
        player.pickupWeapon(WeaponType.rocketLauncher);
        pickup.collect();
        audio.playPickup();
        break;
    }
  }

  void _checkDoors() {
    double r = player.radius + 5;
    int minCol = ((player.x - r) / GameConstants.tileSize).floor() - 1;
    int maxCol = ((player.x + r) / GameConstants.tileSize).floor() + 1;
    int minRow = ((player.y - r) / GameConstants.tileSize).floor() - 1;
    int maxRow = ((player.y + r) / GameConstants.tileSize).floor() + 1;

    for (int row = minRow; row <= maxRow; row++) {
      for (int col = minCol; col <= maxCol; col++) {
        if (currentMap.isDoor(col, row)) {
          if (collision.playerNearDoor(player, col, row)) {
            TileType doorType = currentMap.getTile(col, row);
            if (doorType == TileType.door) {
              currentMap.openDoor(col, row);
              audio.playDoorOpen();
            } else if (doorType == TileType.lockedDoor && player.keys > 0) {
              player.useKey();
              currentMap.openDoor(col, row);
              audio.playDoorOpen();
            }
          }
        }
      }
    }
  }

  void _spawnImpactParticles(double x, double y) {
    final rng = Random();
    for (int i = 0; i < 5; i++) {
      particles.add(ParticleEffect(
        x: x, y: y,
        dx: (rng.nextDouble() - 0.5) * 100,
        dy: (rng.nextDouble() - 0.5) * 100,
        lifetime: 0.3 + rng.nextDouble() * 0.2,
        size: 2 + rng.nextDouble() * 3,
        type: ParticleType.impact,
      ));
    }
  }

  void _spawnDeathParticles(double x, double y) {
    final rng = Random();
    for (int i = 0; i < 14; i++) {
      particles.add(ParticleEffect(
        x: x, y: y,
        dx: (rng.nextDouble() - 0.5) * 160,
        dy: (rng.nextDouble() - 0.5) * 160,
        lifetime: 0.5 + rng.nextDouble() * 0.5,
        size: 3 + rng.nextDouble() * 5,
        type: ParticleType.death,
      ));
    }
    shockwaves.add(ShockwaveEffect(
      x: x, y: y, maxRadius: 55.0, lifetime: 0.45,
      color: InfernoColors.explosionHot,
    ));
  }

  int get enemiesRemaining =>
      currentMap.enemies.where((e) => e.isActive).length;

  // Info para el HUD de boss
  Boss? get currentBoss {
    if (activeBoss != null && activeBoss!.isActive) return activeBoss;
    // Buscar boss activo en la lista de enemigos
    for (var e in currentMap.enemies) {
      if (e is Boss && e.isActive) return e;
    }
    return null;
  }
}

enum ParticleType { impact, death, muzzle }

class ParticleEffect {
  double x, y, dx, dy;
  double lifetime, maxLifetime, size;
  bool isActive;
  ParticleType type;

  ParticleEffect({
    required this.x, required this.y,
    required this.dx, required this.dy,
    required this.lifetime,
    this.size = 3,
    this.type = ParticleType.impact,
  }) : maxLifetime = lifetime, isActive = true;

  double get progress => 1.0 - (lifetime / maxLifetime);

  void update(double dt) {
    if (!isActive) return;
    x += dx * dt; y += dy * dt;
    dx *= 0.95; dy *= 0.95;
    lifetime -= dt;
    if (lifetime <= 0) isActive = false;
  }
}
