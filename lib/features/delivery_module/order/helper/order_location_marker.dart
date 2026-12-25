import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:sixam_mart_delivery/util/images.dart';

enum OrderPickupMarkerKind { restaurant, electronics, grocery, pharmacy, store, person }

/// Use the order's own module. Parcel contacts and food retain their
/// existing assets; unknown store types have a storefront fallback.
OrderPickupMarkerKind orderPickupMarkerKind(String? moduleType, {required bool parcel}) {
  if (parcel) return OrderPickupMarkerKind.person;
  switch (moduleType) {
    case 'food':
      return OrderPickupMarkerKind.restaurant;
    case 'ecommerce':
      return OrderPickupMarkerKind.electronics;
    case 'grocery':
      return OrderPickupMarkerKind.grocery;
    case 'pharmacy':
      return OrderPickupMarkerKind.pharmacy;
    default:
      return OrderPickupMarkerKind.store;
  }
}

String? orderPickupMarkerRasterAsset(OrderPickupMarkerKind kind) {
  switch (kind) {
    case OrderPickupMarkerKind.restaurant:
      return Images.restaurantMarker;
    case OrderPickupMarkerKind.person:
      return Images.userMarker;
    default:
      return null;
  }
}

IconData? orderPickupMarkerGlyph(OrderPickupMarkerKind kind) {
  switch (kind) {
    case OrderPickupMarkerKind.electronics:
      return Icons.devices;
    case OrderPickupMarkerKind.grocery:
      return Icons.shopping_cart;
    case OrderPickupMarkerKind.pharmacy:
      return Icons.local_pharmacy;
    case OrderPickupMarkerKind.store:
      return Icons.storefront;
    default:
      return null;
  }
}

/// Draw a compact, high-contrast pin matching the existing orange food pin.
/// No new image dependencies, map requests, marker coordinates or anchor
/// changes. The pointed tip sits at the same bottom-center anchor.
Future<Uint8List> renderOrderPickupMarker(OrderPickupMarkerKind kind, {int size = 100}) async {
  final glyph = orderPickupMarkerGlyph(kind);
  if (glyph == null) throw ArgumentError.value(kind, 'kind', 'Use the existing raster asset');
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.scale(size / 100.0);
  const orange = Color(0xFFF57C20);
  final pin = ui.Path()
    ..moveTo(50, 96)
    ..cubicTo(43, 84, 9, 51, 9, 38)
    ..cubicTo(9, 17, 27, 3, 50, 3)
    ..cubicTo(73, 3, 91, 17, 91, 38)
    ..cubicTo(91, 51, 57, 84, 50, 96)
    ..close();
  canvas.drawPath(pin, ui.Paint()..color = orange);
  canvas.drawCircle(const Offset(50, 38), 27, ui.Paint()..color = Colors.white);
  final painter = TextPainter(
    text: TextSpan(
      text: String.fromCharCode(glyph.codePoint),
      style: TextStyle(
        fontFamily: glyph.fontFamily,
        package: glyph.fontPackage,
        fontSize: 36,
        color: orange,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  painter.paint(canvas, Offset(50 - painter.width / 2, 38 - painter.height / 2));
  painter.dispose();

  final picture = recorder.endRecording();
  final image = await picture.toImage(size, size);
  picture.dispose();
  try {
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    if (bytes == null) throw StateError('Could not encode pickup marker');
    return bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes);
  } finally {
    image.dispose();
  }
}
