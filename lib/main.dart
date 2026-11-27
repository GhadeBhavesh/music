import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/discover_provider.dart';
import 'providers/library_provider.dart';
import 'providers/search_provider.dart';
import 'screens/home_screen.dart';
import 'screens/library_screen.dart';
import 'screens/search_screen.dart';
import 'services/audio_player_service.dart';
import 'services/itunes_api_service.dart';
import 'services/storage_service.dart';
import 'theme/pulse_theme.dart';
import 'widgets/mini_player.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = await StorageService.create();
  final api = ItunesApiService();

  runApp(PulseApp(storage: storage, api: api));
}

class PulseApp extends StatelessWidget {
  final StorageService storage;
  final ItunesApiService api;

  const PulseApp({
    super.key,
    required this.storage,
    required this.api,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AudioPlayerService>(
          create: (_) => AudioPlayerService(),
        ),
        ChangeNotifierProvider<LibraryProvider>(
          create: (_) => LibraryProvider(storage),
        ),
        ChangeNotifierProvider<DiscoverProvider>(
          create: (_) => DiscoverProvider(api),
        ),
        ChangeNotifierProvider<SearchProvider>(
          create: (_) => SearchProvider(api, storage),
        ),
      ],
      child: Consumer<LibraryProvider>(
        builder: (context, library, _) {
          return MaterialApp(
            title: 'Pulse',
            debugShowCheckedModeBanner: false,
            theme: PulseTheme.light(),
            darkTheme: PulseTheme.dark(),
            themeMode: library.themeMode,
            home: const PulseShell(),
          );
        },
      ),
    );
  }
}

class PulseShell extends StatefulWidget {
  const PulseShell({super.key});

  @override
  State<PulseShell> createState() => _PulseShellState();
}

class _PulseShellState extends State<PulseShell> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final library = context.watch<LibraryProvider>();

    final screens = [
      const HomeScreen(),
      const SearchScreen(),
      LibraryScreen(
        onExploreTap: () => setState(() => _selectedIndex = 0),
      ),
    ];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Branded Aura Stitch Top Header
            Padding(
              padding: const EdgeInsets.fromLTRB(
                PulseSpacing.md,
                PulseSpacing.xs,
                PulseSpacing.sm,
                PulseSpacing.xs,
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: Image.asset(
                      'assets/icon/app_icon.png',
                      width: 30,
                      height: 30,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Pulse',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const Spacer(),
                  Semantics(
                    button: true,
                    label: library.isDarkMode
                        ? 'Switch to light mode'
                        : 'Switch to dark mode',
                    child: SizedBox(
                      width: 48,
                      height: 48,
                      child: IconButton(
                        onPressed: library.toggleThemeMode,
                        icon: Icon(
                          library.isDarkMode
                              ? Icons.light_mode_rounded
                              : Icons.dark_mode_rounded,
                          color: scheme.primary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: IndexedStack(
                index: _selectedIndex,
                children: screens,
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const MiniPlayer(),
          NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (index) {
              setState(() => _selectedIndex = index);
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.explore_outlined),
                selectedIcon: Icon(Icons.explore_rounded),
                label: 'Discover',
              ),
              NavigationDestination(
                icon: Icon(Icons.search_rounded),
                selectedIcon: Icon(Icons.search_rounded),
                label: 'Search',
              ),
              NavigationDestination(
                icon: Icon(Icons.library_music_outlined),
                selectedIcon: Icon(Icons.library_music_rounded),
                label: 'Library',
              ),
            ],
          ),
        ],
      ),
    );
  }
}
