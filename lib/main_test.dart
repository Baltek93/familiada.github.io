import 'package:flutter/material.dart';

import 'src/home_screen_test.dart';

void main() {
  runApp(MyTestApp());
}

class MyTestApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SalsoFamiliada - Test DB',
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: HomeScreenTest(),
    );
  }
}
