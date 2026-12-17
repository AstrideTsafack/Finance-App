import 'package:finance/pages/account_overview.dart';
import 'package:finance/pages/add.dart';
import 'package:finance/pages/calendar.dart';
import 'package:finance/pages/prognostics.dart';
import 'package:flutter/material.dart';

class BottomNavBar extends StatefulWidget {
  const BottomNavBar({super.key});

  @override
  State<BottomNavBar> createState() => BottomNavBarState();

  static BottomNavBarState of(BuildContext context) {
    return context.findAncestorStateOfType<BottomNavBarState>()!;
  }
}

List<(String, Widget, NavigationDestination)> routes = [
  (
    "/add",
    const Add(),
    const NavigationDestination(
      selectedIcon: Icon(Icons.add),
      icon: Icon(Icons.add),
      label: 'Add',
    ),
  ),
  (
    "/calendar",
    const Calendar(),
    const NavigationDestination(
      icon: Icon(Icons.calendar_month),
      label: 'Calendar',
    ),
  ),
  (
    "/",
    const AccountOverview(),
    const NavigationDestination(
      icon: Icon(Icons.home_outlined),
      label: 'Overview',
    ),
  ),
  (
    "/prognostics",
    const Prognostics(),
    const NavigationDestination(
      icon: Icon(Icons.analytics),
      label: 'Prognostics',
    ),
  ),
];

class BottomNavBarState extends State<BottomNavBar> {
  int currentPageIndex = 2;

  void setPageIndex(int index) {
    setState(() {
      currentPageIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: NavigationBar(
        onDestinationSelected: (int index) {
          setState(() {
            currentPageIndex = index;
          });
        },
        selectedIndex: currentPageIndex,
        destinations: routes.map((tuple) => tuple.$3).toList(),
      ),
      body: routes[currentPageIndex].$2,
    );
  }
}
