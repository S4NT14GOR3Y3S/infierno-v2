import 'dart:math';
import 'package:flutter/material.dart';
import '../utils/constants.dart';

class ModeSelectScreen extends StatefulWidget {
  final void Function(GameMode) onModeSelected;
  const ModeSelectScreen({super.key, required this.onModeSelected});

  @override
  State<ModeSelectScreen> createState() => _ModeSelectScreenState();
}

class _ModeSelectScreenState extends State<ModeSelectScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseCtrl;
  late AnimationController _entryCtrl;
  late Animation<double> _pulse;
  late Animation<double> _entry;
  int _hoveredCard = -1;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
        duration: const Duration(milliseconds: 2000), vsync: this)
      ..repeat(reverse: true);
    _entryCtrl = AnimationController(
        duration: const Duration(milliseconds: 800), vsync: this)
      ..forward();
    _pulse = Tween<double>(begin: 0.0, end: 1.0)
        .animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));
    _entry = Tween<double>(begin: 0.0, end: 1.0)
        .animate(CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOutCubic));
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _entryCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_pulseCtrl, _entryCtrl]),
      builder: (context, _) {
        return Container(
          decoration: const BoxDecoration(color: InfernoColors.void_),
          child: Stack(
            children: [
              // Fondo con partículas
              Positioned.fill(child: CustomPaint(painter: _BgPainter(_pulse.value))),
              // Contenido
              Center(
                child: Transform.translate(
                  offset: Offset(0, 30 * (1 - _entry.value)),
                  child: Opacity(
                    opacity: _entry.value,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Título
                        ShaderMask(
                          shaderCallback: (b) => const LinearGradient(
                            colors: [Color(0xFFFF1744), Color(0xFFFF6D00)],
                          ).createShader(b),
                          child: const Text(
                            'SELECCIONA MODO',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 6,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'ELIGE TU DESTINO',
                          style: TextStyle(
                            color: InfernoColors.textSecondary,
                            fontSize: 13,
                            letterSpacing: 3,
                          ),
                        ),
                        const SizedBox(height: 50),
                        // Cards de modos
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _buildModeCard(
                              index: 0,
                              icon: '🔥',
                              title: 'MODO ONLINE',
                              subtitle: '30 NIVELES',
                              description: 'Campaña completa con\n3 bosses épicos y\nniveles curados a mano.',
                              color: InfernoColors.modeOnline,
                              accentColor: const Color(0xFF003544),
                              onTap: () => widget.onModeSelected(GameMode.online),
                            ),
                            const SizedBox(width: 24),
                            _buildModeCard(
                              index: 1,
                              icon: '♾️',
                              title: 'MODO OFFLINE',
                              subtitle: 'INFINITO',
                              description: 'Niveles procedurales\nsin fin. Cada run es\ndiferente. ¿Cuánto aguantas?',
                              color: InfernoColors.modeOffline,
                              accentColor: const Color(0xFF3A1800),
                              onTap: () => widget.onModeSelected(GameMode.offline),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildModeCard({
    required int index,
    required String icon,
    required String title,
    required String subtitle,
    required String description,
    required Color color,
    required Color accentColor,
    required VoidCallback onTap,
  }) {
    bool isHovered = _hoveredCard == index;
    return MouseRegion(
      onEnter: (_) => setState(() => _hoveredCard = index),
      onExit: (_) => setState(() => _hoveredCard = -1),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 200,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: isHovered ? accentColor.withOpacity(0.9) : const Color(0xFF0A0D1A),
            border: Border.all(
              color: isHovered ? color : color.withOpacity(0.3),
              width: isHovered ? 2 : 1,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(icon, style: const TextStyle(fontSize: 40)),
              const SizedBox(height: 14),
              Text(
                title,
                style: TextStyle(
                  color: color,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: color.withOpacity(0.4)),
                ),
                child: Text(
                  subtitle,
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                description,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: InfernoColors.textSecondary,
                  fontSize: 12,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 20),
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: isHovered ? color : Colors.transparent,
                  border: Border.all(color: color),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'JUGAR',
                  style: TextStyle(
                    color: isHovered ? Colors.black : color,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 3,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BgPainter extends CustomPainter {
  final double t;
  _BgPainter(this.t);

  static final List<Offset> _dots = List.generate(
    60,
    (i) => Offset(Random(i * 7).nextDouble(), Random(i * 13).nextDouble()),
  );

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFF1A0A12).withOpacity(0.3);
    for (var dot in _dots) {
      canvas.drawCircle(
        Offset(dot.dx * size.width, dot.dy * size.height),
        1.5 + sin(t * 3.14 + dot.dx * 10) * 0.8,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_BgPainter old) => true;
}
