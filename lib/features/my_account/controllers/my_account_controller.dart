import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sixam_mart_delivery/api/api_checker.dart';
import 'package:sixam_mart_delivery/common/models/response_model.dart';
import 'package:sixam_mart_delivery/features/my_account/domain/models/collect_cash_payment.dart';
import 'package:sixam_mart_delivery/features/my_account/domain/models/delivery_income_statement_model.dart';
import 'package:sixam_mart_delivery/features/my_account/domain/models/earning_report_model.dart';
import 'package:sixam_mart_delivery/features/my_account/domain/models/loyalty_point_model.dart';
import 'package:sixam_mart_delivery/features/my_account/domain/models/loyalty_report_model.dart';
import 'package:sixam_mart_delivery/features/my_account/domain/models/referral_report_model.dart';
import 'package:sixam_mart_delivery/features/my_account/domain/models/wallet_payment_model.dart';
import 'package:sixam_mart_delivery/common/widgets/custom_snackbar_widget.dart';
import 'package:sixam_mart_delivery/features/my_account/domain/models/withdraw_request_model.dart';
import 'package:sixam_mart_delivery/features/my_account/domain/services/my_account_service_interface.dart';
import 'package:sixam_mart_delivery/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_delivery/features/ride_module/trip/domain/models/trip_model.dart';

class MyAccountController extends GetxController implements GetxService {
  final MyAccountServiceInterface myAccountServiceInterface;
  MyAccountController({required this.myAccountServiceInterface});

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  List<Transactions>? _transactions;
  List<Transactions>? get transactions => _transactions;

  String? _digitalPaymentName;
  String? get digitalPaymentName => _digitalPaymentName;

  int _paymentIndex = 0;
  int get paymentIndex => _paymentIndex;

  int _selectedIndex = 0;
  int get selectedIndex => _selectedIndex;

  List<Transactions>? _walletProvidedTransactions;
  List<Transactions>? get walletProvidedTransactions =>
      _walletProvidedTransactions;

  late DateTimeRange _selectedDateRange;

  bool _isFiltered = false;
  bool get isFiltered => _isFiltered;

  String? _from;
  String? get from => _from;

  String? _to;
  String? get to => _to;

  int? _pageSize;
  int? get pageSize => _pageSize;

  List<String> _offsetList = [];

  int _offset = 1;
  int get offset => _offset;

  EarningReportModel? _earningReportModel;
  EarningReportModel? get earningReportModel => _earningReportModel;

  List<Data>? _earningList;
  List<Data>? get earningList => _earningList;

  final List<String> _earningTypes = [
    'all_types_earning',
    'delivery_fee',
    'delivery_tips',
  ];
  List<String> get earningTypes => _earningTypes;

  String? _selectedEarningType = 'all_types_earning';
  String? get selectedEarningType => _selectedEarningType;

  final List<String> _dateTypes = ['all_time', 'custom_date_range'];
  List<String> get dateTypes => _dateTypes;

  String? _selectedDateType = 'this_year';
  String? get selectedDateType => _selectedDateType;

  bool? _downloadLoading = false;
  bool? get downloadLoading => _downloadLoading;

  List<WithdrawRequestModel>? _withdrawRequestList;
  List<WithdrawRequestModel>? get withdrawRequestList => _withdrawRequestList;

  ReferralReportModel? _referralReportModel;
  ReferralReportModel? get referralReportModel => _referralReportModel;

  List<RefrealEarnings>? _referralEarningsList;
  List<RefrealEarnings>? get referralEarningsList => _referralEarningsList;

  List<LoyalityPoints>? _loyalityPointsReport;
  List<LoyalityPoints>? get loyalityPointsReport => _loyalityPointsReport;

  LoyaltyPointModel? _loyaltyPointModel;
  LoyaltyPointModel? get loyaltyPointModel => _loyaltyPointModel;

  String? _selectedTransactionType;
  String? get selectedTransactionType => _selectedTransactionType;

  TripModel? _rideIncomeStatement;
  TripModel? get rideIncomeStatement => _rideIncomeStatement;

  DeliveryIncomeStatementModel? _deliveryIncomeStatementModel;
  DeliveryIncomeStatementModel? get deliveryIncomeStatementModel =>
      _deliveryIncomeStatementModel;

  void setSelectedTransactionType(String type) {
    _selectedTransactionType = type;
    update();
  }

  Future<Response> getLoyaltyPointList({
    required int offset,
    required String? dateRange,
    required String? startDate,
    required String? endDate,
    bool fromFilter = false,
    required String transactionType,
  }) async {
    _isLoading = true;

    Response? response = await myAccountServiceInterface.getLoyaltyPointList(
      offset: offset.toString(),
      dateRange: dateRange,
      startDate: startDate,
      endDate: endDate,
      transactionType: transactionType,
      fromFilter: fromFilter,
    );
    if (response!.statusCode == 200) {
      if (offset == 1) {
        _loyaltyPointModel = LoyaltyPointModel.fromJson(response.body);
      } else {
        _loyaltyPointModel!.loyalityPoints!.addAll(
          LoyaltyPointModel.fromJson(response.body).loyalityPoints!,
        );
        _loyaltyPointModel!.offset = LoyaltyPointModel.fromJson(
          response.body,
        ).offset;
        _loyaltyPointModel!.total = LoyaltyPointModel.fromJson(
          response.body,
        ).total;
      }
      _isFiltered = fromFilter;
      _isLoading = false;
    } else {
      _isLoading = false;
    }
    update();
    return response;
  }

  Future<Response> convertPoint(
    String point, {
    required bool isRideActive,
  }) async {
    _isLoading = true;
    update();
    Response response = await myAccountServiceInterface.convertPoint(
      point,
      isRideActive: isRideActive,
    );
    if (response.statusCode == 200) {
      await getLoyaltyPointList(
        offset: 1,
        dateRange: 'this_year',
        startDate: null,
        endDate: null,
        fromFilter: false,
        transactionType: 'both',
      );
      Get.find<ProfileController>().getProfile();
      _isLoading = false;
    } else {
      _isLoading = false;
    }
    update();
    return response;
  }

  bool _creatingCashPayment = false;
  CollectCashPayment? _activeCashPayment;
  int? _cashPaymentOwnerId;

  CollectCashPayment? get activeCashPayment {
    final owner = Get.find<ProfileController>().profileModel?.id;
    return owner != null && owner == _cashPaymentOwnerId
        ? _activeCashPayment
        : null;
  }

  void finishCashPayment(
    CollectCashPayment payment,
    CollectCashPaymentState state,
  ) {
    if (state != CollectCashPaymentState.pending &&
        activeCashPayment?.paymentId == payment.paymentId) {
      _activeCashPayment = null;
    }
  }

  Future<CollectCashPaymentResult> makeCollectCashPayment(
    double amount,
    String paymentGatewayName,
  ) async {
    final existing = activeCashPayment;
    if (existing != null) return CollectCashPaymentResult.success(existing);
    if (_creatingCashPayment || !amount.isFinite || amount <= 0) {
      return CollectCashPaymentResult.failure('cash_payment_unavailable'.tr);
    }
    _creatingCashPayment = true;
    final initiatingOwner = Get.find<ProfileController>().profileModel?.id;
    _isLoading = true;
    update();
    try {
      final result = await myAccountServiceInterface.makeCollectCashPayment(
        amount,
        paymentGatewayName,
      );
      if (result.isSuccess) {
        _activeCashPayment = result.payment;
        _cashPaymentOwnerId = initiatingOwner;
      }
      return result;
    } catch (_) {
      return CollectCashPaymentResult.failure('cash_payment_unavailable'.tr);
    } finally {
      _creatingCashPayment = false;
      _isLoading = false;
      update();
    }
  }

  Future<CollectCashPaymentStatus> getCollectCashPaymentStatus(
    CollectCashPayment payment,
  ) => myAccountServiceInterface.getCollectCashPaymentStatus(payment);

  Future<CollectCashPaymentStatus> cancelCollectCashPayment(
    CollectCashPayment payment,
  ) async {
    final result = await myAccountServiceInterface.cancelCollectCashPayment(
      payment,
    );
    if (result.paymentId == payment.paymentId) {
      finishCashPayment(payment, result.state);
      return result;
    }
    return CollectCashPaymentStatus(
      payment.paymentId,
      CollectCashPaymentState.pending,
    );
  }

  Future<void> refreshSettledCashPayment() async {
    // Never reset a balance locally: fetch the authoritative settled balance
    // and its transaction list only after payment-specific confirmation.
    await Future.wait([
      Get.find<ProfileController>().getProfile(),
      getWalletPaymentList(),
    ]);
  }

  Future<void> getWalletPaymentList() async {
    _transactions = null;
    List<Transactions>? transactions = await myAccountServiceInterface
        .getWalletPaymentList();
    if (transactions != null) {
      _transactions = [];
      _transactions!.addAll(transactions);
    }
    update();
  }

  Future<void> getWalletProvidedEarningList() async {
    _walletProvidedTransactions = null;
    List<Transactions>? walletProvidedTransactions =
        await myAccountServiceInterface.getWalletProvidedEarningList();
    if (walletProvidedTransactions != null) {
      _walletProvidedTransactions = [];
      _walletProvidedTransactions!.addAll(walletProvidedTransactions);
    }
    update();
  }

  Future<void> makeWalletAdjustment() async {
    _isLoading = true;
    update();
    ResponseModel responseModel = await myAccountServiceInterface
        .makeWalletAdjustment();
    if (responseModel.isSuccess) {
      await Get.find<ProfileController>().getProfile();
      await getWalletProvidedEarningList();
      Get.back();
      showCustomSnackBar(responseModel.message, isError: false);
    } else {
      Get.back();
      showCustomSnackBar(responseModel.message, isError: true);
    }
    _isLoading = false;
    update();
  }

  void setPaymentIndex(int index) {
    _paymentIndex = index;
    update();
  }

  void changeDigitalPaymentName(String? name, {bool canUpdate = true}) {
    _digitalPaymentName = name;
    if (canUpdate) {
      update();
    }
  }

  void setIndex(int index) {
    _selectedIndex = index;
    update();
  }

  void showDatePicker(BuildContext context) async {
    final DateTimeRange? result = await showDateRangePicker(
      context: context,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
      currentDate: DateTime.now(),
      saveText: 'Done',
    );

    if (result != null) {
      _selectedDateRange = result;

      _from = _selectedDateRange.start.toString().split(' ')[0];
      _to = _selectedDateRange.end.toString().split(' ')[0];
      update();
      debugPrint('===$from / ===$to');
    }
  }

  Future<void> setDateRange({required String from, required String to}) async {
    _from = from.split(' ')[0];
    _to = to.split(' ')[0];
    update();
    debugPrint('===$_from / ===$_to');
  }

  Future<void> getEarningReport({
    required String offset,
    required String? type,
    required String? dateRange,
    required String? startDate,
    required String? endDate,
    bool fromFilter = false,
  }) async {
    if (offset == '1') {
      _offsetList = [];
      _offset = 1;
      _earningList = null;
      update();
    }
    if (!_offsetList.contains(offset)) {
      _offsetList.add(offset);

      EarningReportModel? earningReportModel = await myAccountServiceInterface
          .getEarningReport(
            offset: offset,
            type: type == 'all_types_earning' ? 'all' : type,
            dateRange: dateRange,
            startDate: startDate,
            endDate: endDate,
          );
      if (earningReportModel != null) {
        if (offset == '1') {
          _earningList = [];
        }
        _earningReportModel = earningReportModel;
        _earningList!.addAll(earningReportModel.earning!.data!);
        _pageSize = earningReportModel.earning!.total;
        _isLoading = false;
        _isFiltered = fromFilter;
        update();
      }
    } else {
      if (isLoading) {
        _isLoading = false;
        update();
      }
    }
  }

  Future<void> getReferralReport({
    required String offset,
    required String? type,
    required String? dateRange,
    required String? startDate,
    required String? endDate,
    bool fromFilter = false,
  }) async {
    if (offset == '1') {
      _offsetList = [];
      _offset = 1;
      _referralEarningsList = null;
      update();
    }
    if (!_offsetList.contains(offset)) {
      _offsetList.add(offset);

      ReferralReportModel? referralRepostModel = await myAccountServiceInterface
          .getReferralReport(
            offset: offset,
            type: type == 'all_types_earning' ? 'all' : type,
            dateRange: dateRange,
            startDate: startDate,
            endDate: endDate,
          );
      if (referralRepostModel != null) {
        if (offset == '1') {
          _referralEarningsList = [];
        }
        _referralReportModel = referralRepostModel;
        _referralEarningsList!.addAll(referralRepostModel.refrealEarnings!);
        _pageSize = referralRepostModel.total;
        _isLoading = false;
        _isFiltered = fromFilter;
        update();
      }
    } else {
      if (isLoading) {
        _isLoading = false;
        update();
      }
    }
  }

  Future<void> getLoyaltyReport({
    required String offset,
    required String? type,
    required String? dateRange,
    required String? startDate,
    required String? endDate,
    bool fromFilter = false,
  }) async {
    if (offset == '1') {
      _offsetList = [];
      _offset = 1;
      _loyalityPointsReport = null;
      update();
    }
    if (!_offsetList.contains(offset)) {
      _offsetList.add(offset);

      LoyaltyReportModel? loyaltyRepostModel = await myAccountServiceInterface
          .getLoyaltyReport(
            offset: offset,
            type: type == 'all_types_earning' ? 'all' : type,
            dateRange: dateRange,
            startDate: startDate,
            endDate: endDate,
          );
      if (loyaltyRepostModel != null) {
        if (offset == '1') {
          _loyalityPointsReport = [];
        }
        // _referralReportModel = referralRepostModel;
        _loyalityPointsReport!.addAll(loyaltyRepostModel.loyalityPoints!);
        _pageSize = loyaltyRepostModel.total;
        _isLoading = false;
        _isFiltered = fromFilter;
        update();
      }
    } else {
      if (isLoading) {
        _isLoading = false;
        update();
      }
    }
  }

  void setOffset(int offset) {
    _offset = offset;
  }

  void showBottomLoader() {
    _isLoading = true;
    update();
  }

  void setEarningType(String? type) {
    _selectedEarningType = type;
    update();
  }

  void setDateType(String? type) {
    _selectedDateType = type;
    update();
  }

  void resetEarningFilter({bool isUpdate = true}) {
    _selectedEarningType = 'all_types_earning';
    _selectedDateType = 'this_year';
    _from = null;
    _to = null;
    _isFiltered = false;
    _offset = 1;
    _selectedTransactionType = null;
    if (isUpdate) {
      update();
    }
  }

  Future<void> downloadEarningInvoice({
    required int dmId,
    String? earningType,
    required Rect sharePositionOrigin,
  }) async {
    if (_downloadLoading == true) {
      return;
    }

    _downloadLoading = true;
    update();

    try {
      final response = await myAccountServiceInterface.downloadEarningInvoice(
        dmId: dmId,
        earningType: earningType,
      );

      if (response.statusCode == 200) {
        final directory = await getApplicationDocumentsDirectory();
        final filePath = '${directory.path}/earning_invoice_$dmId.pdf';

        final Stream<List<int>>? bodyBytes = response.bodyBytes;
        if (bodyBytes == null) {
          throw const FormatException('Missing PDF response');
        }

        final List<int> pdfBytes = await bodyBytes.fold<List<int>>(
          <int>[],
          (bytes, chunk) => bytes..addAll(chunk),
        );
        if (pdfBytes.isEmpty) {
          throw const FormatException('Empty PDF response');
        }

        final file = File(filePath);
        await file.writeAsBytes(pdfBytes, flush: true);

        _setDownloadLoading(false);

        if (Platform.isIOS) {
          await SharePlus.instance.share(
            ShareParams(
              files: [XFile(filePath, mimeType: 'application/pdf')],
              fileNameOverrides: ['earning_invoice_$dmId.pdf'],
              sharePositionOrigin: sharePositionOrigin,
            ),
          );
        } else {
          final OpenResult openResult = await OpenFile.open(
            filePath,
            type: 'application/pdf',
          ).timeout(const Duration(seconds: 15));
          if (openResult.type != ResultType.done) {
            throw FileSystemException(openResult.message, filePath);
          }
        }
      } else {
        ApiChecker.checkApi(response);
      }
    } catch (_) {
      showCustomSnackBar('file_opening_failed'.tr);
    } finally {
      _setDownloadLoading(false);
    }
  }

  void _setDownloadLoading(bool value) {
    if (_downloadLoading == value) {
      return;
    }
    _downloadLoading = value;
    update();
  }

  Future<void> getWithdrawRequestList() async {
    List<WithdrawRequestModel>? withdrawRequestList =
        await myAccountServiceInterface.getWithdrawRequestList();
    if (withdrawRequestList != null) {
      _withdrawRequestList = [];
      _withdrawRequestList!.addAll(withdrawRequestList);
    }
    update();
  }

  Future<void> refreshIncomeStatements() async {
    // Capabilities must come from the resolved profile, not an assumed module.
    await Get.find<ProfileController>().getProfile();
    await Future.wait([
      getRideIncomeStatement(1),
      getDeliveryIncomeStatement(1),
    ]);
  }

  Future<void> getRideIncomeStatement(int offset) async {
    if (Get.find<ProfileController>().profileModel?.isRideOn != true) {
      return;
    }
    _isLoading = true;
    update();

    final Response response = await myAccountServiceInterface
        .getRideIncomeStatement(offset);
    if (response.statusCode == 200) {
      final TripModel page = TripModel.fromJson(response.body);
      if (offset == 1) {
        _rideIncomeStatement = page;
      } else {
        _rideIncomeStatement?.tripList?.addAll(page.tripList ?? []);
        _rideIncomeStatement?.offset = page.offset;
        _rideIncomeStatement?.totalSize = page.totalSize;
      }
    } else {
      ApiChecker.checkApi(response);
    }

    _isLoading = false;
    update();
  }

  Future<void> getDeliveryIncomeStatement(int offset) async {
    if (Get.find<ProfileController>().profileModel?.isDeliveryOn != true) {
      return;
    }
    _isLoading = true;
    update();

    final Response response = await myAccountServiceInterface
        .getDeliveryIncomeStatement(offset);
    if (response.statusCode == 200) {
      final DeliveryIncomeStatementModel page =
          DeliveryIncomeStatementModel.fromJson(response.body);
      if (offset == 1) {
        _deliveryIncomeStatementModel = page;
      } else {
        _deliveryIncomeStatementModel?.transactions?.addAll(
          page.transactions ?? [],
        );
        _deliveryIncomeStatementModel?.offset = page.offset;
        _deliveryIncomeStatementModel?.totalSize = page.totalSize;
      }
    } else {
      ApiChecker.checkApi(response);
    }

    _isLoading = false;
    update();
  }
}
