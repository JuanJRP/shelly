<p align="center">
  <img src="docs/logo.svg" width="112" alt="Shelly logo">
</p>

<h1 align="center">Shelly</h1>

<p align="center"><b>English</b> · <a href="README.es.md">Español</a></p>

<p align="center">
  Open source SSH client for Android, with free sync of hosts and keys through your own storage.<br>
  No accounts, no Shelly server.
</p>

<p align="center">
  <a href="https://github.com/JuanJRP/shelly/releases/latest"><img src="https://img.shields.io/github/v/release/JuanJRP/shelly?label=release&color=F0A43A" alt="Latest release"></a>
  <a href="https://github.com/JuanJRP/shelly/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/JuanJRP/shelly/ci.yml?branch=develop&label=CI" alt="CI"></a>
  <img src="https://img.shields.io/badge/Android-7.0%2B-3DDC84?logo=android&logoColor=white" alt="Android 7.0+">
  <img src="https://img.shields.io/badge/Flutter-3.44-02569B?logo=flutter&logoColor=white" alt="Flutter 3.44">
</p>

<p align="center">
  <a href="https://github.com/JuanJRP/shelly/releases/latest"><b>Download APK</b></a>
  ·
  <a href="#features">Features</a>
  ·
  <a href="#install">Install</a>
  ·
  <a href="#privacy-and-security">Privacy</a>
  ·
  <a href="#development">Development</a>
</p>

<p align="center">
  <img src="docs/screenshots/hosts.png" width="240" alt="Host list">
  <img src="docs/screenshots/terminal.png" width="240" alt="Terminal">
  <img src="docs/screenshots/panel.png" width="240" alt="Terminal panel">
</p>

The app is in Spanish for now.

## Why
Syncing hosts and keys between devices shouldn't cost money. In Shelly it's free: your hosts, keys and snippets travel encrypted through a local folder (Syncthing or any other app) or a private Git repository you already control.

## Features

**Connections**
- SSH with password, key or OpenSSH certificate; host key verification (known hosts)
- Mosh, Telnet, USB serial console and the device's own shell
- Chained jump hosts and per-host SOCKS5/HTTP proxy
- Local, remote and dynamic port forwarding with saved rules
- SSH agent and agent forwarding

**Terminal**
- xterm-256color and truecolor, several background sessions with automatic reconnect
- Sessions tab with quick connect (`user@host -p port`) that suggests saved hosts as you type, recent targets and a preview of each open session; reconnect, duplicate or save as a host from its card
- Session bar to switch sessions, open another one (same host, another host, local shell or serial) and open its files in the shell's current folder (OSC 7)
- SSH round trip time in the status line
- A panel in place of the keyboard with keys, snippets, history and appearance (per session or saved to the host)
- Configurable key bar (esc, tab, ctrl, alt, F1-F12, arrows), gestures and hardware keyboard
- Search in the output; six themes (including Solarized and Amber), fonts and size
- Snippets with variables, on connect or on several hosts at once; save any command from the history as one
- Command suggestions from the host's history, encrypted session logs and bell alerts
- Two sessions side by side on tablets

**Hosts and keys**
- Groups with inherited values, tags and search
- The server's OS is detected on connect and shown with its logo
- Generate Ed25519, ECDSA and RSA keys; import with passphrase; reusable identities
- Install a public key on the server (`ssh-copy-id`)
- Import from `~/.ssh/config`, CSV, PuTTY, SecureCRT, MobaXterm, AWS EC2, DigitalOcean and Azure
- Find SSH servers on the local network

**Files**
- Two-pane SFTP browser (server and phone): upload, download, rename, delete and permissions
- Upload files from anywhere on the phone, or whole folders with their subfolders
- Path breadcrumbs, sort by name, date, size or type, hidden files, search in the folder and go to a path
- Open a terminal in the folder shown
- Editor for remote text files

**Sync**
- End-to-end encrypted with a master password
- Local folder (for Syncthing) or Git repository over SSH, with history and restore
- Per-record merge between devices, with deletions marked so removed items don't come back

**Language**
- English and Spanish; follows the device language and can be changed in Settings

## Install
Shelly is not on Google Play. Install it from GitHub:

1. Download `shelly-vX.Y.Z-arm64-v8a.apk` from the [latest release](https://github.com/JuanJRP/shelly/releases/latest). It's the one for almost every phone; `armeabi-v7a` is for old 32-bit phones and `x86_64` for emulators.
2. Open it and allow installing apps from that source when Android asks.

The app checks the releases for new versions once a day; when you accept, it downloads the APK for your processor and opens the installer. You can also track it with [Obtainium](https://github.com/ImranR98/Obtainium) using the repo URL.

Each release also includes a `.tar.gz` with the Linux build.

### Verify the APK
Every release is signed with the same key. An APK signed with a different one won't install over yours.

| | |
|---|---|
| Package | `io.github.juanjrp.shelly` |
| Certificate (SHA-256) | `CC:67:34:06:A4:43:A0:42:41:ED:93:C7:49:96:B9:4C:BD:71:67:2C:ED:9E:D2:9E:CA:DA:E8:C6:3B:30:C3:3D` |

```sh
apksigner verify --print-certs shelly-vX.Y.Z-arm64-v8a.apk
```

## Privacy and security
- Everything the app stores goes into a single encrypted file (`vault.bin`, AES-256-GCM). The key is random and lives in the Android Keystore; opening the app asks for a PIN or fingerprint.
- Turning on sync creates a master password that wraps that key. The remote storage only sees an unreadable file.
- Private keys and passwords never leave the device unencrypted. There is no analytics and no Shelly server.
- The only connection the app makes on its own is the daily check against the GitHub releases API, which can be turned off in Settings.

## Development
Requirements: Flutter 3.44.8 (stable), Java 17, Android SDK.

```sh
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # after changing freezed classes
flutter analyze
flutter test
flutter run
```

Generated files (`*.freezed.dart`) are committed; CI fails if they are out of date.

### Stack
- Flutter and Dart 3; SSH with `dartssh2`, terminal with `xterm.dart`
- Riverpod for state and dependency injection, go_router for navigation, freezed for models
- `cryptography` (AES-256-GCM); key in the Keystore with `flutter_secure_storage`

### Architecture
MVVM + DDD + Clean Architecture, organized by feature:

```
lib/
  app/                  router, theme, navigation, dependency wiring
  core/                 Result, Failure, ids
  shared/presentation/  design system theme and components
  features/<feature>/
    domain/             entities, value objects, repository interfaces
    application/        use cases, providers
    infrastructure/     implementations, disk and network
    presentation/       views, view models, widgets
```

- `domain` is pure Dart: no Flutter and no I/O.
- Features only import each other's `domain` or `application`.
- `test/architecture_test.dart` fails if any of these rules breaks.
- Errors cross layers as `Result<T>` with a `Failure`, not as exceptions.

### Branches
- `main`: what's released. Each release is a `vX.Y.Z` tag.
- `develop`: integration.
- `feature/<name>` and `fix/<name>`: branch off `develop` and go back to `develop`.
- `hotfix/<name>`: branches off `main` and goes back to `main` and `develop`.

## Credits
Made by [JuanJRP](https://github.com/JuanJRP). Inter and JetBrains Mono fonts, under the SIL Open Font License 1.1 (`assets/fonts/`). OS logos from [Simple Icons](https://simpleicons.org), CC0 1.0 except those listed in `assets/os/LICENSES.txt`; trademarks belong to their owners.

## License
[GPL-3.0](LICENSE). The fonts in `assets/fonts/` and the logos in `assets/os/` have their own licenses.
