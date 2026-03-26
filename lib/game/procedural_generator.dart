import 'dart:math';
import '../utils/constants.dart';
import 'game_map.dart';

/// Generador procedural de niveles para el modo Offline infinito
class ProceduralGenerator {
  final Random _rng;

  ProceduralGenerator(int seed) : _rng = Random(seed);

  /// Genera un mapa procedural basado en el número de nivel
  GameMap generate(int levelIndex) {
    // Dificultad escala con el nivel
    int difficulty = (levelIndex / 5).floor().clamp(0, 10);

    int w = 30 + (difficulty * 2).clamp(0, 20);
    int h = 20 + (difficulty * 1).clamp(0, 10);

    // Clamp to max size
    w = w.clamp(30, 50);
    h = h.clamp(20, 30);

    var tiles = List.generate(h, (_) => List.filled(w, TileType.empty));

    // Paredes exteriores
    for (int col = 0; col < w; col++) {
      tiles[0][col] = TileType.wall;
      tiles[h - 1][col] = TileType.wall;
    }
    for (int row = 0; row < h; row++) {
      tiles[row][0] = TileType.wall;
      tiles[row][w - 1] = TileType.wall;
    }

    // Generar habitaciones con BSP
    List<_Room> rooms = [];
    _bspSplit(_Rect(1, 1, w - 2, h - 2), rooms, 0, difficulty);

    // Conectar habitaciones con pasillos
    rooms.shuffle(_rng);
    for (int i = 0; i < rooms.length - 1; i++) {
      _connectRooms(tiles, rooms[i], rooms[i + 1]);
    }

    // Llenar interiores de habitaciones
    for (var room in rooms) {
      for (int r = room.y; r < room.y + room.h; r++) {
        for (int c = room.x; c < room.x + room.w; c++) {
          if (r > 0 && r < h - 1 && c > 0 && c < w - 1) {
            tiles[r][c] = TileType.empty;
          }
        }
      }
    }

    // Añadir obstáculos internos
    _addInternalWalls(tiles, w, h, difficulty);

    // Puertas
    int doorCount = 2 + difficulty;
    _placeDoors(tiles, w, h, doorCount);

    // Jugador en primera habitación
    var spawnRoom = rooms.first;
    int spawnCol = spawnRoom.x + spawnRoom.w ~/ 2;
    int spawnRow = spawnRoom.y + spawnRoom.h ~/ 2;
    tiles[spawnRow][spawnCol] = TileType.playerSpawn;

    // Salida en última habitación
    var exitRoom = rooms.last;
    int exitCol = exitRoom.x + exitRoom.w ~/ 2;
    int exitRow = exitRoom.y + exitRoom.h ~/ 2;
    tiles[exitRow][exitCol] = TileType.exitTile;

    // Enemigos escalados
    _placeEnemies(tiles, w, h, rooms, difficulty, levelIndex, spawnCol, spawnRow, exitCol, exitRow);

    // Pickups
    _placePickups(tiles, w, h, rooms, difficulty);

    // Boss cada 10 niveles en modo offline
    if (levelIndex % 10 == 9) {
      _placeBoss(tiles, exitRoom, exitCol, exitRow);
    }

    final map = GameMap(width: w, height: h, tiles: tiles);
    map.spawnEntities();
    return map;
  }

  void _bspSplit(_Rect rect, List<_Room> rooms, int depth, int difficulty) {
    int maxDepth = 3 + (difficulty / 3).floor();
    if (depth >= maxDepth || rect.w < 8 || rect.h < 6) {
      // Leaf: crear habitación dentro del rect
      int margin = 1;
      int rw = rect.w - margin * 2;
      int rh = rect.h - margin * 2;
      if (rw >= 4 && rh >= 4) {
        rooms.add(_Room(rect.x + margin, rect.y + margin, rw, rh));
      }
      return;
    }

    bool splitHorizontal = rect.w < rect.h || (rect.w == rect.h && _rng.nextBool());

    if (splitHorizontal) {
      int split = rect.h ~/ 3 + _rng.nextInt((rect.h / 3).round().clamp(1, 5));
      _bspSplit(_Rect(rect.x, rect.y, rect.w, split), rooms, depth + 1, difficulty);
      _bspSplit(_Rect(rect.x, rect.y + split, rect.w, rect.h - split), rooms, depth + 1, difficulty);
    } else {
      int split = rect.w ~/ 3 + _rng.nextInt((rect.w / 3).round().clamp(1, 5));
      _bspSplit(_Rect(rect.x, rect.y, split, rect.h), rooms, depth + 1, difficulty);
      _bspSplit(_Rect(rect.x + split, rect.y, rect.w - split, rect.h), rooms, depth + 1, difficulty);
    }
  }

  void _connectRooms(List<List<TileType>> tiles, _Room a, _Room b) {
    int ax = a.x + a.w ~/ 2;
    int ay = a.y + a.h ~/ 2;
    int bx = b.x + b.w ~/ 2;
    int by = b.y + b.h ~/ 2;

    // Pasillo horizontal
    for (int x = min(ax, bx); x <= max(ax, bx); x++) {
      if (ay > 0 && ay < tiles.length - 1) tiles[ay][x] = TileType.empty;
    }
    // Pasillo vertical
    for (int y = min(ay, by); y <= max(ay, by); y++) {
      if (bx > 0 && bx < tiles[0].length - 1) tiles[y][bx] = TileType.empty;
    }
  }

  void _addInternalWalls(List<List<TileType>> tiles, int w, int h, int difficulty) {
    int pillars = 4 + difficulty * 2;
    for (int i = 0; i < pillars; i++) {
      int col = 3 + _rng.nextInt(w - 6);
      int row = 3 + _rng.nextInt(h - 6);
      if (tiles[row][col] == TileType.empty) {
        tiles[row][col] = TileType.wall;
        // Pequeño bloque 2x2 a veces
        if (_rng.nextDouble() < 0.3 && col + 1 < w - 1 && row + 1 < h - 1) {
          tiles[row][col + 1] = TileType.wall;
          tiles[row + 1][col] = TileType.wall;
          tiles[row + 1][col + 1] = TileType.wall;
        }
      }
    }
  }

  void _placeDoors(List<List<TileType>> tiles, int w, int h, int doorCount) {
    int placed = 0;
    int attempts = 0;
    while (placed < doorCount && attempts < 200) {
      attempts++;
      int col = 2 + _rng.nextInt(w - 4);
      int row = 2 + _rng.nextInt(h - 4);
      if (tiles[row][col] == TileType.empty) {
        // Solo poner puerta si tiene paredes a los lados o arriba/abajo
        bool wallsH = tiles[row][col - 1] == TileType.wall && tiles[row][col + 1] == TileType.wall;
        bool wallsV = tiles[row - 1][col] == TileType.wall && tiles[row + 1][col] == TileType.wall;
        if (wallsH || wallsV) {
          tiles[row][col] = _rng.nextDouble() < 0.3 ? TileType.lockedDoor : TileType.door;
          placed++;
        }
      }
    }
  }

  void _placeEnemies(
    List<List<TileType>> tiles, int w, int h,
    List<_Room> rooms, int difficulty, int levelIndex,
    int spawnCol, int spawnRow, int exitCol, int exitRow,
  ) {
    int baseEnemies = 4 + difficulty * 3;
    int enemiesPlaced = 0;

    for (var room in rooms.skip(1)) {
      int enemiesInRoom = 1 + _rng.nextInt(2 + difficulty);
      for (int i = 0; i < enemiesInRoom && enemiesPlaced < baseEnemies; i++) {
        int col = room.x + 1 + _rng.nextInt((room.w - 2).clamp(1, room.w));
        int row = room.y + 1 + _rng.nextInt((room.h - 2).clamp(1, room.h));
        if (tiles[row][col] == TileType.empty &&
            !(col == spawnCol && row == spawnRow) &&
            !(col == exitCol && row == exitRow)) {
          tiles[row][col] = _pickEnemyType(difficulty, levelIndex);
          enemiesPlaced++;
        }
      }
    }
  }

  TileType _pickEnemyType(int difficulty, int levelIndex) {
    double r = _rng.nextDouble();
    if (levelIndex < 10) {
      if (r < 0.6) return TileType.enemySpawnImp;
      if (r < 0.9) return TileType.enemySpawnDemon;
      return TileType.enemySpawnCacodemon;
    } else if (levelIndex < 30) {
      if (r < 0.3) return TileType.enemySpawnImp;
      if (r < 0.55) return TileType.enemySpawnDemon;
      if (r < 0.75) return TileType.enemySpawnCacodemon;
      if (r < 0.90) return TileType.enemySpawnPhantom;
      return TileType.enemySpawnVoidBeast;
    } else {
      if (r < 0.2) return TileType.enemySpawnImp;
      if (r < 0.4) return TileType.enemySpawnDemon;
      if (r < 0.55) return TileType.enemySpawnCacodemon;
      if (r < 0.70) return TileType.enemySpawnPhantom;
      return TileType.enemySpawnVoidBeast;
    }
  }

  void _placePickups(
    List<List<TileType>> tiles, int w, int h,
    List<_Room> rooms, int difficulty,
  ) {
    // Health
    int healthCount = 2 + (difficulty / 2).round();
    _placeRandom(tiles, w, h, TileType.healthPickup, healthCount);

    // Ammo
    _placeRandom(tiles, w, h, TileType.ammoPickup, 3 + difficulty);

    // Weapons a partir de ciertos niveles
    if (difficulty >= 1) {
      _placeRandom(tiles, w, h, TileType.weaponPickup, 1);
    }
    if (difficulty >= 3) {
      _placeRandom(tiles, w, h, TileType.rocketPickup, 1);
    }
  }

  void _placeRandom(List<List<TileType>> tiles, int w, int h, TileType type, int count) {
    int placed = 0;
    int attempts = 0;
    while (placed < count && attempts < 300) {
      attempts++;
      int col = 1 + _rng.nextInt(w - 2);
      int row = 1 + _rng.nextInt(h - 2);
      if (tiles[row][col] == TileType.empty) {
        tiles[row][col] = type;
        placed++;
      }
    }
  }

  void _placeBoss(_Room room, int exitCol, int exitRow) {
    // Boss se coloca cerca de la salida — ya que spawnEntities lo manejará
    // Solo marcar una celda cerca de la salida
  }
}

class _Rect {
  final int x, y, w, h;
  _Rect(this.x, this.y, this.w, this.h);
}

class _Room {
  final int x, y, w, h;
  _Room(this.x, this.y, this.w, this.h);
}
