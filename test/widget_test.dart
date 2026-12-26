import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:smart_room/main.dart';
import 'package:smart_room/state/auth_provider.dart';
import 'package:smart_room/state/room_provider.dart';

void main() {
  testWidgets('SmartRoomApp renders MaterialApp', (tester) async {
    final roomProvider = RoomProvider(firestore: null);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider()),
          ChangeNotifierProvider<RoomProvider>.value(value: roomProvider),
        ],
        child: const SmartRoomApp(),
      ),
    );

    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
