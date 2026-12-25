import 'package:sixam_mart_delivery/util/images.dart';

/// Use the order's module, not a restaurant default. A parcel's receiver is
/// a person; unknown or non-food store modules use the existing storefront.
String orderPickupMarkerAsset(String? moduleType, {required bool parcel}) {
  if (parcel) return Images.userMarker;
  if (moduleType == 'food') return Images.restaurantMarker;
  return Images.markerStore;
}
