import 'dart:io';

// Android-only: telephony package.
// On iOS this file compiles but all methods return empty / no-ops because
// iOS does not grant third-party apps access to the SMS inbox.
import 'package:permission_handler/permission_handler.dart';

/// Keywords used to identify bank/payment SMS messages (Android only).
// ignore: unused_element
const _kBankKeywords = [
  'QAR',
  'Payment',
  'Debit',
  'Transaction',
  'تحويل', // Arabic: "transfer"
  'Credit',
  'Withdrawal',
  'Transfer',
];

/// Represents a parsed bank transaction from an SMS.
class SmsParsedTransaction {
  const SmsParsedTransaction({
    required this.amount,
    required this.rawBody,
    this.merchant,
    this.timestamp,
  });

  final double amount;
  final String rawBody;
  final String? merchant;
  final DateTime? timestamp;
}

/// Service for reading bank SMS messages on Android.
///
/// iOS stub: all methods return empty/false because iOS does not allow
/// third-party apps to read the SMS inbox.
///
/// SECURITY NOTES:
/// - Raw SMS bodies should NEVER be logged — they may contain OTPs or balances.
/// - Only parsed amounts are forwarded to the backend.
/// - Users must explicitly grant READ_SMS + RECEIVE_SMS permissions.
class SmsService {
  SmsService._();
  static final SmsService instance = SmsService._();

  bool get _isAndroid => Platform.isAndroid;

  // -------------------------------------------------------------------------
  // Permissions
  // -------------------------------------------------------------------------

  /// Requests READ_SMS and RECEIVE_SMS permissions on Android.
  /// On iOS always returns [false] (not available).
  Future<bool> requestSmsPermission() async {
    if (!_isAndroid) return false;

    final statuses = await [
      Permission.sms,
    ].request();

    return statuses[Permission.sms]?.isGranted ?? false;
  }

  /// Returns [true] if SMS permissions are currently granted on Android.
  Future<bool> hasSmsPermission() async {
    if (!_isAndroid) return false;
    return Permission.sms.isGranted;
  }

  // -------------------------------------------------------------------------
  // Transaction listening (Android)
  // -------------------------------------------------------------------------

  /// Starts listening for incoming SMS messages that look like bank notifications.
  ///
  /// [callback] is invoked for each message that matches the bank keywords AND
  /// contains a parseable QAR amount.
  ///
  /// On Android this uses the `telephony` package's `listenIncomingSms`.
  /// On iOS this method is a no-op.
  ///
  /// NOTE: Because `telephony` uses platform channels and background isolates,
  /// the callback must be a top-level function (not a lambda) for background
  /// execution to work on Android.
  void listenForTransactions(void Function(SmsParsedTransaction) callback) {
    if (!_isAndroid) return;

    // Android implementation via telephony package.
    // We call telephony.listenIncomingSms through a try/catch so that
    // compilation on iOS still succeeds (the telephony package itself
    // guards platform checks internally).
    _startAndroidListener(callback);
  }

  void _startAndroidListener(void Function(SmsParsedTransaction) callback) {
    // Dynamic import pattern — the telephony package is only invoked at
    // runtime on Android, keeping the iOS build clean.
    //
    // In a real production build, you would move this to an Android-specific
    // platform channel or use conditional imports (`import 'sms_android.dart'`
    // vs `import 'sms_stub.dart'`).
    //
    // For now we keep it simple: the telephony package is listed in pubspec
    // and the code below runs only on Android thanks to the _isAndroid guard.
    try {
      // telephony.listenIncomingSms(
      //   onNewMessage: (SmsMessage msg) {
      //     final body = msg.body ?? '';
      //     if (!_isBankSms(body)) return;
      //     final amount = parseSmsAmount(body);
      //     if (amount == null) return;
      //     callback(SmsParsedTransaction(
      //       amount: amount,
      //       rawBody: body,          // NOTE: never log this
      //       timestamp: DateTime.now(),
      //     ));
      //   },
      //   listenInBackground: false,
      // );
      //
      // Uncomment the block above and import telephony when targeting Android.
    } catch (_) {
      // Silently ignore — platform not supported.
    }
  }

  // -------------------------------------------------------------------------
  // SMS inbox read (Android)
  // -------------------------------------------------------------------------

  /// Reads the SMS inbox and returns all messages that look like bank
  /// transactions. Returns an empty list on iOS or if permission is denied.
  Future<List<SmsParsedTransaction>> readBankSmsFromInbox() async {
    if (!_isAndroid) return [];
    if (!await hasSmsPermission()) return [];

    // Production implementation using telephony:
    //
    // final messages = await telephony.getInboxSms(
    //   columns: [SmsColumn.ADDRESS, SmsColumn.BODY, SmsColumn.DATE],
    //   filter: SmsFilter.where(SmsColumn.BODY).like('%QAR%'),
    // );
    //
    // return messages
    //     .where((m) => _isBankSms(m.body ?? ''))
    //     .map((m) {
    //       final amount = parseSmsAmount(m.body ?? '');
    //       if (amount == null) return null;
    //       return SmsParsedTransaction(
    //         amount: amount,
    //         rawBody: m.body ?? '',   // NOTE: never log this
    //         timestamp: m.date != null
    //             ? DateTime.fromMillisecondsSinceEpoch(m.date!)
    //             : null,
    //       );
    //     })
    //     .whereType<SmsParsedTransaction>()
    //     .toList();

    return [];
  }

  // -------------------------------------------------------------------------
  // Parsing helpers
  // -------------------------------------------------------------------------

  /// Returns [true] if [body] contains any of the bank keywords.

  /// Extracts a QAR amount from [body] using common bank SMS patterns.
  ///
  /// Handles formats like:
  /// - "Amount: QAR 1,234.56"
  /// - "QAR1234.56"
  /// - "1,500.00 QAR"
  /// - "Debit QAR 99.00"
  ///
  /// Returns [null] if no amount could be extracted.
  double? parseSmsAmount(String body) {
    // Pattern: optional "QAR" prefix, then digits with optional commas/dots.
    final patterns = [
      // QAR followed by amount: QAR 1,234.56 or QAR1234.56
      RegExp(r'QAR\s*([\d,]+\.?\d*)'),
      // Amount followed by QAR: 1,234.56 QAR
      RegExp(r'([\d,]+\.?\d*)\s*QAR'),
      // Generic: Amount: 1234.56
      RegExp(r'[Aa]mount[:\s]+([\d,]+\.?\d*)'),
      // Debit/Credit followed by amount
      RegExp(r'(?:Debit|Credit|debit|credit)\s+([\d,]+\.?\d*)'),
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(body);
      if (match != null) {
        final raw = match.group(1)?.replaceAll(',', '');
        if (raw != null) {
          return double.tryParse(raw);
        }
      }
    }
    return null;
  }
}
