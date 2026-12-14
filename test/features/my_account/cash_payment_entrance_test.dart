import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixam_mart_delivery/features/my_account/widgets/cash_payment_entrance.dart';

void main() {
  const entrance = Key('entrance');
  const content = Key('hosted-checkout');

  Widget fixture({bool disableAnimations = false}) => MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: disableAnimations),
      child: Center(
        child: CashPaymentEntrance(
          key: entrance,
          initialHeightFactor: 0.5,
          builder: (opened) => SizedBox(
            height: 400,
            child: opened ? const Text('Keepz', key: content) : const Text('Loading'),
          ),
        ),
      ),
    ),
  );

  testWidgets('reveals the panel progressively before showing the web content', (tester) async {
    await tester.pumpWidget(fixture());
    expect(tester.getSize(find.byKey(entrance)).height, closeTo(200, 1));
    expect(find.byKey(content), findsNothing);
    await tester.pump(const Duration(milliseconds: 120));
    expect(tester.getSize(find.byKey(entrance)).height, inExclusiveRange(200, 400));
    expect(find.byKey(content), findsNothing);
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byKey(entrance)).height, closeTo(400, 1));
    expect(find.byKey(content), findsOneWidget);
  });

  testWidgets('reduce motion opens the checkout immediately', (tester) async {
    await tester.pumpWidget(fixture(disableAnimations: true));
    expect(tester.getSize(find.byKey(entrance)).height, closeTo(400, 1));
    expect(find.byKey(content), findsOneWidget);
  });
}
