import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/search_screen.dart';
import 'screens/shops_settings_screen.dart';
import 'screens/temu_vetter_screen.dart';
import 'screens/today_deals_screen.dart';
import 'services/api_client.dart';
import 'theme/app_theme.dart';
import 'widgets/glass_kit.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final api = ApiClient();
  await api.init();
  runApp(DealPulseApp(api: api));
}

class DealPulseApp extends StatefulWidget {
  final ApiClient api;
  const DealPulseApp({super.key, required this.api});

  @override
  State<DealPulseApp> createState() => _DealPulseAppState();
}

class _DealPulseAppState extends State<DealPulseApp> {
  ThemeMode _themeMode = ThemeMode.system;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DealPulse JO — Jordan Tech & Temu Deals',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: _themeMode,
      home: HomeShell(
        api: widget.api,
        themeMode: _themeMode,
        onThemeModeChanged: (m) => setState(() => _themeMode = m),
      ),
    );
  }
}

class HomeShell extends StatefulWidget {
  final ApiClient api;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  const HomeShell({
    super.key,
    required this.api,
    required this.themeMode,
    required this.onThemeModeChanged,
  });

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _dockItems = [
    GlassDockItem(
      label: 'Search',
      icon: Icons.search_rounded,
      activeIcon: Icons.manage_search_rounded,
    ),
    GlassDockItem(
      label: 'Today',
      icon: Icons.bolt_outlined,
      activeIcon: Icons.bolt_rounded,
    ),
    GlassDockItem(
      label: 'Temu Vet',
      icon: Icons.verified_outlined,
      activeIcon: Icons.verified_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final ft = context.ft;
    final isDark = context.isDark;
    final topPad = MediaQuery.paddingOf(context).top;

    final pages = [
      SearchScreen(
        api: widget.api,
        onJumpToTemuVetter: () => setState(() => _index = 2),
      ),
      TodayDealsScreen(api: widget.api),
      TemuVetterScreen(api: widget.api),
    ];

    final overlayStyle = (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
        .copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: Scaffold(
        extendBody: true,
        extendBodyBehindAppBar: true,
        backgroundColor: ft.canvas,
        body: AmbientBackdrop(
          child: Stack(
            children: [
              // Active tab view — scrolls smoothly behind top frosted header & bottom glass dock
              Positioned.fill(
                child: IndexedStack(index: _index, children: pages),
              ),

              // Frosted Top Glass Bar
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: ClipRect(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                    child: Container(
                      padding: EdgeInsets.fromLTRB(20, topPad + 10, 20, 10),
                      decoration: BoxDecoration(
                        color: ft.canvas.withValues(alpha: isDark ? 0.72 : 0.78),
                        border: Border(
                          bottom: BorderSide(color: ft.hairline, width: 1),
                        ),
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 960),
                          child: Row(
                            children: [
                              // Brand mark with live emerald pulse dot
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      ft.emerald,
                                      ft.cyan,
                                    ],
                                  ),
                                ),
                                child: const Icon(
                                  Icons.show_chart_rounded,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'DealPulse JO',
                                    style: TextStyle(
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.5,
                                      color: ft.textPrimary,
                                      height: 1.05,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 6,
                                        height: 6,
                                        decoration: BoxDecoration(
                                          color: ft.emerald,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        'LIVE JORDAN & TEMU',
                                        style: TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.85,
                                          color: ft.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const Spacer(),
                              GlassIconButton(
                                icon: Icons.storefront_outlined,
                                tooltip: 'Jordan Shops Directory (149)',
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute<void>(
                                    builder: (_) => ShopsDirectoryPage(api: widget.api),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              GlassIconButton(
                                icon: Icons.tune_rounded,
                                tooltip: 'Appearance & Settings',
                                onPressed: () => showSettingsSheet(
                                  context: context,
                                  api: widget.api,
                                  themeMode: widget.themeMode,
                                  onThemeModeChanged: widget.onThemeModeChanged,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Floating Blurred Glass Bottom Dock
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: FloatingGlassDock(
                  selectedIndex: _index,
                  onSelected: (i) => setState(() => _index = i),
                  items: _dockItems,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
