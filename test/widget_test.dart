import 'package:buswatch_campus/models/report.dart';
import 'package:buswatch_campus/widgets/status_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('StatusBadge affiche le libellé de l\'état', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: StatusBadge(status: BusStatus.complet)),
    ));
    expect(find.text('Complet'), findsOneWidget);
  });
}
