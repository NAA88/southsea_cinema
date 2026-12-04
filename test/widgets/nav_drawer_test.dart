import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/widgets/nav_drawer.dart';

void main() {
  Widget buildApp() {
    return MaterialApp(
      routes: <String, WidgetBuilder>{
        '/': (BuildContext context) {
          return Scaffold(
            appBar: AppBar(title: const Text('Home page')),
            drawer: const NavDrawer(),
          );
        },
        '/basket': (BuildContext context) {
          return const Scaffold(body: Text('Basket page'));
        },
      },
    );
  }

  testWidgets('NavDrawer lists every page and closes with its X button',
      (WidgetTester tester) async {
    await tester.pumpWidget(buildApp());
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('My Basket'), findsOneWidget);
    expect(find.text('My Settings'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.byType(NavDrawer), findsNothing);
  });

  testWidgets('A drawer tile closes the drawer and opens its page',
      (WidgetTester tester) async {
    await tester.pumpWidget(buildApp());
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();

    await tester.tap(find.text('My Basket'));
    await tester.pumpAndSettle();

    expect(find.byType(NavDrawer), findsNothing);
    expect(find.text('Basket page'), findsOneWidget);
  });
}
