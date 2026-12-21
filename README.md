# Kodo Drop

Kodo Drop is an offline-first file sharing app for Android, iOS/iPadOS, macOS, Windows, and Linux.

## Features

- Direct TCP file transfer over local Wi-Fi, LAN, or mobile hotspot networks
- UDP broadcast discovery with stale-device cleanup
- Manual IPv4 and port connection
- QR connection payload generation and scanning
- SHA-256 transfer verification
- Receiver-side save location selection on Android, Linux, and Windows
- Received files available in Files under On My iPhone > Kodo Drop on iOS
- Transfer history stored locally
- Native Android Wi-Fi Direct peer discovery and connection APIs

## Run

```bash
flutter pub get
flutter run
```

## App icons

The launcher icons for Android, iOS/iPadOS, macOS, Windows, and Linux are generated from `logo.png` in the project root. To regenerate them after changing the source image, run:

```bash
dart run icons_launcher:create
```

## Network ports

- TCP file transfer: `4040`
- UDP discovery: `4041`

No internet connection or external service is required.
# KodoDrop
