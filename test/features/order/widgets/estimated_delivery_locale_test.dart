import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_delivery/features/delivery_module/order/domain/models/order_model.dart';
import 'package:sixam_mart_delivery/features/delivery_module/order/widgets/estimated_delivery_widget.dart';

Map<String, String> language(String code) =>
    (jsonDecode(File('assets/language/$code.json').readAsStringSync())
            as Map<String, dynamic>)
        .map((key, value) => MapEntry(key, value.toString()));

void main() {
  setUp(() {
    Get.addTranslations({'ka_GE': language('ka'), 'en_US': language('en'), 'ru_RU': language('ru')});
  });
  tearDown(() => Get.reset());

  test('tomorrow is translated for all bundled languages', () {
    const expected = {'ar': 'غدًا', 'bn': 'আগামীকাল', 'en': 'Tomorrow',
      'es': 'Mañana', 'ka': 'ხვალ', 'ru': 'Завтра'};
    for (final entry in expected.entries) {
      expect(language(entry.key)['tomorrow'], entry.value);
    }
  });

  test('Georgian overnight ETA changes date label, not server window', () {
    Get.locale = const Locale('ka', 'GE');
    final now = DateTime.now();
    final from = DateTime(now.year, now.month, now.day, 23, 45);
    final to = DateTime(now.year, now.month, now.day + 1, 0, 40);
    final eta = EtaModel(fromAt: from.toIso8601String(), toAt: to.toIso8601String(), window: '23:45 - 00:40');
    expect(OrderEtaHelper.dateText(eta), 'დღეს - ხვალ');
    expect(OrderEtaHelper.windowText(eta), '23:45 - 00:40');
  });
}
