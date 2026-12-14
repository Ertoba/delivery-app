import 'dart:convert';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixam_mart_delivery/features/notification/domain/services/courier_notification_text.dart';
import 'package:sixam_mart_delivery/api/api_client.dart';
import 'package:sixam_mart_delivery/features/notification/domain/models/notification_model.dart';
import 'package:sixam_mart_delivery/features/notification/domain/repositories/notification_repository_interface.dart';
import 'package:sixam_mart_delivery/util/app_constants.dart';

class NotificationRepository implements NotificationRepositoryInterface {
  final ApiClient apiClient;
  final SharedPreferences sharedPreferences;
  NotificationRepository({
    required this.apiClient,
    required this.sharedPreferences,
  });

  @override
  Future<List<NotificationModel>?> getList() async {
    List<NotificationModel>? notificationList;
    Response response = await apiClient.getData(
      '${AppConstants.notificationUri}${_getUserToken()}',
    );
    if (response.statusCode == 200) {
      notificationList = [];
      final dynamic payload = response.body;
      final List<dynamic> notifications = payload is List
          ? payload
          : payload is Map && payload['data'] is List
              ? List<dynamic>.from(payload['data'] as List)
              : <dynamic>[];
      for (final row in notifications.whereType<Map<String, dynamic>>()) {
        final notify = NotificationModel.fromJson(row);
        final Object? rawData = row['data'];
        final Map? data = rawData is Map ? rawData : null;
        notify.title = CourierNotificationText.notification(
          data?['title']?.toString() ?? notify.title, type: notify.data?.type,
        );
        notify.description = CourierNotificationText.notification(
          data?['description']?.toString() ?? notify.description, type: notify.data?.type,
        );
        notificationList.add(notify);
      }
    }
    return notificationList;
  }

  @override
  Future<bool> sendDeliveredNotification(int? orderID) async {
    Response response = await apiClient.postData(
      AppConstants.deliveredOrderNotificationUri,
      {"_method": "put", 'token': _getUserToken(), 'order_id': orderID},
    );
    return (response.statusCode == 200);
  }

  @override
  void saveSeenNotificationCount(int count) {
    sharedPreferences.setInt(AppConstants.notificationCount, count);
  }

  @override
  int? getSeenNotificationCount() {
    return sharedPreferences.getInt(AppConstants.notificationCount);
  }

  String _getUserToken() {
    return sharedPreferences.getString(AppConstants.token) ?? "";
  }

  @override
  List<int> getNotificationIdList() {
    List<String>? list = [];
    if (sharedPreferences.containsKey(AppConstants.notificationIdList)) {
      list = sharedPreferences.getStringList(AppConstants.notificationIdList);
    }
    List<int> notificationIdList = [];
    for (var id in list!) {
      notificationIdList.add(jsonDecode(id));
    }
    return notificationIdList;
  }

  @override
  void addSeenNotificationIdList(List<int> notificationList) {
    List<String> list = [];
    for (int id in notificationList) {
      list.add(jsonEncode(id));
    }
    sharedPreferences.setStringList(AppConstants.notificationIdList, list);
  }

  @override
  Future add(value) {
    throw UnimplementedError();
  }

  @override
  Future delete(int? id) {
    throw UnimplementedError();
  }

  @override
  Future get(int? id) {
    throw UnimplementedError();
  }

  @override
  Future update(Map<String, dynamic> body) {
    throw UnimplementedError();
  }
}
