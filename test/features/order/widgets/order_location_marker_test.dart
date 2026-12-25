import 'package:flutter_test/flutter_test.dart';
import 'package:sixam_mart_delivery/features/delivery_module/order/helper/order_location_marker.dart';
import 'package:sixam_mart_delivery/util/images.dart';

void main() {
  test('request map uses the restaurant marker only for food', () {
    expect(orderPickupMarkerAsset('food', parcel: false), Images.restaurantMarker);
    for (final type in <String?>['ecommerce', 'pharmacy', 'grocery', null, 'unknown']) {
      expect(orderPickupMarkerAsset(type, parcel: false), Images.markerStore);
    }
  });

  test('parcel receiver marker stays a person regardless of module', () {
    for (final type in <String?>['parcel', 'food', 'ecommerce', null]) {
      expect(orderPickupMarkerAsset(type, parcel: true), Images.userMarker);
    }
  });
}
