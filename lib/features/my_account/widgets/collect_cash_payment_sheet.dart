import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_delivery/features/my_account/domain/models/collect_cash_payment.dart';
import 'package:sixam_mart_delivery/util/app_constants.dart';

typedef CashPaymentContentBuilder =
    Widget Function(
      BuildContext context,
      Future<void> Function(Uri) onMainFrameNavigation,
    );

/// Lives in the payment-method modal itself: no browser window, payment route,
/// success route, or global navigator operations are involved.
class CollectCashPaymentSheet extends StatefulWidget {
  final CollectCashPayment payment;
  final Future<CollectCashPaymentStatus> Function(CollectCashPayment) verify;
  final Future<CollectCashPaymentStatus> Function(CollectCashPayment) cancel;
  final Future<void> Function() refreshAccount;
  final CashPaymentContentBuilder? contentBuilder;
  final Duration pollDelay;
  final bool statusOnly;
  final bool showWebContent;
  final void Function(CollectCashPayment, CollectCashPaymentState)? onTerminal;

  const CollectCashPaymentSheet({
    super.key,
    required this.payment,
    required this.verify,
    required this.cancel,
    required this.refreshAccount,
    this.contentBuilder,
    this.pollDelay = const Duration(seconds: 1),
    this.statusOnly = false,
    this.showWebContent = true,
    this.onTerminal,
  });

  @override
  State<CollectCashPaymentSheet> createState() =>
      _CollectCashPaymentSheetState();
}

class _CollectCashPaymentSheetState extends State<CollectCashPaymentSheet>
    with WidgetsBindingObserver {
  final _policy = CollectCashNavigationPolicy(Uri.parse(AppConstants.baseUrl));
  InAppWebViewController? _webView;
  bool _verifying = false;
  bool _closed = false;
  bool _showPending = false;
  bool _loadError = false;
  bool _cancelling = false;
  bool _cancelError = false;
  int _progress = 0;
  CollectCashPaymentState? _terminal;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.statusOnly) {
      _showPending = true;
      _progress = 100;
    }
  }

  @override
  void dispose() {
    _closed = true;
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_closed && _terminal == null) {
      unawaited(_verify());
    }
  }

  Future<void> _navigation(Uri uri) async {
    if (_closed || _terminal != null || _policy.callback(uri) == null) return;
    await _verify(attempts: 4);
  }

  Future<void> _verify({int attempts = 1}) async {
    // onLoadStart/onLoadStop/override/popup callbacks can race. A single
    // verification owns settlement handling and account refresh.
    if (!mounted || _closed || _cancelling || _verifying || _terminal != null) {
      return;
    }
    setState(() {
      _verifying = true;
      _showPending = false;
      _cancelError = false;
    });
    var status = CollectCashPaymentState.pending;
    try {
      for (var attempt = 0; attempt < attempts; attempt++) {
        final result = await widget.verify(widget.payment);
        if (!mounted || _closed || _cancelling) return;
        if (result.paymentId == widget.payment.paymentId) status = result.state;
        if (status != CollectCashPaymentState.pending) break;
        if (attempt + 1 < attempts) {
          await Future<void>.delayed(widget.pollDelay);
        }
        if (!mounted || _closed) return;
      }
      if (status != CollectCashPaymentState.pending) {
        widget.onTerminal?.call(widget.payment, status);
      }
      if (status == CollectCashPaymentState.success) {
        // Refresh errors must not turn a confirmed transfer into a retry of
        // the payment creation call. It remains paid; refresh can retry later.
        try {
          await widget.refreshAccount();
        } catch (_) {
          /* read-only retry later */
        }
        if (!mounted || _closed) return;
      }
    } catch (_) {
      status = CollectCashPaymentState.pending;
    } finally {
      if (mounted && !_closed && !_cancelling) {
        setState(() {
          _verifying = false;
          _showPending = status == CollectCashPaymentState.pending;
          if (status != CollectCashPaymentState.pending) _terminal = status;
        });
      }
    }
  }

  Future<void> _close() async {
    if (_closed || _cancelling || !mounted) return;
    final route = ModalRoute.of(context);
    if (route?.isCurrent != true) return;
    var status = _terminal;
    if (status == null) {
      setState(() {
        _cancelling = true;
        _cancelError = false;
      });
      try {
        final result = await widget.cancel(widget.payment);
        if (!mounted || _closed) return;
        status = result.paymentId == widget.payment.paymentId
            ? result.state
            : CollectCashPaymentState.pending;
      } catch (_) {
        status = CollectCashPaymentState.pending;
      }
      if (!mounted || _closed) return;
      if (status == CollectCashPaymentState.pending) {
        setState(() {
          _cancelling = false;
          _verifying = false;
          _showPending = true;
          _cancelError = true;
        });
        return;
      }
      widget.onTerminal?.call(widget.payment, status);
      if (status == CollectCashPaymentState.success) {
        try {
          await widget.refreshAccount();
        } catch (_) {
          // The transfer stays paid even if a read-only account refresh fails.
        }
      }
    }
    if (!mounted || _closed) return;
    setState(() => _closed = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && route?.isCurrent == true) {
        Navigator.of(context).pop(status);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool success = _terminal == CollectCashPaymentState.success;
    return PopScope<Object?>(
      canPop: _closed,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_close());
      },
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.8,
          child: Column(
            children: [
              Row(
                children: [
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      'payment'.tr,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    key: const Key('cash-payment-close'),
                    tooltip: 'cancel_payment'.tr,
                    onPressed: _cancelling ? null : _close,
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              if (_cancelling ||
                  _verifying ||
                  (_progress < 100 && _terminal == null && !_loadError))
                const LinearProgressIndicator(),
              if (_verifying) Text('cash_payment_verifying'.tr),
              if (_cancelling) Text('cash_payment_cancelling'.tr),
              if (_cancelError)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'cash_payment_cancel_retry'.tr,
                    key: const Key('cash-payment-cancel-error'),
                    textAlign: TextAlign.center,
                  ),
                ),
              if (_terminal != null)
                Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            success ? Icons.check_circle : Icons.error_outline,
                            size: 64,
                            color: success ? Colors.green : Colors.red,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            (success
                                    ? 'your_payment_is_successfully_completed'
                                    : 'your_payment_is_not_done')
                                .tr,
                            key: const Key('cash-payment-result'),
                            textAlign: TextAlign.center,
                          ),
                          TextButton(onPressed: _close, child: Text('okay'.tr)),
                        ],
                      ),
                    ),
                  ),
                ),
              if (_terminal == null) ...[
                if (_showPending || _loadError)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'cash_payment_status_pending'.tr,
                      key: const Key('cash-payment-pending'),
                      textAlign: TextAlign.center,
                    ),
                  ),
                if (_showPending || _loadError)
                  TextButton(
                    key: const Key('cash-payment-verify'),
                    onPressed: _verifying || _cancelling
                        ? null
                        : () => _verify(attempts: 4),
                    child: Text('try_again'.tr),
                  ),
                // Mount the native platform view only after the sheet reveal.
                // The Flutter panel and close/verification ownership stay mounted.
                if (!widget.statusOnly && widget.showWebContent)
                  Expanded(
                    child:
                        widget.contentBuilder?.call(context, _navigation) ??
                        InAppWebView(
                          initialUrlRequest: URLRequest(
                            url: WebUri(widget.payment.redirectUri.toString()),
                          ),
                          initialSettings: InAppWebViewSettings(
                            useShouldOverrideUrlLoading: true,
                            javaScriptEnabled: true,
                            supportMultipleWindows: true,
                            javaScriptCanOpenWindowsAutomatically: false,
                            mixedContentMode:
                                MixedContentMode.MIXED_CONTENT_NEVER_ALLOW,
                            allowFileAccess: false,
                            allowContentAccess: false,
                          ),
                          onWebViewCreated: (controller) =>
                              _webView = controller,
                          shouldOverrideUrlLoading: (controller, action) async {
                            final uri = action.request.url;
                            if (uri == null || !_policy.allowsInline(uri)) {
                              return NavigationActionPolicy.CANCEL;
                            }
                            if (action.isForMainFrame != false &&
                                _policy.callback(uri) != null) {
                              unawaited(_navigation(uri));
                              return NavigationActionPolicy.CANCEL;
                            }
                            return NavigationActionPolicy.ALLOW;
                          },
                          onLoadStart: (controller, uri) {
                            if (uri != null) unawaited(_navigation(uri));
                          },
                          onLoadStop: (controller, uri) {
                            if (uri != null) unawaited(_navigation(uri));
                          },
                          onProgressChanged: (controller, progress) {
                            if (mounted && !_closed) {
                              setState(() => _progress = progress);
                            }
                          },
                          onReceivedError: (controller, request, error) {
                            if (request.isForMainFrame == true &&
                                mounted &&
                                !_closed) {
                              setState(() => _loadError = true);
                            }
                          },
                          onCreateWindow: (controller, action) async {
                            // Keep HTTPS 3DS/ACS popups in our owned WebView, not an
                            // unmanaged browser. Reject unknown/custom intent schemes.
                            final uri = action.request.url;
                            if (uri != null && _policy.allowsInline(uri)) {
                              if (_policy.callback(uri) != null) {
                                unawaited(_navigation(uri));
                              } else {
                                await _webView?.loadUrl(
                                  urlRequest: URLRequest(url: uri),
                                );
                              }
                            }
                            return false;
                          },
                        ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
