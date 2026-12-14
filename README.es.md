<p align="center">
  <img src="docs/logo.svg" width="112" alt="Logo de Shelly">
</p>

<h1 align="center">Shelly</h1>

<p align="center"><a href="README.md">English</a> · <b>Español</b></p>

<p align="center">
  Cliente SSH open source para Android, con sincronización gratuita de hosts y claves en tu propio almacenamiento.<br>
  Sin cuentas ni servidor propio.
</p>

<p align="center">
  <a href="https://github.com/JuanJRP/shelly/releases/latest"><img src="https://img.shields.io/github/v/release/JuanJRP/shelly?label=release&color=F0A43A" alt="Último release"></a>
  <a href="https://github.com/JuanJRP/shelly/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/JuanJRP/shelly/ci.yml?branch=develop&label=CI" alt="CI"></a>
  <img src="https://img.shields.io/badge/Android-7.0%2B-3DDC84?logo=android&logoColor=white" alt="Android 7.0+">
  <img src="https://img.shields.io/badge/Flutter-3.44-02569B?logo=flutter&logoColor=white" alt="Flutter 3.44">
</p>

<p align="center">
  <a href="https://github.com/JuanJRP/shelly/releases/latest"><b>Descargar APK</b></a>
  ·
  <a href="#funcionalidades">Funcionalidades</a>
  ·
  <a href="#instalación">Instalación</a>
  ·
  <a href="#privacidad-y-seguridad">Privacidad</a>
  ·
  <a href="#desarrollo">Desarrollo</a>
</p>

<p align="center">
  <img src="docs/screenshots/hosts.png" width="240" alt="Lista de hosts">
  <img src="docs/screenshots/terminal.png" width="240" alt="Terminal">
  <img src="docs/screenshots/panel.png" width="240" alt="Panel de la terminal">
</p>

## Por qué
Sincronizar hosts y claves entre dispositivos no debería costar. En Shelly es gratis: tus hosts, claves y snippets viajan cifrados por una carpeta local (Syncthing u otra app) o un repositorio Git privado que ya controlas.

## Funcionalidades

**Conexiones**
- SSH con contraseña, clave o certificado OpenSSH; verificación de huellas (known hosts)
- Mosh, Telnet, consola serial por USB y shell del propio dispositivo
- Jump hosts encadenados y proxy SOCKS5/HTTP por host
- Port forwarding local, remoto y dinámico con reglas guardadas
- Agente SSH y agent forwarding

**Terminal**
- xterm-256color y truecolor, varias sesiones en segundo plano con reconexión automática
- Pestaña Sesiones con conexión rápida (`usuario@host -p puerto`) que sugiere hosts guardados mientras escribes, destinos recientes y vista previa de cada sesión abierta; reconectar, duplicar o guardar como host desde su tarjeta
- Barra de sesión para cambiar de sesión, abrir otra (mismo host, otro host, shell local o serial) y abrir sus archivos
- Latencia SSH en la línea de estado
- Panel en lugar del teclado con teclas, snippets, historial y apariencia (por sesión o guardada en el host)
- Barra de teclas configurable (esc, tab, ctrl, alt, F1-F12, flechas), gestos y teclado físico
- Búsqueda en la salida; seis temas (entre ellos Solarizado y Ámbar), fuentes y tamaño
- Snippets con variables, al conectar o en varios hosts a la vez; cualquier comando del historial se guarda como uno
- Sugerencias de comandos del historial del host, registro cifrado de sesiones y avisos de campana
- Dos sesiones lado a lado en tablet

**Hosts y claves**
- Grupos con valores heredados, etiquetas y búsqueda
- El sistema del servidor se detecta al conectar y se muestra con su logo
- Generar claves Ed25519, ECDSA y RSA; importar con passphrase; identidades reutilizables
- Instalar una clave pública en el servidor (`ssh-copy-id`)
- Importar desde `~/.ssh/config`, CSV, PuTTY, SecureCRT, MobaXterm, AWS EC2, DigitalOcean y Azure
- Buscar servidores SSH en la red local

**Archivos**
- Navegador SFTP de dos paneles (servidor y móvil): subir, bajar, renombrar, borrar y permisos
- Subir archivos de cualquier sitio del móvil o carpetas enteras con sus subcarpetas
- Migas de la ruta, ordenar por nombre, fecha, tamaño o tipo, archivos ocultos, buscar en la carpeta e ir a una ruta
- Abrir una terminal en la carpeta mostrada, y desde la terminal abrir Archivos en la carpeta del shell (OSC 7)
- Editor de archivos de texto remotos

**Sincronización**
- Cifrada de extremo a extremo con una contraseña maestra
- Carpeta local (para Syncthing) o repositorio Git por SSH, con historial y restauración
- Mezcla por registro entre dispositivos, con los borrados marcados para no revivir lo eliminado

**Idioma**
- Español e inglés; sigue el idioma del dispositivo y se puede cambiar en Ajustes

## Instalación
Shelly no está en Google Play. Se instala desde GitHub:

1. Descarga `shelly-vX.Y.Z-arm64-v8a.apk` del [último release](https://github.com/JuanJRP/shelly/releases/latest). Es el de casi todos los móviles; `armeabi-v7a` es para móviles de 32 bits antiguos y `x86_64` para emuladores.
2. Ábrelo y permite instalar apps de esa fuente cuando Android lo pida.

La app busca versiones nuevas en los releases una vez al día; al aceptar, descarga el APK de su procesador y abre el instalador. También se puede seguir con [Obtainium](https://github.com/ImranR98/Obtainium) usando la URL del repo.

Cada release trae además un `.tar.gz` con el build de Linux.

### Verificar el APK
Todos los releases se firman con la misma clave. Un APK firmado con otra no se instala encima del tuyo.

| | |
|---|---|
| Paquete | `io.github.juanjrp.shelly` |
| Certificado (SHA-256) | `CC:67:34:06:A4:43:A0:42:41:ED:93:C7:49:96:B9:4C:BD:71:67:2C:ED:9E:D2:9E:CA:DA:E8:C6:3B:30:C3:3D` |

```sh
apksigner verify --print-certs shelly-vX.Y.Z-arm64-v8a.apk
```

## Privacidad y seguridad
- Todo lo que guarda la app va en un único archivo cifrado (`vault.bin`, AES-256-GCM). La clave es aleatoria y vive en el Keystore de Android; abrir la app pide PIN o huella.
- Al activar la sincronización se crea una contraseña maestra que envuelve esa clave. El almacenamiento remoto solo ve un archivo ilegible.
- Las claves privadas y contraseñas nunca salen del dispositivo sin cifrar. No hay analítica ni servidor de Shelly.
- La única conexión que hace la app por su cuenta es la consulta diaria a la API de releases de GitHub, que se puede apagar en Ajustes.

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

### Stack
- Flutter y Dart 3; SSH con `dartssh2`, terminal con `xterm.dart`
- Riverpod para estado e inyección de dependencias, go_router para navegación, freezed para modelos
- `cryptography` (AES-256-GCM); clave en el Keystore con `flutter_secure_storage`

### Arquitectura
MVVM + DDD + Clean Architecture, organizado por feature:

```
lib/
  app/                  router, tema, navegación, enlace de dependencias
  core/                 Result, Failure, ids
  shared/presentation/  tema y componentes del sistema de diseño
  features/<feature>/
    domain/             entidades, value objects, interfaces de repositorio
    application/        casos de uso, providers
    infrastructure/     implementaciones, disco y red
    presentation/       vistas, view models, widgets
```

- `domain` es Dart puro: sin Flutter ni E/S.
- Entre features solo se importa `domain` o `application`.
- `test/architecture_test.dart` falla si se rompe alguna de estas reglas.
- Los errores cruzan capas como `Result<T>` con un `Failure`, no como excepciones.

### Ramas
- `main`: lo publicado. Cada release es un tag `vX.Y.Z`.
- `develop`: integración.
- `feature/<nombre>` y `fix/<nombre>`: salen de `develop` y vuelven a `develop`.
- `hotfix/<nombre>`: sale de `main` y vuelve a `main` y a `develop`.

## Créditos
Creado por [JuanJRP](https://github.com/JuanJRP). Fuentes Inter y JetBrains Mono, bajo SIL Open Font License 1.1 (`assets/fonts/`). Logos de sistemas de [Simple Icons](https://simpleicons.org), CC0 1.0 salvo los indicados en `assets/os/LICENSES.txt`; las marcas son de sus dueños.

## Licencia
[GPL-3.0](LICENSE). Las fuentes de `assets/fonts/` y los logos de `assets/os/` tienen su propia licencia.
