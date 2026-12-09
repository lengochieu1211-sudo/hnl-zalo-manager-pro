import 'package:flutter_test/flutter_test.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:hnl_zalo_manager/main.dart';

void main() {
  testWidgets('home renders without signing in', (tester) async {
    await tester.pumpWidget(const HnlApp());
    expect(find.text('HNL Zalo Manager Pro'), findsOneWidget);
    expect(find.text('Kết nối Google Drive'), findsOneWidget);
    expect(find.byType(ListView), findsWidgets);
  });
}
