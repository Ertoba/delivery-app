import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixam_mart_delivery/features/delivery_module/order/helper/order_location_marker.dart';
import 'package:sixam_mart_delivery/util/images.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('request map selects the actual order module', () {
    expect(orderPickupMarkerKind('food', parcel: false), OrderPickupMarkerKind.restaurant);
    expect(orderPickupMarkerRasterAsset(OrderPickupMarkerKind.restaurant), Images.restaurantMarker);
    expect(orderPickupMarkerKind('ecommerce', parcel: false), OrderPickupMarkerKind.electronics);
    expect(orderPickupMarkerKind('grocery', parcel: false), OrderPickupMarkerKind.grocery);
    expect(orderPickupMarkerKind('pharmacy', parcel: false), OrderPickupMarkerKind.pharmacy);
    for (final type in <String?>[null, 'unknown']) {
      expect(orderPickupMarkerKind(type, parcel: false), OrderPickupMarkerKind.store);
    }
    expect(orderPickupMarkerGlyph(OrderPickupMarkerKind.electronics), Icons.devices);
    expect(orderPickupMarkerGlyph(OrderPickupMarkerKind.grocery), Icons.shopping_cart);
    expect(orderPickupMarkerGlyph(OrderPickupMarkerKind.pharmacy), Icons.local_pharmacy);
    expect(orderPickupMarkerGlyph(OrderPickupMarkerKind.store), Icons.storefront);
  });

  test('parcel receiver marker remains a person regardless of module', () {
    for (final type in <String?>['parcel', 'food', 'ecommerce', null]) {
      expect(orderPickupMarkerKind(type, parcel: true), OrderPickupMarkerKind.person);
    }
    expect(orderPickupMarkerRasterAsset(OrderPickupMarkerKind.person), Images.userMarker);
  });

  test('each custom module marker renders a valid 100px PNG', () async {
    for (final kind in [
      OrderPickupMarkerKind.electronics,
      OrderPickupMarkerKind.grocery,
      OrderPickupMarkerKind.pharmacy,
      OrderPickupMarkerKind.store,
    ]) {
      final bytes = await renderOrderPickupMarker(kind);
      expect(bytes.take(8), [137, 80, 78, 71, 13, 10, 26, 10]);
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      expect(frame.image.width, 100);
      expect(frame.image.height, 100);
      frame.image.dispose();
      codec.dispose();
    }
  });
}
