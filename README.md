# RGL Window Manager

![RGL Open Source project banner](docs/banner.svg)

**RGL Open Source · Free tools. Real solutions.**

[Polski](README.pl.md) · [Changelog](CHANGELOG.md) · [MIT License](LICENSE)

![Swift](https://img.shields.io/badge/Swift-native-F05138) ![Apple Silicon](https://img.shields.io/badge/macOS-Apple%20Silicon-222222) ![License](https://img.shields.io/badge/license-MIT-2ea44f)

## Overview

Windows-style macOS window controls: closing the last standard window requests a normal application quit, and the green button toggles maximize/restore. Modifier clicks, modal windows and protected apps retain their normal behavior.

![Last-window close behavior diagram](docs/window-behavior.svg)

## Requirements

- Apple Silicon (arm64); Intel is not qualified.
- Intended for macOS 14 and later; qualified on M4 / macOS 27.2.1 only. Other versions and hardware still need testing.
- Xcode or Command Line Tools for source builds.
- Grant Accessibility in System Settings > Privacy & Security > Accessibility. If mouse events remain unavailable, check Input Monitoring. No third-party runtime dependency.

## Download & install

**[Download the macOS ARM64 app (ZIP)](downloads/RGL-Window-Manager-1.0.0-arm64.zip)** · [SHA-256 checksum](downloads/SHA256SUMS.txt) · [Validation report](docs/VALIDATION.md)

Download the app ZIP above, extract it, and move the application to ~/Applications. The app is ad-hoc signed, not notarized. macOS may require explicit approval in Privacy & Security. Only approve builds from a trusted source; never disable Gatekeeper or SIP.

## Build and install from source

If you downloaded the source archive, extract it and open Terminal in its folder; skip the clone step.

    git clone https://github.com/tyrielmm-bot/-RGL-Window-Manager.git
    cd ./-RGL-Window-Manager
    # No external runtime dependency
    ./build.sh
    ./install.sh

Optional launch at login: ./install.sh --login (on first install). Remove with ./uninstall.sh after quitting. Existing apps and startup files are not overwritten.

## Behavior and limitations

Use the menu bar icon to pause or quit. Normal quit may show save prompts; it never force-quits. Finder, Dock, system processes and common background tools are protected. Custom controls may not be recognized. Test with an empty TextEdit document first. Hold a modifier to preserve native green-button behavior.

## Privacy

Local-only operation, no network uploads, credentials, or persistent telemetry. Accessibility is a sensitive permission. The event tap checks mouse clicks on standard window controls, not keystrokes.

## Credits and support

Developed by RGL Open Source. 

RGL is an independent technology and retro-gaming project by Michał Marusza. I explore classic computers, modern hardware, practical macOS utilities and AI-assisted engineering.

[YouTube](https://www.youtube.com/channel/UCF1jxJh6JCfRQazdSQlh79g) · [TikTok](https://www.tiktok.com/@retrogaminglab) · [Instagram](https://www.instagram.com/retrogaminglaptop/) · [Facebook](https://facebook.com/104422655099409) · [Threads](https://www.threads.net/@retrogaminglaptop) · [X](https://x.com/LaptopRetro) · [Patronite](https://patronite.pl/retrogaminglab)

Licensed under MIT.
