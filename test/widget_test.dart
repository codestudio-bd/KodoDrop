import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kodo_drop/main.dart';
import 'package:kodo_drop/services/qr_service.dart';

void main() {
  testWidgets('Kodo Drop starts on the home screen',
      (WidgetTester tester) async {
    await tester.pumpWidget(const KodoDrop());
    await tester.pump();

    expect(find.text('KODO DROP'), findsOneWidget);
    expect(find.text('Share Anything.'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('ANDROID • WINDOWS • LINUX'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('ANDROID • WINDOWS • LINUX'), findsOneWidget);
  });

  test('QR connection data validates IPv4 and port', () {
    final data = QRService.createConnection(
      address: '192.168.1.25',
      port: 4040,
      deviceName: 'Test Device',
    );

    expect(QRService.parse(data)['address'], '192.168.1.25');
    expect(QRService.isValidAddress('999.1.1.1'), isFalse);
  });
}
