import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixam_mart_delivery/api/api_client.dart';
import 'package:sixam_mart_delivery/common/models/response_model.dart';
import 'package:sixam_mart_delivery/features/my_account/domain/models/collect_cash_payment.dart';
import 'package:sixam_mart_delivery/features/my_account/domain/models/earning_report_model.dart';
import 'package:sixam_mart_delivery/features/my_account/domain/models/loyalty_report_model.dart';
import 'package:sixam_mart_delivery/features/my_account/domain/models/referral_report_model.dart';
import 'package:sixam_mart_delivery/features/my_account/domain/models/wallet_payment_model.dart';
import 'package:sixam_mart_delivery/features/my_account/domain/models/withdraw_request_model.dart';
import 'package:sixam_mart_delivery/features/my_account/domain/repositories/my_account_repository_interface.dart';
import 'package:sixam_mart_delivery/helper/route_helper.dart';
import 'package:sixam_mart_delivery/util/app_constants.dart';

class MyAccountRepository implements MyAccountRepositoryInterface {
  final ApiClient apiClient;
  final SharedPreferences sharedPreferences;
  bool _creatingCashPayment = false;
  MyAccountRepository({
    required this.apiClient,
    required this.sharedPreferences,
  });

  @override
  Future<CollectCashPaymentResult> makeCollectCashPayment(
    double amount,
    String paymentGatewayName,
  ) async {
    if (_creatingCashPayment ||
        !amount.isFinite ||
        amount <= 0 ||
        paymentGatewayName != 'keepz') {
      return CollectCashPaymentResult.failure('cash_payment_unavailable'.tr);
    }
    _creatingCashPayment = true;
    try {
      // Probe before creating anything. Old production releases do not expose
      // payment-specific settlement proof: a failed probe MUST make zero POSTs.
      final capability = await apiClient.getData(
        Uri(
          path: CollectCashPayment.statusPath,
          queryParameters: {'token': _getUserToken()},
        ).toString(),
        handleError: false,
      );
      final body = capability.body;
      if (capability.statusCode != 200 ||
          body is! Map ||
          body['verification_version'] is! int ||
          body['verification_version'] != 1 ||
          body['supports_embedded_keepz'] != true ||
          body['supports_cancellation'] != true) {
        return CollectCashPaymentResult.failure('cash_payment_unavailable'.tr);
      }
      final response = await apiClient
          .postData(AppConstants.makeCollectedCashPaymentUri, {
            'amount': amount,
            'payment_gateway': paymentGatewayName,
            'callback': RouteHelper.success,
            'token': _getUserToken(),
          }, handleError: false);
      if (response.statusCode == 200 && response.body is Map) {
        return CollectCashPaymentResult.success(
          CollectCashPayment.fromJson(
            response.body as Map,
            Uri.parse(AppConstants.baseUrl),
          ),
        );
      }
      return CollectCashPaymentResult.failure(
        response.statusText ?? 'cash_payment_unavailable'.tr,
      );
    } catch (_) {
      return CollectCashPaymentResult.failure('cash_payment_unavailable'.tr);
    } finally {
      _creatingCashPayment = false;
    }
  }

  @override
  Future<CollectCashPaymentStatus> getCollectCashPaymentStatus(
    CollectCashPayment payment,
  ) async {
    // Construct our own authenticated read endpoint. Never accept a WebView
    // URL or a server-supplied off-origin URL as an API request destination.
    final uri = Uri(
      path: CollectCashPayment.statusPath,
      queryParameters: {
        'payment_id': payment.paymentId,
        'token': _getUserToken(),
      },
    );
    final response = await apiClient.getData(
      uri.toString(),
      handleError: false,
    );
    if (response.statusCode != 200 || response.body is! Map) {
      return CollectCashPaymentStatus(
        payment.paymentId,
        CollectCashPaymentState.pending,
      );
    }
    try {
      return CollectCashPaymentStatus.fromJson(
        response.body as Map,
        payment.paymentId,
      );
    } on FormatException {
      return CollectCashPaymentStatus(
        payment.paymentId,
        CollectCashPaymentState.pending,
      );
    }
  }

  @override
  Future<CollectCashPaymentStatus> cancelCollectCashPayment(
    CollectCashPayment payment,
  ) async {
    try {
      final response = await apiClient.postData(CollectCashPayment.cancelPath, {
        'payment_id': payment.paymentId,
        'token': _getUserToken(),
      }, handleError: false);
      if (response.statusCode == 200 && response.body is Map) {
        return CollectCashPaymentStatus.fromJson(
          response.body as Map,
          payment.paymentId,
        );
      }
    } catch (_) {
      // Never release an unverified transfer just because the modal closed.
    }
    return CollectCashPaymentStatus(
      payment.paymentId,
      CollectCashPaymentState.pending,
    );
  }

  @override
  Future<List<Transactions>?> getList() async {
    List<Transactions>? transactions;
    Response response = await apiClient.getData(
      '${AppConstants.walletPaymentListUri}?token=${_getUserToken()}',
    );
    if (response.statusCode == 200) {
      transactions = [];
      WalletPaymentModel walletPaymentModel = WalletPaymentModel.fromJson(
        response.body,
      );
      transactions.addAll(walletPaymentModel.transactions ?? <Transactions>[]);
    }
    return transactions;
  }

  @override
  Future<List<Transactions>?> getWalletProvidedEarningList() async {
    List<Transactions>? walletProvidedTransactions;
    Response response = await apiClient.getData(
      '${AppConstants.walletProvidedEarningListUri}?token=${_getUserToken()}',
    );
    if (response.statusCode == 200) {
      walletProvidedTransactions = [];
      WalletPaymentModel walletPaymentModel = WalletPaymentModel.fromJson(
        response.body,
      );
      walletProvidedTransactions.addAll(
        walletPaymentModel.transactions ?? <Transactions>[],
      );
    }
    return walletProvidedTransactions;
  }

  @override
  Future<ResponseModel> makeWalletAdjustment() async {
    ResponseModel responseModel;
    Response response = await apiClient.postData(
      AppConstants.makeWalletAdjustmentUri,
      {'token': _getUserToken()},
      handleError: false,
    );
    if (response.statusCode == 200) {
      responseModel = ResponseModel(true, 'wallet_adjustment_successfully'.tr);
    } else {
      responseModel = ResponseModel(false, response.statusText);
    }
    return responseModel;
  }

  String _getUserToken() {
    return sharedPreferences.getString(AppConstants.token) ?? "";
  }

  @override
  Future<EarningReportModel?> getEarningReport({
    String? offset,
    String? type,
    String? dateRange,
    String? startDate,
    String? endDate,
  }) async {
    EarningReportModel? earningReportModel;
    Response response;

    if (startDate != null && endDate != null) {
      response = await apiClient.getData(
        '${AppConstants.earningReportUri}?limit=10&offset=$offset&type=$type&date_range=$dateRange&start_date=$startDate&end_date=$endDate&token=${_getUserToken()}',
      );
    } else {
      response = await apiClient.getData(
        '${AppConstants.earningReportUri}?limit=10&offset=$offset&type=$type&date_range=$dateRange&start_date=&end_date=&token=${_getUserToken()}',
      );
    }

    if (response.statusCode == 200) {
      earningReportModel = EarningReportModel.fromJson(response.body);
    }
    return earningReportModel;
  }

  @override
  Future<ReferralReportModel?> getReferralReport({
    String? offset,
    String? type,
    String? dateRange,
    String? startDate,
    String? endDate,
  }) async {
    ReferralReportModel? referralReportModel;
    Response response;

    if (startDate != null && endDate != null) {
      response = await apiClient.getData(
        '${AppConstants.referralReportUri}?limit=10&offset=$offset&type=$type&date_range=$dateRange&start_date=$startDate&end_date=$endDate&token=${_getUserToken()}',
      );
    } else {
      response = await apiClient.getData(
        '${AppConstants.referralReportUri}?limit=10&offset=$offset&type=$type&date_range=$dateRange&start_date=&end_date=&token=${_getUserToken()}',
      );
    }

    if (response.statusCode == 200) {
      referralReportModel = ReferralReportModel.fromJson(response.body);
    }
    return referralReportModel;
  }

  @override
  Future<LoyaltyReportModel?> getLoyaltyReport({
    String? offset,
    String? type,
    String? dateRange,
    String? startDate,
    String? endDate,
  }) async {
    LoyaltyReportModel? loyaltyReportModel;
    Response response;

    if (startDate != null && endDate != null) {
      response = await apiClient.getData(
        '${AppConstants.loyaltyReportUri}?limit=10&offset=$offset&type=$type&date_range=$dateRange&start_date=$startDate&end_date=$endDate&token=${_getUserToken()}',
      );
    } else {
      response = await apiClient.getData(
        '${AppConstants.loyaltyReportUri}?limit=10&offset=$offset&type=$type&date_range=$dateRange&start_date=&end_date=&token=${_getUserToken()}',
      );
    }

    if (response.statusCode == 200) {
      loyaltyReportModel = LoyaltyReportModel.fromJson(response.body);
    }
    return loyaltyReportModel;
  }

  @override
  Future<Response> downloadEarningInvoice({
    required int dmId,
    String? earningType,
  }) async {
    Response response;

    if (earningType != null) {
      response = await apiClient.getData(
        '${AppConstants.earningReportInvoiceUri}/$dmId?earning_type=$earningType',
        handleError: false,
      );
    } else {
      response = await apiClient.getData(
        '${AppConstants.earningReportInvoiceUri}/$dmId',
        handleError: false,
      );
    }
    return response;
  }

  @override
  Future<List<WithdrawRequestModel>?> getWithdrawRequestList() async {
    List<WithdrawRequestModel>? withdrawRequestList;
    Response response = await apiClient.getData(
      '${AppConstants.getWithdrawList}?token=${_getUserToken()}',
    );
    if (response.statusCode == 200) {
      withdrawRequestList = [];
      final dynamic payload = response.body;
      final List<dynamic> requests = payload is List
          ? payload
          : payload is Map && payload['data'] is List
          ? List<dynamic>.from(payload['data'] as List)
          : payload is Map && payload['withdrawals'] is List
          ? List<dynamic>.from(payload['withdrawals'] as List)
          : <dynamic>[];
      withdrawRequestList = requests
          .map((e) => WithdrawRequestModel.fromJson(e))
          .toList();
    }
    return withdrawRequestList;
  }

  @override
  Future<Response?> getLoyaltyPointList({
    String? offset,
    String? dateRange,
    String? startDate,
    String? endDate,
    String? transactionType,
    bool? fromFilter,
  }) async {
    if (fromFilter == true) {
      return await apiClient.getData(
        '${AppConstants.loyaltyPointListUri}?limit=10&offset=$offset&date_range=$dateRange&start_date=${startDate ?? ''}&end_date=${endDate ?? ''}&type=$transactionType&token=${_getUserToken()}',
      );
    } else {
      return await apiClient.getData(
        '${AppConstants.loyaltyPointListUri}?limit=10&offset=$offset&token=${_getUserToken()}',
      );
    }
  }

  @override
  Future<Response> convertPoint(
    String point, {
    required bool isRideActive,
  }) async {
    return await apiClient.getData(
      '${isRideActive ? AppConstants.riderPointConvertUri : AppConstants.dmPointConvertUri}?points=$point&token=${_getUserToken()}',
    );
  }

  @override
  Future<Response?> getRideIncomeStatement(int offset) async {
    return await apiClient.getData(
      '${AppConstants.rideIncomeStatementListUri}$offset&token=${_getUserToken()}',
    );
  }

  @override
  Future<Response?> getDeliveryIncomeStatement(int offset) async {
    return await apiClient.getData(
      '${AppConstants.deliveryIncomeStatementListUri}$offset&token=${_getUserToken()}',
    );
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
