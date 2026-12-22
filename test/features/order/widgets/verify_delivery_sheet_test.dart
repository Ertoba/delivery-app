import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_delivery/common/models/config_model.dart';
import 'package:sixam_mart_delivery/features/delivery_module/order/controllers/order_controller.dart';
import 'package:sixam_mart_delivery/features/delivery_module/order/domain/models/order_model.dart';
import 'package:sixam_mart_delivery/features/delivery_module/order/domain/services/order_service_interface.dart';
import 'package:sixam_mart_delivery/features/delivery_module/order/widgets/verify_delivery_sheet_widget.dart';
import 'package:sixam_mart_delivery/features/notification/controllers/notification_controller.dart';
import 'package:sixam_mart_delivery/features/notification/domain/services/notification_service_interface.dart';
import 'package:sixam_mart_delivery/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart_delivery/features/splash/domain/services/splash_service_interface.dart';

class _Orders extends Fake implements OrderServiceInterface {}

class _Splash extends Fake implements SplashServiceInterface {}

class _Config extends SplashController {
  _Config() : super(splashServiceInterface: _Splash());

  @override
  ConfigModel get configModel =>
      ConfigModel(currencySymbol: 'GEL', digitAfterDecimalPoint: 2);
}

class _Notifications extends Fake implements NotificationServiceInterface {
  final calls = <int?>[];
  late final response = Completer<bool>();

  @override
  Future<bool> sendDeliveredNotification(int? orderID) async {
    calls.add(orderID);
    return calls.length == 1 ? response.future : true;
  }
}

void main() {
  late _Notifications notifications;

  setUp(() {
    Get.testMode = true;
    notifications = _Notifications();
    Get.put(OrderController(orderServiceInterface: _Orders()));
    Get.put(
      NotificationController(notificationServiceInterface: notifications),
    );
    Get.put<SplashController>(_Config());
  });
  tearDown(Get.reset);

  Widget sheet({bool parcel = true, bool verify = true, bool cod = false}) {
    return GetMaterialApp(
      home: Scaffold(
        body: VerifyDeliverySheetWidget(
          currentOrderModel: OrderModel(
            id: 123,
            orderStatus: 'picked_up',
            orderType: parcel ? 'parcel' : 'delivery',
          ),
          verify: verify,
          isParcel: parcel,
          isSetOtp: verify,
          cod: cod,
          orderAmount: 10,
        ),
      ),
    );
  }

  for (final parcel in [true, false]) {
    testWidgets(
      'requests once on opening and throttles resend (parcel=$parcel)',
      (tester) async {
        await tester.pumpWidget(sheet(parcel: parcel));
        await tester.pump();
        expect(notifications.calls, [123]);
        expect(find.text('resend_it'), findsNothing);
        notifications.response.complete(true);
        await tester.pump();
        Get.find<OrderController>().setOtp('1234');
        await tester.pump();
        expect(notifications.calls, [123]);
        expect(find.text('resend_it (60s)'), findsOneWidget);
        await tester.tap(find.text('resend_it (60s)'));
        expect(notifications.calls, [123]);
        await tester.pump(const Duration(seconds: 60));
        await tester.tap(find.text('resend_it'));
        await tester.pump();
        expect(notifications.calls, [123, 123]);
        expect(Get.find<OrderController>().otp, '1234');
        await tester.pumpWidget(const SizedBox());
      },
    );
  }

  testWidgets('a failed request allows an immediate retry', (tester) async {
    await tester.pumpWidget(sheet(cod: true));
    notifications.response.completeError(Exception('offline'));
    await tester.pump();
    await tester.pump();
    expect(find.text('delivery_code_send_failed'), findsOneWidget);
    await tester.tap(find.text('resend_it'));
    await tester.pump();
    expect(notifications.calls, [123, 123]);
    expect(find.text('delivery_code_send_failed'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'cash collection keeps the entered code and never requests another',
    (tester) async {
      Get.find<OrderController>().setOtp('1234');
      await tester.pumpWidget(sheet(verify: false, cod: true));
      await tester.pump();
      expect(Get.find<OrderController>().otp, '1234');
      expect(notifications.calls, isEmpty);
    },
  );

  testWidgets('closing before the response leaves no pending timer', (
    tester,
  ) async {
    await tester.pumpWidget(sheet());
    await tester.pumpWidget(const SizedBox());
    notifications.response.complete(true);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
