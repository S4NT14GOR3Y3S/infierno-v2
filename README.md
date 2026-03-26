# 🔥 INFERNO 2D — v2.0

Top-down shooter estilo DOOM construido en Flutter/Dart puro.

---

## 🎮 Modos de Juego

### Modo Online — 30 Niveles
- **3 arcos** de 10 niveles cada uno
- **3 bosses épicos**: InfernoGuardian (lvl 10), VoidColossus (lvl 20), AbyssLord (lvl 30)
- Niveles diseñados a mano con dificultad progresiva
- Los bosses tienen múltiples fases, se enrabían y el AbyssLord invoca minions

### Modo Offline — Infinito
- **Generación procedural** con BSP (Binary Space Partitioning)
- Cada run tiene una seed diferente
- Dificultad escala automáticamente cada 5 niveles
- Boss procedural cada 10 niveles

---

## 👾 Enemigos

| Enemigo | Descripción |
|---------|-------------|
| Imp | Rápido, dispara a distancia |
| Demon | Tanque melee, lento pero duro |
| Cacodemon | Flotante, disparo lento poderoso |
| **Phantom** *(nuevo)* | Casi invisible, aparece solo para atacar |
| **VoidBeast** *(nuevo)* | Escudo de energía que absorbe 70% del daño |
| **InfernoGuardian** *(boss)* | 2 fases, disparo en abanico |
| **VoidColossus** *(boss)* | 3 fases, invulnerable por momentos |
| **AbyssLord** *(boss final)* | 3 fases, invoca Imps, dispara abanico |

---

## 🔫 Armas

| Arma | Cadencia | Daño | Munición |
|------|----------|------|----------|
| Pistol | 4/s | 20 | Infinita |
| Shotgun | 1.2/s | 12×5 | Finita |
| Plasma Rifle | 8/s | 15 | Finita |
| **Rocket Launcher** *(nuevo)* | 0.8/s | 80 + splash 50 | Finita |

---

## 🚀 Build para Android (APK)

### Prerrequisitos
```bash
# Flutter SDK 3.x instalado
flutter --version

# Android SDK con NDK
# Android Studio → SDK Manager → NDK (Side by side)
```

### Build debug APK
```bash
flutter pub get
flutter build apk --debug
# Salida: build/app/outputs/flutter-apk/app-debug.apk
```

### Build release APK
```bash
# 1. Crear keystore (solo primera vez)
keytool -genkey -v -keystore inferno_keystore.jks \
  -alias inferno -keyalg RSA -keysize 2048 -validity 10000

# 2. Crear android/key.properties
echo "storePassword=TU_PASSWORD
keyPassword=TU_PASSWORD
keyAlias=inferno
storeFile=../../inferno_keystore.jks" > android/key.properties

# 3. Editar android/app/build.gradle.kts para usar el keystore

# 4. Build
flutter build apk --release
# Salida: build/app/outputs/flutter-apk/app-release.apk
```

### Build App Bundle (Google Play)
```bash
flutter build appbundle --release
```

---

## 🌐 Build para Web

```bash
flutter build web --release
# Salida: build/web/
# Subir la carpeta a GitHub Pages, Netlify, Vercel, etc.
```

### GitHub Pages rápido
```bash
# En tu repo, activar GitHub Pages desde rama gh-pages
git subtree push --prefix build/web origin gh-pages
```

---

## 📁 Estructura del Proyecto

```
lib/
├── main.dart                    # Entry point + GameScreen
├── game/
│   ├── game_engine.dart         # Motor principal del juego
│   ├── player.dart              # Jugador
│   ├── enemy.dart               # Base de enemigos
│   ├── enemy_types.dart         # Imp, Demon, Cacodemon, Phantom, VoidBeast, Bosses
│   ├── levels.dart              # 30 niveles curados
│   ├── procedural_generator.dart # Generador BSP para modo Offline
│   ├── game_map.dart            # Mapa de tiles
│   ├── projectile.dart          # Proyectiles
│   ├── weapon.dart              # Sistema de armas
│   ├── pickup.dart              # Items recogibles
│   └── collision.dart           # Sistema de colisiones
├── rendering/
│   ├── game_renderer.dart       # Renderizado principal
│   ├── sprite_painter.dart      # Sprites procedurales
│   └── effects.dart             # Partículas y efectos
├── ui/
│   ├── main_menu.dart           # Menú principal
│   ├── mode_select_screen.dart  # ★ Selección Online/Offline
│   ├── hud.dart                 # HUD del juego
│   ├── boss_hud.dart            # ★ HUD de boss + intro cinemática
│   ├── touch_controls.dart      # Controles táctiles
│   └── game_over_screen.dart    # Pantalla de fin
└── utils/
    ├── constants.dart           # Constantes + colores + enums
    ├── assets.dart              # Rutas de assets
    ├── audio_manager.dart       # Audio
    └── image_cache_manager.dart # Cache de imágenes
```

---

## ⚙️ GitHub Actions (CI/CD)

El repo incluye `.github/workflows/build_apk.yml` para compilar el APK automáticamente en cada push a `main`.

---

## 🎯 Controles

**Android (táctil):**
- Joystick izquierdo → Mover
- Botón disparo (derecha) → Disparar
- Botón arma → Cambiar arma

**Web (teclado — para debug):**
- WASD → Mover
- Click → Apuntar y disparar

---

## 📝 Créditos

Desarrollado con Flutter/Dart puro — sin game engine externo.
Sprites generados proceduralmente con Canvas API.
"# infierno-v2" 
