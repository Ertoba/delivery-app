import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_delivery/features/notification/domain/services/courier_notification_text.dart';

void main() {
  setUp(() {
    Get.addTranslations({
      for (final entry in {'ka_GE': 'ka', 'en_US': 'en', 'ru_RU': 'ru'}.entries)
        entry.key: Map<String, String>.from(
          jsonDecode(File('assets/language/${entry.value}.json').readAsStringSync()) as Map,
        ),
    });
  });

  tearDown(() => Get.reset());

  Future<void> chooseLanguage(WidgetTester tester, Locale locale) async {
    await tester.pumpWidget(GetMaterialApp(locale: locale, home: const SizedBox()));
    await tester.pumpAndSettle();
  }

  testWidgets('known Georgian order events resolve from older stored English copy', (tester) async {
    await chooseLanguage(tester, const Locale('ka', 'GE'));
    expect(CourierNotificationText.notification('Order notification', type: 'order_status'),
        'შეკვეთის შეტყობინება');
    expect(CourierNotificationText.notification('  Order  is Processing! ', type: 'order_status'),
        'შეკვეთა მუშავდება');
    expect(CourierNotificationText.notification('Ready for delivery', type: 'order_status'),
        'მზადაა მიტანისთვის');
    expect(CourierNotificationText.notification('Order is delivered', type: 'order_status'),
        'შეკვეთა წარმატებით მიაწოდეს');
  });

  testWidgets('known content follows app language; custom content stays untouched', (tester) async {
    await chooseLanguage(tester, const Locale('ru', 'RU'));
    expect(CourierNotificationText.notification('Order is processing', type: 'push_notification'),
        'Order is processing');
    expect(CourierNotificationText.notification('Bring order to gate 2', type: 'order_status'),
        'Bring order to gate 2');
    expect(CourierNotificationText.notification('Order is processing', type: 'order_status'),
        'Заказ обрабатывается');
  });

  testWidgets('active, order, and payment feedback use distinct localized copy', (tester) async {
    await chooseLanguage(tester, const Locale('ka', 'GE'));
    expect(CourierNotificationText.feedback('Active status updated.'), 'ონლაინ სტატუსი განახლდა');
    expect(CourierNotificationText.feedback('Status updated'), 'შეკვეთის სტატუსი განახლდა');
    expect(CourierNotificationText.feedback('Payment status updated'), 'გადახდის სტატუსი განახლდა');
    expect(CourierNotificationText.feedback('Network unavailable'), 'Network unavailable');
  });
  const cashDue = 'You have cash in hand, you have to pay the due to delete your account.';
  const orders = 'Please complete your ongoing and accepted orders';
  for (final entry in {
    const Locale('ka', 'GE'):
        'თქვენ გაქვთ შეგროვებული ნაღდი თანხა. ანგარიშის წაშლამდე დაფარეთ დავალიანება.',
    const Locale('ru', 'RU'):
        'У вас есть собранные наличные. Погасите задолженность, прежде чем удалить аккаунт.',
    const Locale('en', 'US'): cashDue,
  }.entries) {
    testWidgets('legacy courier account blockers follow ${entry.key}', (tester) async {
      await chooseLanguage(tester, entry.key);
      expect(CourierNotificationText.feedback(cashDue), entry.value);
      if (entry.key.languageCode == 'ka') {
        expect(CourierNotificationText.feedback(orders),
            'ანგარიშის წაშლამდე დაასრულეთ მიმდინარე და მიღებული შეკვეთები.');
      }
      expect(CourierNotificationText.feedback('Unexpected custom warning'), 'Unexpected custom warning');
    });
  }
}
