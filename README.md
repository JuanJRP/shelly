<p align="center">
  <img src="docs/logo.svg" width="112" alt="Logo de Shelly">
</p>

<h1 align="center">Shelly</h1>

<p align="center">
  Cliente SSH open source para móvil, con sincronización gratuita de hosts y claves en el almacenamiento del propio usuario (Google Drive, carpeta local para Syncthing, Git). Sin cuentas ni servidor propio.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.44-02569B?logo=flutter&logoColor=white" alt="Flutter 3.44">
  <img src="https://img.shields.io/badge/Dart-3.12-0175C2?logo=dart&logoColor=white" alt="Dart 3.12">
  <img src="https://img.shields.io/badge/Android-7.0%2B-3DDC84?logo=android&logoColor=white" alt="Android 7.0+">
</p>

## Estado
En desarrollo. Android primero; iOS y escritorio más adelante.

Hecho:
- Proyecto Flutter y CI
- Modelo de datos: hosts, grupos, claves, identidades, snippets, reglas de port forwarding
- Vault local cifrado
- Tema y navegación principal

- Lista de hosts con grupos; crear, editar y eliminar
- Conexión SSH con contraseña o clave y terminal xterm-256color
- Verificación de huellas de servidor (known hosts)
- Generar claves Ed25519, ECDSA y RSA; importar claves con passphrase; identidades

- Bloqueo con PIN o huella, bloqueo automático y ocultar en apps recientes
- Barra de teclas (esc, tab, ctrl, alt, F1-F12, flechas), copiar y pegar, teclado físico
- Varias sesiones a la vez, en segundo plano, con reconexión automática
- Snippets con variables, al conectar y en varios hosts a la vez
- Búsqueda, etiquetas, grupos con valores heredados e importación de `~/.ssh/config`
- Instalar una clave en un servidor, búsqueda en la salida, temas, barra de teclas configurable y gestos
- Sincronización cifrada con contraseña maestra a través de una carpeta local (Syncthing) o un repositorio Git por SSH, con historial y restauración

## Instalación
Descargar el APK desde los releases de GitHub. No se publica en Google Play.

## Stack
- Flutter, Dart 3
- SSH: `dartssh2`; terminal: `xterm.dart`
- Estado e inyección de dependencias: Riverpod; navegación: go_router
- Modelos inmutables: freezed
- Cifrado: `cryptography` (AES-256-GCM); clave en el Keystore de Android con `flutter_secure_storage`

## Arquitectura
MVVM + DDD + Clean Architecture, organizado por feature. Cada feature es un bounded context con cuatro capas:

```
lib/
  main.dart             arranque
  app/                  router, tema, navegación, enlace de dependencias
  core/                 Result, Failure, ids
  shared/presentation/  tema y componentes del sistema de diseño
  features/
    vault/  hosts/  keys/  connection/  terminal/  snippets/
    files/  sync/  security/  settings/  updates/
      domain/           entities, value objects, interfaces de repositorio
      application/      use cases, providers
      infrastructure/   implementaciones, mapeo, acceso a disco y red
      presentation/     views, view models, widgets
```

Reglas:
- `domain` es Dart puro: sin Flutter ni E/S.
- `presentation` usa `application`, `application` usa `domain`, `infrastructure` implementa `domain`.
- Entre features solo se importa `domain` o `application`.
- `test/architecture_test.dart` falla si se rompe alguna de estas reglas.
- Los errores cruzan capas como `Result<T>` con un `Failure`, no como excepciones.

## Almacenamiento
Todo lo que la app guarda va en un único archivo cifrado (`vault.bin`, AES-256-GCM). La clave es aleatoria y vive en el Keystore; abrir la app pide PIN o biometría, no una contraseña. Al activar la sincronización se crea una contraseña maestra que envuelve esa clave, para que otro dispositivo pueda abrir el archivo sincronizado. Los borrados se guardan como marcas para poder mezclar copias de distintos dispositivos.

## Desarrollo
Requisitos: Flutter 3.44.8 (stable), Java 17, Android SDK.

```sh
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # tras cambiar clases freezed
flutter analyze
flutter test
flutter run
```

Los archivos generados (`*.freezed.dart`) se suben al repo; el CI falla si no están al día.

## Ramas
- `main`: lo publicado. Cada release es un tag `vX.Y.Z`.
- `develop`: integración.
- `feature/<nombre>` y `fix/<nombre>`: salen de `develop` y vuelven a `develop`.
- `hotfix/<nombre>`: sale de `main` y vuelve a `main` y a `develop`.

## Fuentes
Inter y JetBrains Mono, bajo SIL Open Font License 1.1 (`assets/fonts/`).
