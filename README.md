# Imperios y Leyendas

Juego original de construccion de un ayllu andino para Android. El nombre esta en un solo constante (`GameConfig.GAME_NAME`), en `project.godot` y en el preset de exportacion; puede cambiar mas adelante.

v0.1: aldea en una ladera, tres recursos (comida, piedra, lana) que se producen con el tiempo, cinco edificios (vivienda del ayllu, anden, qollqa, cantera, corral de llamas), mejoras de nivel 1 a 3, camara táctil, guardado automatico.

No es una copia de Kingdoms & Lords ni del Tahuantinsuyo historico.

## Como jugar

- Iconos de abajo: elegir un edificio y tocar una parcela libre.
- Tocar un edificio para seleccionarlo. El icono de flecha lo mejora si hay recursos.
- Cuando aparece una burbuja sobre un anden, cantera o corral, tocala para recoger.
- El icono de esquina (flecha circular) se toca dos veces para empezar de nuevo.

Horizontal. Iconos en vez de textos largos.

## Compilar un APK de depuracion

Hace falta Godot 4.7.2, plantillas de exportacion, JDK 17 y Android SDK (API 35, build-tools 35.0.1). Ver el entorno en `/workspace/tools/env.sh` en la maquina de compilacion.

```sh
source /workspace/tools/env.sh
export GODOT_ANDROID_KEYSTORE_DEBUG_PATH=/workspace/tools/keystores/debug.keystore
export GODOT_ANDROID_KEYSTORE_DEBUG_USER=androiddebugkey
export GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD=android
godot --headless --path /workspace/imperio-andino/game --export-debug "Android" /workspace/imperio-andino/releases/imperios-y-leyendas-v0.1.apk
```

En el celular: permitir instalacion de fuentes desconocidas, abrir el APK e instalar. Es una compilacion de depuracion, no una version de Play Store.
