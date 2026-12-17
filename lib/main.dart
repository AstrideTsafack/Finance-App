import 'package:finance/bottom_navigation.dart';
import 'package:finance/db.dart';
import 'package:finance/pages/settings.dart';
import 'package:flutter/material.dart';
import 'package:finance/pages/welcome.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  bool? isInitialized;

  @override
  void initState() {
    super.initState();
    _checkInitialized();
  }

  Future _checkInitialized() async {
    var result = await DbProvider.instance.checkAccountExists();
    setState(() {
      isInitialized = result;
    });
  }

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ReFi',
      home: (isInitialized == null)
          ? Container()
          : (isInitialized!)
          ? BottomNavBar()
          : WelcomePage(onAccountCreated: () {
            setState(() {
              isInitialized = true;
            });
      },),
      routes: {'/settings': (context) => const Settings()},
    );
  }
}
