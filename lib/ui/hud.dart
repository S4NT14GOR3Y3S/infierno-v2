import 'package:flutter/material.dart';
import '../game/game_engine.dart';
import '../utils/constants.dart';

class HudOverlay extends StatelessWidget {
  final GameEngine engine;
  const HudOverlay({super.key, required this.engine});

  @override
  Widget build(BuildContext context) {
    final player = engine.player;
    final healthPercent = (player.health / player.maxHealth).clamp(0.0, 1.0);
    final Color healthColor = healthPercent > 0.5
        ? InfernoColors.healthFull
        : healthPercent > 0.25
            ? InfernoColors.healthMid
            : InfernoColors.healthLow;

    bool infiniteAmmo = player.currentWeapon == WeaponType.pistol;
    int currentAmmo = player.ammo[player.currentWeapon] ?? 0;
    String ammoText = infiniteAmmo ? '∞' : '$currentAmmo';

    String weaponName = player.currentWeapon.name.toUpperCase();

    String levelText = engine.mode == GameMode.offline
        ? 'RUN ${engine.currentLevel + 1}'
        : 'NVL ${engine.currentLevel + 1}/30';

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              InfernoColors.hudBg,
              InfernoColors.hudBg.withOpacity(0),
            ],
          ),
        ),
        child: Row(
          children: [
            // Salud
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('HP', style: TextStyle(color: InfernoColors.textSecondary, fontSize: 9, letterSpacing: 2)),
                const SizedBox(height: 3),
                Row(
                  children: [
                    SizedBox(
                      width: 90,
                      height: 8,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: LinearProgressIndicator(
                          value: healthPercent,
                          backgroundColor: const Color(0xFF1A0808),
                          color: healthColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${player.health}',
                      style: TextStyle(color: healthColor, fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(width: 24),
            // Arma + Munición
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(weaponName, style: const TextStyle(color: InfernoColors.hudAccent, fontSize: 9, letterSpacing: 2)),
                const SizedBox(height: 3),
                Text(
                  ammoText,
                  style: const TextStyle(color: InfernoColors.ammoColor, fontSize: 13, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const Spacer(),
            // Score + Level
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  levelText,
                  style: const TextStyle(color: InfernoColors.textSecondary, fontSize: 10, letterSpacing: 2),
                ),
                Text(
                  '${player.score}',
                  style: const TextStyle(color: InfernoColors.scoreColor, fontSize: 14, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(width: 12),
            // Enemigos restantes
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('ENEMIGOS', style: TextStyle(color: InfernoColors.textSecondary, fontSize: 9, letterSpacing: 2)),
                Text(
                  '${engine.enemiesRemaining}',
                  style: const TextStyle(color: InfernoColors.hudDanger, fontSize: 13, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class LevelCompleteScreen extends StatelessWidget {
  final int level;
  final int kills;
  final int score;
  final VoidCallback onNextLevel;
  final GameMode mode;

  const LevelCompleteScreen({
    super.key,
    required this.level,
    required this.kills,
    required this.score,
    required this.onNextLevel,
    required this.mode,
  });

  @override
  Widget build(BuildContext context) {
    String nextLabel = mode == GameMode.offline
        ? 'SIGUIENTE NIVEL'
        : level + 1 >= 30
            ? 'NIVEL FINAL'
            : 'NIVEL ${level + 2}';

    return Container(
      color: Colors.black.withOpacity(0.85),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'NIVEL COMPLETADO',
              style: TextStyle(
                color: InfernoColors.exitBeacon,
                fontSize: 24,
                fontWeight: FontWeight.bold,
                letterSpacing: 5,
              ),
            ),
            const SizedBox(height: 24),
            _statRow('BAJAS', '$kills'),
            _statRow('PUNTUACIÓN', '$score'),
            if (mode == GameMode.online)
              _statRow('NIVEL', '${level + 1} / 30'),
            const SizedBox(height: 32),
            _btn(nextLabel, onNextLevel, InfernoColors.hudAccent),
          ],
        ),
      ),
    );
  }

  Widget _statRow(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 130,
              child: Text(label,
                  style: const TextStyle(color: InfernoColors.textSecondary, letterSpacing: 2, fontSize: 12)),
            ),
            Text(value,
                style: const TextStyle(color: InfernoColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 14)),
          ],
        ),
      );

  Widget _btn(String label, VoidCallback onTap, Color color) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
          decoration: BoxDecoration(
            border: Border.all(color: color),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            label,
            style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 3),
          ),
        ),
      );
}
