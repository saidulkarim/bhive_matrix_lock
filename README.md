# bHiVE Matrix Lock v0.3.3+6

Project `bhive_matrix_lock`; intended identity `com.bhive.matrix_lock`.

## Apply update
Exit existing instances from the tray or stop them in PowerShell:

```powershell
Get-Process bhive_matrix_lock -ErrorAction SilentlyContinue | Stop-Process -Force
```

Copy `lib/`, `assets/`, and `pubspec.yaml` into the existing project; retain the generated `windows/` directory. Merge other dependencies if necessary. Then:

```powershell
flutter pub get
dart format .
flutter analyze
flutter run -d windows
```

## Four-digit PIN
New installations accept exactly four ASCII digits including leading zeroes. Confirm and press Enter. On upgrades, enter the old application password once to migrate to a four-digit PIN; existing preferences are retained. Enter the PIN and click SETTINGS (bottom center) to open preferences, or press Enter to hide the application in the tray. Do not use your Windows password. Local PINs are low entropy; native Windows authentication is necessary for actual security.

## Window behavior and performance
- A session-local Windows named mutex rejects additional instances before app initialization in Dart. Close all old versions before updating. A second launch exits rather than activating the first instance; use the tray to reopen it.
- The full-screen window is always-on-top while visible, and releases this property when hidden. It does not intercept Windows keys, prevent task switching or replace the Windows secure desktop. Native locking is available from tray and optional double-L or idle settings. Double-L defaults to showing the Matrix overlay from v0.3.2; native Windows lock is a separate opt-in setting.
- Matrix rendering updates approximately 20 times per second with speed independent of repaint cadence. The clock and rain stop updating when hidden; double-L polling runs only when enabled and hidden. PIN verification uses Windows CNG PBKDF2 in a worker isolate with a compatible Dart fallback. The 600,000 iteration count and existing verifier format are unchanged. Actual performance must be measured on Windows.
- The previous undefined `density5` typo is corrected.
- Hidden messages, startup, configurable animation and inactivity controls remain available. Startup is opt-in and should be enabled from a permanent release location only.

## Build

```powershell
flutter build windows --release
explorer build\windows\x64\runner\Release
```

Distribute the full release folder, not just its EXE. The app intentionally does not disable system recovery shortcuts. Native Windows locking is the only OS security boundary. Source has not been compiled or tested on Windows in this environment; verify mutex behavior, migration, CNG compatibility, DPI, and performance locally. Multi-monitor secure coverage is not implemented.

### v0.3.1
- Wrong password appears directly below the PIN input; other status messages appear in a single centered footer line.
- Hover over a falling stream to pause that stream; move away to resume. Other streams continue.
- Existing Settings controls for rain density, speed and hidden message remain available.
- Windows runtime verification is required.

### v0.3.2
- Clock/date position: top center (default), center or hidden, persisted in JSON.
- Double L opens Matrix screen by default when enabled; optional native Windows lock remains available. Inactivity mode remains independent.
- Image controls retained because the file picker and Image.file rendering are implemented; added selection and rendering error feedback.
- Windows compilation and runtime behavior not tested here.

### v0.3.3
- Removed custom background images, image selection and clearing controls, and file_picker dependency. Previously saved image paths are ignored and omitted on the next settings save.
