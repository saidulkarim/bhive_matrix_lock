<div align="center">

# 🟢 bHiVE Matrix Lock

**ENTER THE MATRIX. MAKE YOUR DESKTOP YOUR OWN.**

A Matrix-inspired Windows desktop experience with interactive digital rain, minimalist PIN authentication, and customizable controls.

![Pre-release](https://img.shields.io/badge/pre--release-v0.0.1-00C853?style=for-the-badge)
![Windows](https://img.shields.io/badge/Windows-10%20%7C%2011-0078D4?style=for-the-badge&logo=windows)
![Flutter](https://img.shields.io/badge/Flutter-Desktop-02569B?style=for-the-badge&logo=flutter)
![Dart](https://img.shields.io/badge/Dart-FFI-0175C2?style=for-the-badge&logo=dart)

[![Download pre-release](https://img.shields.io/badge/DOWNLOAD-v0.0.1%20%7C%20Windows%20x64-00A86B?style=for-the-badge&logo=github)](../../releases/download/v0.0.1/bHiVE_Matrix_Lock_Setup_v0.0.1.zip)

[Release notes](../../releases/tag/v0.0.1) · [All releases](../../releases) · [Report an issue](../../issues)

</div>

---

## The experience

Turn your desktop into a living digital canvas. Inspired by the Matrix visual style, bHiVE Matrix Lock combines cascading green characters, glowing trails, a real-time clock and a clean, transparent PIN prompt in a full-screen interface.

```text
                         bHiVE MATRIX LOCK

                            09:23:45
                      TUESDAY, 01 DECEMBER 2026

      ア       0       カ       1       ネ       7       タ
      1        b       7       セ       0       ア       1
      ネ       H       0                タ       1       カ
               i          ╭──────────────╮
               V          │ >  ****█     │
               E          ╰──────────────╯
      カ       1       ネ       0       セ       7       ア

                            [ SETTINGS ]
                            bHiVE v0.0.1
```

_Illustrative layout; actual rain streams are animated._

## ✨ Features

| Feature             | Description                                                                         |
| :------------------ | :---------------------------------------------------------------------------------- |
| Digital rain        | Animated Japanese and alphanumeric characters with glowing heads and fading trails. |
| Interactive streams | Hover over a falling string to pause it; move away to resume.                       |
| Hidden messages     | Embed your own text within the rain.                                                |
| Minimal PIN prompt  | Transparent, rounded input with a terminal-style `>` prefix and masked digits.      |
| Four-digit PIN      | Any four numeric digits, including leading zeros.                                   |
| Live clock          | 12/24-hour time and date, with configurable positioning.                            |
| Quick activation    | Optional double `L` / `l` shortcut while running in the tray.                       |
| Idle activation     | Configurable inactivity timeout with optional native Windows locking.               |
| Startup             | Optional launch in the system tray at Windows sign-in.                              |
| Single instance     | Prevents duplicate persistent instances within the same Windows session.            |
| Local preferences   | JSON configuration and salted PBKDF2 PIN verification.                              |
| Optimized rendering | Approximately 20 FPS animation, cached glyphs, and paused rendering while hidden.   |
| Offline operation   | No internet connection required for normal use.                                     |

## 📥 Download & installation

**First public pre-release: v0.0.1 (Build 1)**

[**Download bHiVE Matrix Lock for Windows (x64)**](../../releases/download/v0.0.1/bHiVE_Matrix_Lock_Setup_v0.0.1.exe)

1. Download the installer from the [v0.0.1 release page](../../releases/tag/v0.0.1).
2. Run `bHiVE_Matrix_Lock_Setup_v0.0.1.exe` and follow the installation wizard.
3. Launch **bHiVE Matrix Lock** from the Start menu or desktop shortcut, if selected.
4. Create and confirm your four-digit application PIN. Press **Enter** to submit.
5. Configure preferences and select **SAVE & RETURN**.

The installer includes Flutter application files and supporting DLLs. Flutter, Dart, VS Code and Visual Studio are not required on the target computer.

### System requirements

| Component        | Requirement                                              |
| :--------------- | :------------------------------------------------------- |
| Operating system | Windows 10 or Windows 11, compatible x64 edition         |
| Runtime          | Microsoft Visual C++ x64 Redistributable, if missing     |
| Internet         | Not required after installation                          |
| Installation     | Per-user installer; normally no administrator privileges |

If the required C++ runtime is missing, install the [Microsoft Visual C++ Redistributable (x64)](https://aka.ms/vs/17/release/vc_redist.x64.exe). The current installer does not bundle this runtime.

## 🎛️ Make it yours

Enter your PIN and select **SETTINGS** at the bottom center of the screen.

| Setting                         | Options                      | Default    |
| :------------------------------ | :--------------------------- | :--------- |
| Matrix rain                     | On / Off                     | On         |
| Rain density                    | 10–100%                      | 80%        |
| Rain speed                      | 0.3×–3.0×                    | 1.0×       |
| Hidden string                   | Up to 32 characters          | Empty      |
| Clock position                  | Top center / Center / Hidden | Top center |
| Clock format                    | 12-hour / 24-hour            | 24-hour    |
| Double-L shortcut               | On / Off                     | Off        |
| Double-L interval               | 150–600 ms                   | 350 ms     |
| Native lock for double L        | On / Off                     | Off        |
| Start at Windows sign-in        | On / Off                     | Off        |
| Automatic inactivity activation | On / Off                     | Off        |
| Idle timeout                    | 1–120 minutes                | 5 minutes  |
| Native lock for inactivity      | On / Off                     | On         |

### Everyday controls

| Action                   | Result                                                            |
| :----------------------- | :---------------------------------------------------------------- |
| Type PIN + Enter         | Hide the Matrix screen in the system tray.                        |
| Incorrect PIN            | Display `wrong password` in red below the input.                  |
| Enter PIN + SETTINGS     | Open preferences.                                                 |
| Hover over a rain stream | Pause only that stream.                                           |
| Move pointer away        | Resume the stream.                                                |
| Double `L` / `l`         | Show Matrix screen when enabled; optionally lock Windows instead. |
| Click tray icon          | Reopen the existing Matrix screen.                                |
| Tray → Lock Windows      | Request native Windows locking.                                   |
| Tray → Exit              | Close the application when hidden.                                |

> Double-L activation is optional because normal typing can trigger it. It works while the application is running in the tray and is not guaranteed to catch every rapid key press.

## 🔐 Security & privacy

**bHiVE Matrix Lock is a desktop overlay, not a replacement for the Windows secure sign-in screen.** Its application PIN does not protect the operating system from task switching, the Start menu, Task Manager or other system-level access. Use native Windows locking for actual computer security.

- Use a separate application PIN, not your Windows password.
- The PIN verifier uses salted PBKDF2-HMAC-SHA256 with 600,000 iterations; a four-digit PIN still has low entropy and is not a strong security boundary.
- Preferences and the PIN verifier are stored locally in the application support directory.
- Native Windows locking is available from the tray and as an optional shortcut or inactivity action.
- Normal application functionality operates offline.

## 🛠️ Development

### Prerequisites

- Flutter SDK with Windows desktop support and compatible Dart SDK
- Visual Studio with **Desktop development with C++** workload and Windows SDK
- VS Code with Flutter and Dart extensions (recommended)
- Inno Setup 6 for generating the installer

From the repository root:

```powershell
flutter doctor -v
flutter config --enable-windows-desktop
flutter pub get
dart format .
flutter analyze
flutter run -d windows
```

If the generated `windows/` directory is missing, initialize Windows platform files from the project root with `flutter create --platforms=windows .` and review the generated changes before building.

To evaluate animation performance:

```powershell
flutter run -d windows --release
```

### Build and distribute

Stop any running instance before rebuilding:

```powershell
Get-Process bhive_matrix_lock -ErrorAction SilentlyContinue | Stop-Process -Force
flutter build windows --release
```

The portable release is located in `build/windows/x64/runner/Release/`. Distribute the entire folder, including DLLs and `data/`, rather than just the application EXE.

If the automated `build_release.ps1` script is present in your checkout and Inno Setup is configured, create the single-file installer with:

```powershell
powershell -ExecutionPolicy Bypass -File .\build_release.ps1
```

Expected installer: `dist/bHiVE_Matrix_Lock_Setup.exe`. Rename or copy it to `bHiVE_Matrix_Lock_Setup_v0.0.1.exe` before uploading it as the GitHub release asset.

The current build script uses the per-user Inno Setup installation path; adjust it if your compiler is installed elsewhere.

### Project structure

```text
bhive_matrix_lock/
├── assets/
│   └── tray.ico
├── lib/
│   ├── main.dart
│   ├── services/
│   │   ├── settings.dart
│   │   ├── windows_service.dart
│   │   └── native_pin_kdf.dart
│   └── widgets/
│       └── matrix_rain.dart
├── windows/                 # Flutter Windows runner
├── installer/               # Generated installer configuration
├── build_release.ps1        # Release automation, if added
├── pubspec.yaml
└── README.md
```

## 🚀 Release status

| Property                | Value                   |
| :---------------------- | :---------------------- |
| Public version          | `0.0.1+1`               |
| Git tag                 | `v0.0.1`                |
| Release channel         | Pre-release             |
| Project name            | `bhive_matrix_lock`     |
| Intended application ID | `com.bhive.matrix_lock` |
| Platform                | Windows x64             |
| Developer               | bHiVE                   |

This is the first public pre-release, following internal development iterations.

### Known limitations

- The Matrix overlay cannot guarantee suppression of Windows system shortcuts or access to the taskbar.
- Multi-monitor secure coverage is not implemented.
- An unsigned installer may trigger Windows SmartScreen warnings.
- Display scaling, cross-machine installation and runtime performance need broader testing.
- Custom background images are intentionally not included; the original black Matrix background is retained.

## Feedback

Found a bug or have an idea? [Open an issue](../../issues) with your Windows version, application version, reproduction steps and relevant screenshots. Do not share your PIN or settings verifier.

## Technology

Flutter Desktop · Dart · CustomPainter · Windows Native API / FFI · Windows CNG · JSON · Inno Setup

---

<div align="center">

**bHiVE Matrix Lock**

_Built for the love of code and the Matrix aesthetic._

© 2026 bHiVE

</div>
