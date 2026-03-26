import 'package:flutter/material.dart';
import '../game/enemy_types.dart';
import '../utils/constants.dart';

/// HUD de barra de salud del boss (aparece en la parte inferior de la pantalla)
class BossHudOverlay extends StatelessWidget {
  final Boss boss;

  const BossHudOverlay({super.key, required this.boss});

  @override
  Widget build(BuildContext context) {
    final percent = boss.healthPercent.clamp(0.0, 1.0);
    final Color barColor = percent > 0.5
        ? InfernoColors.bossHealthBar
        : percent > 0.25
            ? const Color(0xFFFF6D00)
            : const Color(0xFFFF1744);

    return Positioned(
      bottom: 24,
      left: 40,
      right: 40,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Nombre del boss + fase
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                boss.typeName.toUpperCase(),
                style: const TextStyle(
                  color: InfernoColors.bossHealthBar,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 3,
                ),
              ),
              if (boss.phase > 1)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFF4A0000),
                    border: Border.all(color: InfernoColors.bossHealthBar, width: 0.5),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'FASE ${boss.phase}',
                    style: const TextStyle(
                      color: InfernoColors.bossHealthBar,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          // Barra de vida
          Container(
            height: 12,
            decoration: BoxDecoration(
              color: InfernoColors.bossHealthBg,
              border: Border.all(color: const Color(0xFF6A0000), width: 0.5),
              borderRadius: BorderRadius.circular(2),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: percent,
              child: Container(
                decoration: BoxDecoration(
                  color: barColor,
                  borderRadius: BorderRadius.circular(2),
                  boxShadow: [
                    BoxShadow(
                      color: barColor.withOpacity(0.6),
                      blurRadius: 6,
                      spreadRadius: 1,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          // HP numérico
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              '${boss.health} / ${boss.maxHealth}',
              style: const TextStyle(
                color: InfernoColors.textSecondary,
                fontSize: 10,
                letterSpacing: 1,
              ),
            ),
          ),
          // Enraged indicator
          if (boss.isEnraged) ...[
            const SizedBox(height: 4),
            const Text(
              '⚡ ENRABIADO',
              style: TextStyle(
                color: Color(0xFFFF6D00),
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Pantalla de introducción al boss (aparece 3 segundos antes de la batalla)
class BossIntroOverlay extends StatelessWidget {
  final String bossName;
  final double timerProgress; // 0.0 → 1.0

  const BossIntroOverlay({
    super.key,
    required this.bossName,
    required this.timerProgress,
  });

  @override
  Widget build(BuildContext context) {
    final opacity = timerProgress < 0.3
        ? timerProgress / 0.3
        : timerProgress > 0.8
            ? 1.0 - (timerProgress - 0.8) / 0.2
            : 1.0;

    return Positioned.fill(
      child: Opacity(
        opacity: opacity.clamp(0.0, 1.0),
        child: Container(
          color: Colors.black.withOpacity(0.7),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  '— BOSS —',
                  style: TextStyle(
                    color: InfernoColors.textSecondary,
                    fontSize: 14,
                    letterSpacing: 6,
                  ),
                ),
                const SizedBox(height: 16),
                ShaderMask(
                  shaderCallback: (b) => const LinearGradient(
                    colors: [Color(0xFFFF1744), Color(0xFFFF6D00)],
                  ).createShader(b),
                  child: Text(
                    bossName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 8,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: 200,
                  child: LinearProgressIndicator(
                    value: timerProgress,
                    backgroundColor: const Color(0xFF1A0808),
                    color: InfernoColors.bossHealthBar,
                    minHeight: 3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
