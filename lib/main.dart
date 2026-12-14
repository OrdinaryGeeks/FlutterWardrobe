import 'package:material_ui/material_ui.dart';

import 'screens/closet_screen.dart';
import 'screens/mirror_screen.dart';
import 'screens/outfits_screen.dart';
import 'store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await WardrobeStore.load();
  runApp(WardrobeApp(store: store));
}

class WardrobeApp extends StatelessWidget {
  const WardrobeApp({super.key, required this.store});

  final WardrobeStore store;

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF8A5A44);
    return WardrobeScope(
      store: store,
      child: MaterialApp(
        title: 'Wardrobe',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: seed)),
        darkTheme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: seed, brightness: Brightness.dark),
        ),
        home: const HomeShell(),
      ),
    );
  }
}

/// Bottom tabs: Closet, Mirror, Outfits.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  void _go(int tab) => setState(() => _tab = tab);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          const ClosetScreen(),
          MirrorScreen(onGoToOutfits: () => _go(2)),
          OutfitsScreen(onGoToMirror: () => _go(1)),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: _go,
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.checkroom_outlined), selectedIcon: Icon(Icons.checkroom), label: 'Closet'),
          NavigationDestination(
              icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Mirror'),
          NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined),
              selectedIcon: Icon(Icons.calendar_month),
              label: 'Outfits'),
        ],
      ),
    );
  }
}
