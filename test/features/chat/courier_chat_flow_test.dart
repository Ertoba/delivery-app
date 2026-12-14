import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixam_mart_delivery/api/api_client.dart';
import 'package:sixam_mart_delivery/features/chat/domain/models/conversation_model.dart';
import 'package:sixam_mart_delivery/features/chat/domain/repositories/chat_repository.dart';
import 'package:sixam_mart_delivery/features/chat/domain/services/chat_service.dart';
import 'package:sixam_mart_delivery/features/notification/domain/models/notification_body_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('participant identity and photo stay paired in either thread direction', () {
    final courier = User(id: 20, fName: 'Courier', imageFullUrl: 'courier.png');
    final customer = User(id: 10, fName: 'Customer', imageFullUrl: 'customer.png');
    for (final conversation in [
      Conversation(senderType: 'customer', sender: customer,
          receiverType: 'delivery_man', receiver: courier),
      Conversation(senderType: 'delivery_man', sender: courier,
          receiverType: 'customer', receiver: customer),
    ]) {
      expect(conversation.counterparty?.fName, 'Customer');
      expect(conversation.counterparty?.imageFullUrl, 'customer.png');
      expect(conversation.courier?.imageFullUrl, 'courier.png');
      expect(conversation.counterpartyType, 'customer');
    }
  });

  test('existing customer chat sends by thread ID and accepts 201 with message', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final api = _ChatApi(prefs);
    final service = ChatService(chatRepositoryInterface: ChatRepository(
      apiClient: api, sharedPreferences: prefs,
    ));
    final notification = NotificationBodyModel(type: 'customer');
    final result = await service.processSendMessage(notification, [], 'hello', 12);
    expect(api.sent['conversation_id'], '12');
    expect(api.sent['receiver_type'], 'customer');
    expect(result?.messages?.single.message, 'hello');
    expect(result?.conversation?.counterparty?.fName, 'Customer');
    api.status = 422;
    expect(await service.processSendMessage(notification, [], 'hello', 12), isNull);
  });
}

class _ChatApi extends ApiClient {
  Map<String, String> sent = {};
  int status = 201;

  _ChatApi(SharedPreferences prefs)
      : super(appBaseUrl: 'https://example.invalid', sharedPreferences: prefs);

  @override
  Future<Response> postMultipartData(String uri, Map<String, String> body,
      List<MultipartBody> files, {Map<String, String>? headers, bool handleError = true}) async {
    sent = body;
    return Response(statusCode: status, body: {
      'conversation': {
        'id': 12, 'sender_type': 'customer', 'receiver_type': 'delivery_man',
        'sender': {'id': 10, 'f_name': 'Customer'},
        'receiver': {'id': 20, 'f_name': 'Courier'},
      },
      'data': [{'id': 30, 'sender_id': 20, 'message': 'hello'}],
    });
  }
}
