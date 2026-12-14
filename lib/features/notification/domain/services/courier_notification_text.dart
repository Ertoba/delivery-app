import 'package:get/get.dart';

/// Localize known system copy from saved rows and older backends. Do not
/// translate merchant announcements, chat messages, or unknown server copy.
class CourierNotificationText {
  static const _orderTypes = {
    'order_status', 'order', 'new_order', 'order_request', 'assign', 'unassign',
  };

  static const _orderKeys = <String, String>{
    'order notification': 'courier_order_notification',
    'new order alert, confirm to proceed': 'courier_new_order_alert',
    'new order request': 'new_order_request',
    'order is processing': 'courier_order_processing',
    'order is being processed': 'courier_order_processing',
    'order is preparing': 'order_is_preparing',
    'ready for delivery': 'ready_for_delivery',
    'order is ready for delivery': 'ready_for_delivery',
    'order is ready for handover': 'order_is_ready_for_handover',
    'you are assigned to a order': 'you_have_assigned_a_new_order',
    'you are assigned to an order': 'you_have_assigned_a_new_order',
    'you are unassigned from a order': 'courier_order_unassigned',
    'you are unassigned from an order': 'courier_order_unassigned',
    'order is picked up': 'courier_order_picked_up',
    'order is delivered': 'order_successfully_delivered',
    'order is confirmed': 'courier_order_confirmed',
    'order is canceled': 'courier_order_canceled',
    'order is cancelled': 'courier_order_canceled',
  };

  static const _feedbackKeys = <String, String>{
    'active status updated': 'courier_active_status_updated',
    'you have cash in hand, you have to pay the due to delete your account':
        'courier_account_delete_cash_due',
    'please complete your ongoing and accepted orders':
        'courier_account_delete_ongoing_orders',
    'status updated': 'courier_order_status_updated',
    'order status updated': 'courier_order_status_updated',
    'payment status updated': 'courier_payment_status_updated',
    'order accepted successfully': 'courier_order_accepted',
    'successfully updated': 'update_successfully',
    'updated successfully': 'update_successfully',
    'parcel returned successfully': 'parcel_returned_successfully',
    'you can not accept order on offline': 'make_yourself_online_first',
    'you have an active order and cannot go offline at this time': 'you_can_not_go_offline_now',
  };

  static String notification(String? text, {required String? type}) {
    if (text == null) return '';
    final normalized = _normalize(text);
    // Older Ready for delivery rows did not always include a type.
    if (!_orderTypes.contains(type) &&
        !(type == null && normalized == 'ready for delivery')) return text;
    return _translated(text, _orderKeys[normalized]);
  }

  static String? feedback(String? text) =>
      text == null ? null : _translated(text, _feedbackKeys[_normalize(text)]);

  static String _normalize(String text) => text
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[.!?]+$'), '')
      .replaceAll(RegExp(r'\s+'), ' ');

  static String _translated(String fallback, String? key) {
    if (key == null) return fallback;
    final translated = key.tr;
    return translated == key ? fallback : translated;
  }
}
