import '../utils/constants.dart';

class Pickup {
  double x;
  double y;
  PickupType type;
  bool isActive;
  double bobTimer;
  double bobOffset;

  Pickup({
    required this.x,
    required this.y,
    required this.type,
    this.isActive = true,
    this.bobTimer = 0,
    this.bobOffset = 0,
  });

  void collect() => isActive = false;

  void update(double dt) {
    if (!isActive) return;
    bobTimer += dt * 2.5;
    bobOffset = 3.0 * (bobTimer % (3.14159 * 2) < 3.14159 ? 1 : -1) *
        (0.5 - (0.5 * (bobTimer % (3.14159 * 2) - 3.14159).abs() / 3.14159));
  }
}
