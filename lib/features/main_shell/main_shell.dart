import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../home/home_screen.dart';
import '../profile/profile_screen.dart';
import '../search/search_screen.dart';
import '../shopping_list/shopping_list_screen.dart';

/// Contenedor de las 4 pantallas principales con bottom navigation.
///
/// Usa `IndexedStack` para mantener vivas todas las pantallas: cuando cambias
/// de tab no se reinicia el scroll ni el state interno de cada una.
///
/// Si una pantalla hija necesita cambiar de tab programáticamente
/// (p. ej. el Home cuando tocas "Crear Nueva Lista" lleva a la pestaña Lista),
/// usa `MainShell.of(context)?.switchTab(MainShellTab.list)`.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  /// Helper para que las pantallas hijas pidan un cambio de tab.
  static _MainShellState? of(BuildContext context) {
    return context.findAncestorStateOfType<_MainShellState>();
  }

  @override
  State<MainShell> createState() => _MainShellState();
}

enum MainShellTab { home, search, list, profile }

class _MainShellState extends State<MainShell> {
  int _index = 0;

  /// API pública (vía `MainShell.of(context)`).
  void switchTab(MainShellTab tab) {
    setState(() => _index = tab.index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: const [
          HomeScreen(),
          SearchScreen(),
          ShoppingListScreen(),
          ProfileScreen(),
        ],
      ),
      bottomNavigationBar: _ShellBottomNav(
        index: _index,
        onChanged: (i) => setState(() => _index = i),
      ),
    );
  }
}

class _ShellBottomNav extends StatelessWidget {
  final int index;
  final ValueChanged<int> onChanged;
  const _ShellBottomNav({required this.index, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        boxShadow: AppShadows.soft,
      ),
      child: SafeArea(
        top: false,
        child: BottomNavigationBar(
          currentIndex: index,
          onTap: onChanged,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: 'Inicio',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.search),
              label: 'Buscar',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.list_alt_outlined),
              activeIcon: Icon(Icons.list_alt_rounded),
              label: 'Lista',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
              label: 'Perfil',
            ),
          ],
        ),
      ),
    );
  }
}