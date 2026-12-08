import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'config/api_config.dart';
import 'screens/dashboard_screen.dart';
import 'screens/chat_screen.dart';
import 'screens/logging_screen.dart';
import 'screens/analytics_screen.dart';
import 'screens/login_screen.dart';
import 'services/api_service.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const NutritionReactApp());
}

class NutritionReactApp extends StatelessWidget {
  const NutritionReactApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Nutrition ReAct',
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      home: ValueListenableBuilder<bool>(
        valueListenable: ApiService().loggedIn,
        builder: (context, loggedIn, _) =>
            loggedIn ? const HomeScreen() : const LoginScreen(),
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  final List<Widget> _screens = const [
    DashboardScreen(),
    ChatScreen(),
    LoggingScreen(),
    AnalyticsScreen(),
  ];

  final List<BottomNavigationBarItem> _navItems = const [
    BottomNavigationBarItem(
      icon: Icon(Icons.dashboard),
      label: 'Dashboard',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.chat),
      label: 'Chat',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.add_circle),
      label: 'Logging',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.bar_chart),
      label: 'Analytics',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nutrition ReAct'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Log out',
            onPressed: () => ApiService().logout(),
          ),
        ],
      ),
      body: _buildResponsiveBody(context),
      bottomNavigationBar: BottomNavigationBar(
        items: _navItems,
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
      ),
    );
  }

  Widget _buildResponsiveBody(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;
    // Scroll each tab's content, never the layout shell: the NavigationRail
    // and Chat (Column + Expanded) both need a bounded height. Chat scrolls
    // its own message list; the other tabs are plain columns.
    final screen = _selectedIndex == 1
        ? _screens[_selectedIndex]
        : SingleChildScrollView(child: _screens[_selectedIndex]);

    if (isMobile) {
      return screen;
    } else {
      // Tablet/Desktop layout with sidebar
      return Row(
        children: [
          NavigationRail(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (int index) {
              setState(() {
                _selectedIndex = index;
              });
            },
            labelType: NavigationRailLabelType.all,
            destinations: const [
              NavigationRailDestination(
                icon: Icon(Icons.dashboard),
                label: Text('Dashboard'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.chat),
                label: Text('Chat'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.add_circle),
                label: Text('Logging'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.bar_chart),
                label: Text('Analytics'),
              ),
            ],
          ),
          Expanded(child: screen),
        ],
      );
    }
  }
}
