import 'package:flutter/material.dart';

import 'screens/search_screen.dart';
import 'screens/shops_settings_screen.dart';
import 'screens/temu_vetter_screen.dart';
import 'screens/today_deals_screen.dart';
import 'services/api_client.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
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

  static const _destinations = [
    (
      label: 'Search',
      icon: Icons.search_rounded,
      selectedIcon: Icons.manage_search_rounded,
    ),
    (
      label: 'Today',
      icon: Icons.local_fire_department_outlined,
      selectedIcon: Icons.local_fire_department_rounded,
    ),
    (
      label: 'Temu Vet',
      icon: Icons.fact_check_outlined,
      selectedIcon: Icons.fact_check_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final useRail = width >= 720;

    final pages = [
      SearchScreen(
        api: widget.api,
        onJumpToTemuVetter: () => setState(() => _index = 2),
      ),
      TodayDealsScreen(api: widget.api),
      TemuVetterScreen(api: widget.api),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('DealPulse JO'),
        actions: [
          IconButton(
            tooltip: 'Jordan Shops Directory (149)',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => ShopsDirectoryPage(api: widget.api),
              ),
            ),
            icon: const Icon(Icons.storefront_outlined),
          ),
          IconButton(
            tooltip: 'Settings',
            onPressed: () => showSettingsSheet(
              context: context,
              api: widget.api,
              themeMode: widget.themeMode,
              onThemeModeChanged: widget.onThemeModeChanged,
            ),
            icon: const Icon(Icons.tune_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: Row(
        children: [
          if (useRail)
            NavigationRail(
              selectedIndex: _index,
              labelType: NavigationRailLabelType.all,
              onDestinationSelected: (i) => setState(() => _index = i),
              destinations: _destinations
                  .map(
                    (d) => NavigationRailDestination(
                      icon: Icon(d.icon),
                      selectedIcon: Icon(d.selectedIcon),
                      label: Text(d.label),
                    ),
                  )
                  .toList(),
            ),
          if (useRail) const VerticalDivider(width: 1),
          Expanded(child: IndexedStack(index: _index, children: pages)),
        ],
      ),
      bottomNavigationBar: useRail
          ? null
          : NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: (i) => setState(() => _index = i),
              destinations: _destinations
                  .map(
                    (d) => NavigationDestination(
                      icon: Icon(d.icon),
                      selectedIcon: Icon(d.selectedIcon),
                      label: d.label,
                    ),
                  )
                  .toList(),
            ),
    );
  }
}
