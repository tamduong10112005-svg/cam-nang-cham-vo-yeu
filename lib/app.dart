import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';
import 'core/app_update_service.dart';
import 'core/alarm_service.dart';
import 'core/advance.dart';
import 'core/local_store.dart';
import 'core/security.dart';
import 'core/stored_image.dart';
import 'features/calendar/calendar_hub.dart';
import 'features/home/home_page.dart';
import 'features/notebook/notebook_page.dart';
import 'features/profile/profile_page.dart';
import 'features/reminders/season_tips_page.dart';

const _rose = Color(0xFFB85F7D);
const _darkBackground = Color(0xFF1B1418);

Color _lightBackground(Color accent) =>
    Color.alphaBlend(accent.withValues(alpha: .12), Colors.white);

class LoveCareApp extends StatelessWidget {
  const LoveCareApp({super.key, required this.store});
  final LocalStore store;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final accent = Color(store.themeColorValue);
        final textColor = Color(store.textColorValue);
        final path = store.wallpaperPath;
        final hasWallpaper = path != null && storedImageExists(path);
        final themeMode = switch (store.themeModeSetting) {
          'dark' => ThemeMode.dark,
          _ => ThemeMode.light,
        };
        return MaterialApp(
          title: 'Cẩm nang chăm vợ yêu',
          debugShowCheckedModeBanner: false,
          theme: _theme(
              accent: accent,
              textColor: textColor,
              dark: false,
              hasWallpaper: hasWallpaper),
          darkTheme: _theme(
              accent: accent,
              textColor: const Color(0xFFF3E7EC),
              dark: true,
              hasWallpaper: hasWallpaper),
          themeMode: themeMode,
          builder: (context, child) {
            final dark = Theme.of(context).brightness == Brightness.dark;
            final background =
                dark ? _darkBackground : _lightBackground(accent);
            return Stack(fit: StackFit.expand, children: [
              ColoredBox(color: background),
              if (hasWallpaper) ...[
                ExcludeSemantics(
                  child: storedImageWidget(path,
                      errorBuilder: (context, error, stackTrace) =>
                          const SizedBox.shrink()),
                ),
                ColoredBox(
                    color: background.withValues(alpha: dark ? .78 : .74)),
              ],
              child!,
              if (kIsWeb)
                ValueListenableBuilder<List<Upcoming>>(
                    valueListenable: Advance.upcoming,
                    builder: (context, items, _) {
                      if (items.isEmpty) return const SizedBox.shrink();
                      final item = items.first;
                      return SafeArea(
                          child: Align(
                              alignment: Alignment.topCenter,
                              child: Material(
                                  elevation: 8,
                                  child: ListTile(
                                      title: Text(item.text,
                                          maxLines: 3,
                                          overflow: TextOverflow.ellipsis),
                                      trailing: Wrap(children: [
                                        TextButton(
                                            onPressed: item.skip,
                                            child: const Text('Tắt lần này')),
                                        IconButton(
                                            onPressed: () =>
                                                Advance.hide(item.key),
                                            icon: const Icon(Icons.close),
                                            tooltip: 'Ẩn thông báo')
                                      ])))));
                    }),
              ValueListenableBuilder<AlarmEntry?>(
                valueListenable: AlarmService.instance.ringing,
                builder: (context, alarm, _) => alarm == null
                    ? const SizedBox.shrink()
                    : _RingingOverlay(alarm: alarm),
              ),
            ]);
          },
          home: LockGate(store: store),
        );
      });

  ThemeData _theme(
      {required Color accent,
      required Color textColor,
      required bool dark,
      required bool hasWallpaper}) {
    final background = dark ? _darkBackground : _lightBackground(accent);
    final surface = dark ? const Color(0xFF2A2126) : Colors.white;
    final border = dark ? const Color(0xFF3A2E34) : const Color(0xFFF2E8EC);
    final inputFill = dark ? const Color(0xFF33272D) : const Color(0xFFFFF8FA);
    return ThemeData(
      useMaterial3: true,
      brightness: dark ? Brightness.dark : Brightness.light,
      scaffoldBackgroundColor: hasWallpaper ? Colors.transparent : background,
      fontFamily: store.fontFamily,
      colorScheme: ColorScheme.fromSeed(
          seedColor: accent,
          brightness: dark ? Brightness.dark : Brightness.light,
          primary: accent,
          onSurface: textColor,
          surface: surface),
      textTheme: (dark ? ThemeData.dark() : ThemeData.light()).textTheme.apply(
          fontFamily: store.fontFamily,
          bodyColor: textColor,
          displayColor: textColor),
      appBarTheme: AppBarTheme(
          backgroundColor: background,
          foregroundColor: textColor,
          elevation: 0),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(color: border)),
      ),
      inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: inputFill,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none)),
      navigationBarTheme: NavigationBarThemeData(
          backgroundColor: surface,
          indicatorColor:
              dark ? accent.withValues(alpha: .3) : const Color(0xFFF5DCE5)),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.store});
  final LocalStore store;
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  _MainTab _tab = _MainTab.home;
  CalendarSection _calendarSection = CalendarSection.month;
  String _reminderKind = 'Kỷ niệm';
  bool _checkingUpdates = false;
  bool _wasPaused = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.store.decodeFailures.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'Dữ liệu một phần không đọc được, đã giữ dữ liệu đang có.')));
      }
      unawaited(_checkForUpdates());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _wasPaused = true;
    } else if (state == AppLifecycleState.resumed && _wasPaused) {
      _wasPaused = false;
      unawaited(_checkForUpdates());
    }
  }

  Future<void> _checkForUpdates() async {
    if (kIsWeb ||
        defaultTargetPlatform != TargetPlatform.android ||
        !AppUpdateService.isConfigured ||
        _checkingUpdates) {
      return;
    }
    _checkingUpdates = true;
    try {
      await ProfilePage.checkForUpdate(context,
          store: widget.store, automatic: true);
    } finally {
      _checkingUpdates = false;
    }
  }

  void _open(String destination) {
    if (destination == 'season') {
      Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => SeasonTipsPage(store: widget.store)));
      return;
    }
    setState(() {
      if (destination == 'notebook') {
        _tab = _MainTab.notebook;
        return;
      }
      _tab = _MainTab.calendar;
      _calendarSection = switch (destination) {
        'cycle' => CalendarSection.cycle,
        'alarms' => CalendarSection.alarms,
        'tasks' || 'anniversary' => CalendarSection.reminders,
        _ => CalendarSection.month,
      };
      _reminderKind = destination == 'tasks' ? 'Việc chăm sóc' : 'Kỷ niệm';
    });
  }

  void _openCalendarSection(CalendarSection section) {
    setState(() {
      _calendarSection = section;
      _reminderKind = 'Kỷ niệm';
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomePage(store: widget.store, onOpen: _open),
      CalendarHub(
          store: widget.store,
          section: _calendarSection,
          onOpen: _openCalendarSection,
          reminderKind: _reminderKind),
      NotebookPage(store: widget.store),
      ProfilePage(store: widget.store),
    ];
    final inCalendarSection =
        _tab == _MainTab.calendar && _calendarSection != CalendarSection.month;
    return PopScope<void>(
      canPop: !inCalendarSection,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && inCalendarSection) {
          _openCalendarSection(CalendarSection.month);
        }
      },
      child: Scaffold(
        body: SafeArea(
            bottom: false,
            child: IndexedStack(index: _tab.index, children: pages)),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab.index,
          onDestinationSelected: (index) => setState(() {
            _tab = _MainTab.values[index];
            _calendarSection = CalendarSection.month;
          }),
          destinations: const [
            NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home),
                label: 'Trang chủ'),
            NavigationDestination(
                icon: Icon(Icons.calendar_month_outlined),
                selectedIcon: Icon(Icons.calendar_month),
                label: 'Lịch'),
            NavigationDestination(
                icon: Icon(Icons.menu_book_outlined),
                selectedIcon: Icon(Icons.menu_book),
                label: 'Sổ tay'),
            NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: 'Hồ sơ'),
          ],
        ),
      ),
    );
  }
}

enum _MainTab { home, calendar, notebook, profile }

class LockGate extends StatefulWidget {
  const LockGate({super.key, required this.store});
  final LocalStore store;
  @override
  State<LockGate> createState() => _LockGateState();
}

class _LockGateState extends State<LockGate> with WidgetsBindingObserver {
  late bool _locked;
  final _pin = TextEditingController();
  final _auth = LocalAuthentication();
  bool _failed = false;
  bool _busy = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _locked = widget.store.hasPin;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pin.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && Advance.android) {
      unawaited(Advance.refresh());
    }
    if (state == AppLifecycleState.paused && widget.store.hasPin && mounted) {
      setState(() {
        _locked = true;
        _pin.clear();
      });
    }
  }

  Future<void> _unlock() async {
    setState(() => _busy = true);
    final accepted = await verifyPin(_pin.text, widget.store.pinHash);
    if (!mounted) return;
    setState(() {
      _locked = accepted ? false : _locked;
      _failed = !accepted;
      _busy = false;
    });
    _pin.clear();
  }

  Future<void> _biometric() async {
    setState(() => _busy = true);
    try {
      final ok = await _auth.authenticate(
          localizedReason: 'Mở Cẩm nang chăm vợ yêu', biometricOnly: true);
      if (ok && mounted) setState(() => _locked = false);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content:
                Text('Không thể xác thực sinh trắc học. Hãy dùng mã PIN.')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_locked) return MainShell(store: widget.store);
    return Scaffold(
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        body: SafeArea(
            child: Center(
                child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const CircleAvatar(
                    radius: 34,
                    backgroundColor: Color(0xFFF5DCE5),
                    child: Icon(Icons.lock_outline, size: 30, color: _rose)),
                const SizedBox(height: 18),
                const Text('Cẩm nang đang khóa',
                    style:
                        TextStyle(fontWeight: FontWeight.w800, fontSize: 22)),
                const SizedBox(height: 8),
                const Text('Nhập mã PIN để xem thông tin riêng tư.',
                    textAlign: TextAlign.center),
                const SizedBox(height: 18),
                TextField(
                    controller: _pin,
                    autofocus: true,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    maxLength: 8,
                    onSubmitted: (_) => _unlock(),
                    decoration: InputDecoration(
                        labelText: 'Mã PIN',
                        errorText: _failed ? 'Mã PIN chưa đúng' : null)),
                const SizedBox(height: 8),
                SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                        onPressed: _busy ? null : _unlock,
                        child: const Text('Mở khóa'))),
                if (!kIsWeb && widget.store.biometricEnabled)
                  TextButton.icon(
                      onPressed: _busy ? null : _biometric,
                      icon: const Icon(Icons.fingerprint),
                      label: const Text('Mở bằng sinh trắc học')),
              ])),
        ))));
  }
}

class _RingingOverlay extends StatefulWidget {
  const _RingingOverlay({required this.alarm});
  final AlarmEntry alarm;

  @override
  State<_RingingOverlay> createState() => _RingingOverlayState();
}

class _RingingOverlayState extends State<_RingingOverlay> {
  Offset? _start;
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (event) {
        _start = _scroll.hasClients && _scroll.position.extentAfter > 0
            ? null
            : event.position;
      },
      onPointerCancel: (_) => _start = null,
      onPointerUp: (event) {
        final start = _start;
        _start = null;
        if (start == null) return;
        final delta = start - event.position;
        if (delta.dy >= 80 && delta.dy > delta.dx.abs() * 1.4) {
          unawaited(AlarmService.instance.stopPreview());
        }
      },
      child: Material(
          color: const Color(0xFFFFF8FA),
          child: SafeArea(
              child: Center(
                  child: SingleChildScrollView(
                      controller: _scroll,
                      padding: const EdgeInsets.all(24),
                      child: Column(children: [
                        const Icon(Icons.alarm, size: 64, color: Colors.black),
                        const Text('Báo thức',
                            style:
                                TextStyle(fontSize: 28, color: Colors.black)),
                        const SizedBox(height: 32),
                        const Text('↑  Vuốt lên để tắt báo thức',
                            style:
                                TextStyle(fontSize: 18, color: Colors.black)),
                        const SizedBox(height: 20),
                        FilledButton(
                            onPressed: AlarmService.instance.stopPreview,
                            style: FilledButton.styleFrom(
                                minimumSize: const Size(260, 76),
                                foregroundColor: Colors.black,
                                backgroundColor: const Color(0xFFFFB6CC)),
                            child: const Text('Tắt báo thức',
                                style: TextStyle(fontSize: 22))),
                        const SizedBox(height: 16),
                        OutlinedButton(
                            onPressed: AlarmService.instance.delayRing,
                            style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.black),
                            child: Text(
                                'Reo lại sau ${widget.alarm.delayMinutes} phút')),
                      ]))))));
}
