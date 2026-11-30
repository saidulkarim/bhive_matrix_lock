// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';
import 'services/settings.dart';
import 'services/windows_service.dart';
import 'widgets/matrix_rain.dart';

const green = Color(0xff00ff41);
Future<void> main(List<String> args) async {
  if (!WindowsService.acquireInstance()) exit(0);
  WidgetsFlutterBinding.ensureInitialized();
  await windowManager.ensureInitialized();
  Settings settings;
  String? loadError;
  try {
    settings = await Settings.load();
  } catch (_) {
    settings = Settings();
    loadError =
        'Settings could not be read. Create a new local access secret or exit and restore your settings file.';
  }
  runApp(MaterialApp(
      title: 'bHiVE Matrix Lock',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
          scaffoldBackgroundColor: Colors.black,
          textTheme: ThemeData.dark().textTheme.apply(
              fontFamily: 'Consolas', bodyColor: green, displayColor: green),
          colorScheme: const ColorScheme.dark(primary: green)),
      home: LockHome(
          settings: settings,
          background: args.contains('--background') && loadError == null,
          loadError: loadError)));
}

class LockHome extends StatefulWidget {
  const LockHome(
      {super.key,
      required this.settings,
      required this.background,
      this.loadError});
  final Settings settings;
  final bool background;
  final String? loadError;
  @override
  State<LockHome> createState() => _LockHomeState();
}

class _LockHomeState extends State<LockHome> with TrayListener, WindowListener {
  Settings get s => widget.settings;
  final secret = TextEditingController();
  final confirm = TextEditingController();
  final focus = FocusNode();
  bool upgrading = false;
  bool get creatingPin => !s.configured || upgrading;
  bool get legacyInput => s.needsPinUpgrade && !upgrading;
  bool busy = false,
      visible = true,
      settingsOpen = false,
      armed = true,
      trayReady = false;
  DateTime nextAttempt = DateTime.fromMillisecondsSinceEpoch(0);
  int failures = 0;
  String status = '';
  bool error = false;
  bool wrongPassword = false;
  final rainPointer = ValueNotifier<Offset?>(null);
  Timer? timer;
  Timer? shortcutTimer;
  bool lWasDown = false;
  DateTime? lastL;
  @override
  void initState() {
    super.initState();
    if (widget.loadError != null) {
      status = widget.loadError!;
      error = true;
    }
    trayManager.addListener(this);
    windowManager.addListener(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => initialize());
  }

  Future<void> initialize() async {
    try {
      await trayManager.setIcon(
          '${File(Platform.resolvedExecutable).parent.path}\\data\\flutter_assets\\assets\\tray.ico');
      await trayManager.setToolTip('bHiVE Matrix Lock');
      await trayManager.setContextMenu(Menu(items: [
        MenuItem(key: 'show', label: 'Show Matrix screen'),
        MenuItem(key: 'native', label: 'Lock Windows'),
        MenuItem.separator(),
        MenuItem(key: 'exit', label: 'Exit bHiVE Matrix Lock')
      ]));
      trayReady = true;
    } catch (e) {
      if (mounted) setStatus('Tray unavailable: $e', true);
    }
    await windowManager.waitUntilReadyToShow(
        const WindowOptions(
            title: 'bHiVE Matrix Lock',
            backgroundColor: Colors.black,
            titleBarStyle: TitleBarStyle.hidden), () async {
      await windowManager.setPreventClose(false);
      if (widget.background && s.configured && trayReady) {
        await hideScreen();
      } else {
        await showScreen();
      }
    });
    if (mounted) {
      timer = Timer.periodic(const Duration(seconds: 2), (_) => checkIdle());
      refreshShortcutTimer();
    }
  }

  void setStatus(String message, [bool failed = false]) {
    if (mounted) {
      setState(() {
        status = message;
        error = failed;
        wrongPassword = false;
      });
    }
  }

  void showWrongPassword() {
    if (mounted) {
      setState(() {
        wrongPassword = true;
        status = '';
        error = false;
      });
    }
  }

  Future<void> showScreen() async {
    if (!mounted) return;
    setState(() {
      visible = true;
      settingsOpen = false;
      upgrading = false;
      wrongPassword = false;
      status = '';
      rainPointer.value = null;
      secret.clear();
      confirm.clear();
    });
    refreshShortcutTimer();
    await windowManager.setFullScreen(true);
    await windowManager.setAlwaysOnTop(true);
    await windowManager.show();
    await windowManager.focus();
    if (mounted) focus.requestFocus();
  }

  Future<void> hideScreen() async {
    if (!trayReady) {
      await windowManager.close();
      return;
    }
    if (mounted) {
      setState(() {
        visible = false;
        settingsOpen = false;
        secret.clear();
        confirm.clear();
      });
    }
    refreshShortcutTimer();
    await windowManager.setAlwaysOnTop(false);
    await windowManager.hide();
  }

  void refreshShortcutTimer() {
    shortcutTimer?.cancel();
    shortcutTimer = null;
    if (s.doubleL && !visible) {
      shortcutTimer = Timer.periodic(
          const Duration(milliseconds: 25), (_) => checkShortcut());
    }
    lastL = null;
    lWasDown = false;
  }

  void checkShortcut() {
    if (!s.doubleL || !s.configured || visible || busy || settingsOpen) {
      lastL = null;
      lWasDown = false;
      return;
    }
    final down = WindowsService.lDown();
    if (down && !lWasDown) {
      final now = DateTime.now();
      if (lastL != null &&
          now.difference(lastL!).inMilliseconds <= s.doubleLWindow) {
        lastL = null;
        if (s.doubleLNative) {
          nativeLock();
        } else {
          unawaited(showScreen());
        }
      } else {
        lastL = now;
      }
    }
    lWasDown = down;
  }

  void nativeLock() {
    if (!WindowsService.lock()) {
      setStatus('[ERROR] Windows lock request failed.', true);
    }
  }

  Future<void> checkIdle() async {
    if (!s.autoLock || !s.configured || busy || settingsOpen || !trayReady) {
      return;
    }
    final idle = WindowsService.idle();
    if (idle == null) return;
    if (idle < Duration(minutes: s.idleMinutes)) {
      armed = true;
      return;
    }
    if (!armed) return;
    armed = false;
    if (s.nativeLock) {
      nativeLock();
    } else if (!visible) {
      await showScreen();
    }
  }

  @override
  void onTrayIconMouseDown() {
    showScreen();
  }

  @override
  void onTrayIconRightMouseDown() {
    trayManager.popUpContextMenu();
  }

  @override
  void onTrayMenuItemClick(MenuItem item) {
    switch (item.key) {
      case 'show':
        showScreen();
        break;
      case 'native':
        nativeLock();
        break;
      case 'exit':
        if (!visible) windowManager.close();
        break;
    }
  }

  Future<void> submit() async {
    if (busy) return;
    final value = secret.text;
    if (value.isEmpty) return;
    if (!legacyInput && !RegExp(r"^[0-9]{4}$").hasMatch(value)) {
      setStatus("[ERROR] Enter exactly four digits.", true);
      return;
    }
    if (DateTime.now().isBefore(nextAttempt)) {
      secret.clear();
      setStatus('[ERROR] Wait before retrying.', true);
      return;
    }
    if (creatingPin) {
      if (!RegExp(r'^[0-9]{4}$').hasMatch(value)) {
        setStatus('[ERROR] Enter exactly four digits.', true);
        return;
      }
      if (value != confirm.text) {
        setStatus('[ERROR] Secrets do not match.', true);
        return;
      }
    }
    setState(() {
      busy = true;
      wrongPassword = false;
      status = '';
    });
    secret.clear();
    confirm.clear();
    try {
      if (creatingPin) {
        await s.setSecret(value);
        await s.save();
        if (mounted) {
          setState(() {
            upgrading = false;
            settingsOpen = true;
          });
        }
        setStatus('[OK] PIN saved. Configure your preferences.');
      } else if (await s.verify(value)) {
        if (s.needsPinUpgrade) {
          failures = 0;
          nextAttempt = DateTime.fromMillisecondsSinceEpoch(0);
          if (mounted) setState(() => upgrading = true);
          setStatus('[SETUP] Create your new four-digit PIN.');
          return;
        }
        failures = 0;
        nextAttempt = DateTime.fromMillisecondsSinceEpoch(0);
        setStatus('[OK] Application access granted.');
        await hideScreen();
      } else {
        failures++;
        nextAttempt =
            DateTime.now().add(Duration(seconds: failures >= 5 ? 30 : 2));
        showWrongPassword();
      }
    } catch (e) {
      setStatus('[ERROR] $e', true);
    } finally {
      if (mounted) {
        setState(() => busy = false);
        if (!settingsOpen && visible) focus.requestFocus();
      }
    }
  }

  Future<void> openSettings() async {
    if (busy) return;
    if (creatingPin) {
      setStatus("Create and confirm your four-digit PIN first.", true);
      return;
    }
    final value = secret.text;
    secret.clear();
    if (value.isEmpty ||
        (!legacyInput && !RegExp(r'^[0-9]{4}$').hasMatch(value))) {
      setStatus('Enter your PIN, then select SETTINGS.', true);
      return;
    }
    if (DateTime.now().isBefore(nextAttempt)) {
      setStatus('Wait before retrying.', true);
      return;
    }
    setState(() {
      busy = true;
      wrongPassword = false;
      status = '';
    });
    try {
      if (await s.verify(value)) {
        failures = 0;
        if (s.needsPinUpgrade) {
          setState(() => upgrading = true);
          setStatus("[SETUP] Create your new four-digit PIN.");
        } else {
          setState(() => settingsOpen = true);
        }
      } else {
        failures++;
        nextAttempt =
            DateTime.now().add(Duration(seconds: failures >= 5 ? 30 : 2));
        showWrongPassword();
      }
    } catch (e) {
      setStatus('[ERROR] $e', true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> saveSettings() async {
    setState(() => busy = true);
    try {
      await WindowsService.startup(s.startup);
      await s.save();
      if (mounted) setState(() => settingsOpen = false);
      setStatus('');
    } catch (e) {
      setStatus('[ERROR] $e', true);
    } finally {
      if (mounted) {
        setState(() => busy = false);
        if (!settingsOpen) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) focus.requestFocus();
          });
        }
      }
    }
  }

  Widget settingsPanel() => ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 640),
      child: Card(
          color: Colors.black.withOpacity(.94),
          child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('bHiVE / CONFIGURATION',
                    style: TextStyle(fontSize: 22, color: green)),
                SwitchListTile(
                    title: const Text('Matrix rain animation'),
                    value: s.matrix,
                    onChanged:
                        busy ? null : (v) => setState(() => s.matrix = v)),
                Text('Rain speed: ${s.rainSpeed.toStringAsFixed(1)}x'),
                Slider(
                    value: s.rainSpeed,
                    min: .3,
                    max: 3,
                    divisions: 27,
                    onChanged:
                        busy ? null : (v) => setState(() => s.rainSpeed = v)),
                Text('Rain density: ${(s.rainDensity * 100).round()}%'),
                Slider(
                    value: s.rainDensity,
                    min: .1,
                    max: 1,
                    divisions: 9,
                    onChanged:
                        busy ? null : (v) => setState(() => s.rainDensity = v)),
                TextFormField(
                    initialValue: s.hiddenText,
                    maxLength: 32,
                    decoration: const InputDecoration(
                        labelText: 'Hidden message in rain (not a secret)'),
                    onChanged: (v) => setState(() => s.hiddenText = v)),
                SwitchListTile(
                    title: const Text('Double L / ll shortcut'),
                    subtitle: const Text(
                        'Works while in tray. Normal typing may trigger this shortcut.'),
                    value: s.doubleL,
                    onChanged:
                        busy ? null : (v) => setState(() => s.doubleL = v)),
                if (s.doubleL)
                  SwitchListTile(
                      title: const Text('Use native Windows lock for double L'),
                      subtitle: const Text(
                          'Off: show Matrix screen. On: use Windows secure sign-in.'),
                      value: s.doubleLNative,
                      onChanged: busy
                          ? null
                          : (v) => setState(() => s.doubleLNative = v)),
                Text('Double L interval: ${s.doubleLWindow} ms'),
                Slider(
                    value: s.doubleLWindow.toDouble(),
                    min: 150,
                    max: 600,
                    divisions: 9,
                    onChanged: busy
                        ? null
                        : (v) => setState(() => s.doubleLWindow = v.round())),
                DropdownButtonFormField<String>(
                    value: s.clockPosition,
                    decoration: const InputDecoration(
                        labelText: 'Clock and date position'),
                    items: const [
                      DropdownMenuItem(value: 'top', child: Text('Top center')),
                      DropdownMenuItem(value: 'center', child: Text('Center')),
                      DropdownMenuItem(value: 'hidden', child: Text('Hidden'))
                    ],
                    onChanged: busy
                        ? null
                        : (v) {
                            if (v != null) setState(() => s.clockPosition = v);
                          }),
                SwitchListTile(
                    title: const Text('24-hour clock'),
                    value: s.clock24,
                    onChanged:
                        busy ? null : (v) => setState(() => s.clock24 = v)),
                SwitchListTile(
                    title: const Text('Start in tray at Windows sign-in'),
                    value: s.startup,
                    onChanged:
                        busy ? null : (v) => setState(() => s.startup = v)),
                SwitchListTile(
                    title: const Text('Automatically lock after inactivity'),
                    value: s.autoLock,
                    onChanged:
                        busy ? null : (v) => setState(() => s.autoLock = v)),
                SwitchListTile(
                    title: const Text('Use native Windows lock for inactivity'),
                    subtitle: const Text(
                        'Recommended. Matrix-only mode is not system security.'),
                    value: s.nativeLock,
                    onChanged:
                        busy ? null : (v) => setState(() => s.nativeLock = v)),
                Text('Idle timeout: ${s.idleMinutes} minutes'),
                Slider(
                    value: s.idleMinutes.toDouble(),
                    min: 1,
                    max: 120,
                    divisions: 119,
                    onChanged: busy
                        ? null
                        : (v) => setState(() => s.idleMinutes = v.round())),
                TextButton(
                    onPressed: busy ? null : saveSettings,
                    child: const Text('[ SAVE & RETURN ]')),
              ]))));
  Widget terminal(double width) => ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 320),
      child: Container(
          padding: EdgeInsets.all(width < 500 ? 8 : 12),
          color: Colors.transparent,
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (creatingPin)
                  const Text('[SETUP] Create a four-digit application PIN.'),
                if (legacyInput)
                  const Text(
                      '[UPGRADE] Enter your previous application password once.'),
                TextField(
                    controller: secret,
                    focusNode: focus,
                    autofocus: true,
                    enabled: !busy,
                    obscureText: true,
                    obscuringCharacter: '*',
                    enableSuggestions: false,
                    autocorrect: false,
                    cursorColor: green,
                    cursorWidth: 10,
                    cursorRadius: Radius.zero,
                    style: const TextStyle(
                        color: green, fontSize: 18, fontFamily: 'Consolas'),
                    inputFormatters: [
                      if (!legacyInput) FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(legacyInput ? 128 : 4)
                    ],
                    decoration: InputDecoration(
                        prefixIcon: Padding(
                            padding: const EdgeInsets.only(left: 16, right: 10),
                            child: Text('>',
                                style: TextStyle(
                                    color: green,
                                    fontSize: width < 500 ? 18 : 22,
                                    fontWeight: FontWeight.bold))),
                        prefixIconConstraints:
                            const BoxConstraints(minWidth: 0, minHeight: 0),
                        filled: true,
                        fillColor: Colors.transparent,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide:
                                const BorderSide(color: Color(0x6600FF41))),
                        enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide:
                                const BorderSide(color: Color(0x6600FF41))),
                        focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide:
                                const BorderSide(color: green, width: 1.5))),
                    onChanged: (_) {
                      if (wrongPassword) setState(() => wrongPassword = false);
                    },
                    onSubmitted: (_) {
                      if (!creatingPin) {
                        submit();
                      } else {
                        FocusScope.of(context).nextFocus();
                      }
                    }),
                if (creatingPin)
                  TextField(
                      controller: confirm,
                      enabled: !busy,
                      obscureText: true,
                      obscuringCharacter: '*',
                      enableSuggestions: false,
                      autocorrect: false,
                      inputFormatters: [
                        if (!legacyInput)
                          FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(legacyInput ? 128 : 4)
                      ],
                      decoration: const InputDecoration(
                          prefixText: 'CONFIRM: ',
                          prefixStyle: TextStyle(color: green),
                          border: InputBorder.none),
                      onSubmitted: (_) => submit()),
                const SizedBox(height: 8),
                SizedBox(
                    height: 22,
                    child: Center(
                        child: wrongPassword
                            ? const Text('wrong password',
                                style: TextStyle(
                                    color: Colors.redAccent,
                                    fontWeight: FontWeight.bold))
                            : null)),
              ])));
  @override
  Widget build(BuildContext context) =>
      Scaffold(body: LayoutBuilder(builder: (context, c) {
        final width = c.maxWidth;
        return MouseRegion(
            onHover: (event) {
              rainPointer.value = event.localPosition;
            },
            onExit: (_) {
              rainPointer.value = null;
            },
            child: Stack(fit: StackFit.expand, children: [
              const ColoredBox(color: Colors.black),
              if (visible && s.matrix)
                MatrixRain(
                    speed: s.rainSpeed,
                    density: s.rainDensity,
                    hiddenText: s.hiddenText,
                    pointer: rainPointer),
              const ColoredBox(color: Color(0x33000000)),
              SafeArea(
                  child: Column(children: [
                Padding(
                    padding: const EdgeInsets.all(12),
                    child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        spacing: 24,
                        runSpacing: 4,
                        children: const [
                          Text('bHiVE MATRIX LOCK',
                              style: TextStyle(letterSpacing: 2, color: green))
                        ])),
                if (visible && !settingsOpen && s.clockPosition == 'top')
                  Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      child: Clock(clock24: s.clock24, compact: true)),
                Expanded(
                    child: Center(
                        child: SingleChildScrollView(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 16),
                            child: settingsOpen
                                ? settingsPanel()
                                : Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                        if (visible &&
                                            s.clockPosition == 'center') ...[
                                          Clock(clock24: s.clock24),
                                          const SizedBox(height: 24)
                                        ],
                                        terminal(width)
                                      ])))),
                Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: SizedBox(
                        height: 24,
                        child: Center(
                            child: Text(
                                busy
                                    ? '[INFO] Processing...'
                                    : status.replaceAll(RegExp(r'\s+'), ' '),
                                maxLines: 1,
                                softWrap: false,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    color:
                                        error ? Colors.redAccent : green))))),
                if (!settingsOpen)
                  Center(
                      child: TextButton(
                          onPressed: busy ? null : openSettings,
                          child: const Text('[ SETTINGS ]'))),
                const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('bHiVE v0.3.3',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: green, fontSize: 12)))
              ])),
            ]));
      }));
  @override
  void dispose() {
    timer?.cancel();
    shortcutTimer?.cancel();
    trayManager.removeListener(this);
    windowManager.removeListener(this);
    rainPointer.dispose();
    secret.dispose();
    confirm.dispose();
    focus.dispose();
    super.dispose();
  }
}

class Clock extends StatefulWidget {
  const Clock({super.key, required this.clock24, this.compact = false});
  final bool clock24;
  final bool compact;
  @override
  State<Clock> createState() => _ClockState();
}

class _ClockState extends State<Clock> {
  DateTime now = DateTime.now();
  Timer? timer;
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => now = DateTime.now());
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return Column(mainAxisSize: MainAxisSize.min, children: [
      FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
              DateFormat(widget.clock24 ? 'HH:mm:ss' : 'hh:mm:ss a')
                  .format(now),
              style: TextStyle(
                  fontSize: (widget.compact
                          ? (size.width * .045).clamp(26.0, 60.0)
                          : (size.width * .065).clamp(28.0, 110.0))
                      .toDouble(),
                  fontWeight: FontWeight.bold,
                  color: green,
                  shadows: const [Shadow(color: green, blurRadius: 15)]))),
      Text(DateFormat('EEEE, dd MMMM yyyy').format(now).toUpperCase(),
          textAlign: TextAlign.center,
          style: const TextStyle(color: green, letterSpacing: 2))
    ]);
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }
}
