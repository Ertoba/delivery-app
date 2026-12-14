import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixam_mart_delivery/api/api_client.dart';
import 'package:sixam_mart_delivery/features/profile/domain/repositories/profile_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('legacy and current account blockers preserve server detail', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    const message = 'You have cash in hand, you have to pay the due to delete your account.';
    for (final status in [203, 403]) {
      final repository = ProfileRepository(
        apiClient: _FakeCourierApi(preferences, Response(
          statusCode: status,
          statusText: 'HTTP reason phrase',
          body: {'errors': [{'code': 'on-going', 'message': message}]},
        )),
        sharedPreferences: preferences,
      );

      final result = await repository.deleteDriver();
      expect(result.isSuccess, isFalse);
      expect(result.message, message);
    }
  });
}

class _FakeCourierApi extends ApiClient {
  final Response response;

  _FakeCourierApi(SharedPreferences preferences, this.response)
      : super(
          appBaseUrl: 'https://example.invalid',
          sharedPreferences: preferences,
        );

  @override
  Future<Response> deleteData(
    String uri, {
    Map<String, String>? headers,
    bool handleError = true,
  }) async => response;
}
