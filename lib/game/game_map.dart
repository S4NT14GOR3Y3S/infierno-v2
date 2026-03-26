import '../utils/constants.dart';
import 'enemy.dart';
import 'enemy_types.dart';
import 'pickup.dart';

class GameMap {
  final int width;
  final int height;
  final List<List<TileType>> tiles;
  double playerSpawnX = 0;
  double playerSpawnY = 0;
  List<Enemy> enemies = [];
  List<Pickup> pickups = [];
  double exitX = 0;
  double exitY = 0;
  // Boss si existe
  Boss? boss;

  GameMap({required this.width, required this.height, required this.tiles});

  TileType getTile(int col, int row) {
    if (col < 0 || col >= width || row < 0 || row >= height) return TileType.wall;
    return tiles[row][col];
  }

  bool isWall(int col, int row) => getTile(col, row) == TileType.wall;
  bool isSolid(int col, int row) {
    TileType t = getTile(col, row);
    return t == TileType.wall || t == TileType.lockedDoor;
  }
  bool isDoor(int col, int row) {
    TileType t = getTile(col, row);
    return t == TileType.door || t == TileType.lockedDoor;
  }
  void openDoor(int col, int row) {
    if (col >= 0 && col < width && row >= 0 && row < height) {
      tiles[row][col] = TileType.empty;
    }
  }

  void spawnEntities() {
    enemies.clear();
    pickups.clear();
    boss = null;

    for (int row = 0; row < height; row++) {
      for (int col = 0; col < width; col++) {
        double cx = col * GameConstants.tileSize + GameConstants.tileSize / 2;
        double cy = row * GameConstants.tileSize + GameConstants.tileSize / 2;
        switch (tiles[row][col]) {
          case TileType.playerSpawn:
            playerSpawnX = cx; playerSpawnY = cy;
            tiles[row][col] = TileType.empty;
            break;
          case TileType.enemySpawnImp:
            enemies.add(Imp(x: cx, y: cy));
            tiles[row][col] = TileType.empty;
            break;
          case TileType.enemySpawnDemon:
            enemies.add(Demon(x: cx, y: cy));
            tiles[row][col] = TileType.empty;
            break;
          case TileType.enemySpawnCacodemon:
            enemies.add(Cacodemon(x: cx, y: cy));
            tiles[row][col] = TileType.empty;
            break;
          case TileType.enemySpawnPhantom:
            enemies.add(Phantom(x: cx, y: cy));
            tiles[row][col] = TileType.empty;
            break;
          case TileType.enemySpawnVoidBeast:
            enemies.add(VoidBeast(x: cx, y: cy));
            tiles[row][col] = TileType.empty;
            break;
          case TileType.enemySpawnBoss:
            // Boss se crea según el nivel en GameEngine
            tiles[row][col] = TileType.empty;
            break;
          case TileType.healthPickup:
            pickups.add(Pickup(x: cx, y: cy, type: PickupType.health));
            tiles[row][col] = TileType.empty;
            break;
          case TileType.ammoPickup:
            pickups.add(Pickup(x: cx, y: cy, type: PickupType.ammo));
            tiles[row][col] = TileType.empty;
            break;
          case TileType.weaponPickup:
            pickups.add(Pickup(x: cx, y: cy, type: PickupType.shotgunPickup));
            tiles[row][col] = TileType.empty;
            break;
          case TileType.rocketPickup:
            pickups.add(Pickup(x: cx, y: cy, type: PickupType.rocketPickup));
            tiles[row][col] = TileType.empty;
            break;
          case TileType.keyPickup:
            pickups.add(Pickup(x: cx, y: cy, type: PickupType.ammo)); // placeholder
            tiles[row][col] = TileType.empty;
            break;
          case TileType.exitTile:
            exitX = cx; exitY = cy;
            break;
          default:
            break;
        }
      }
    }
  }

  double get pixelWidth => width * GameConstants.tileSize;
  double get pixelHeight => height * GameConstants.tileSize;
}
