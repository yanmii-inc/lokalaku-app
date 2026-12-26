import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Enables diagnostic error logs on mobile and web in non-production builds,
/// or in release builds when `--dart-define=LOKALAKU_DEBUG_LOGS=true` is set.
const bool kErrorLogsEnabled = !kReleaseMode || bool.fromEnvironment('LOKALAKU_DEBUG_LOGS');

final RegExp _sensitiveQueryParam = RegExp(
  r'([?&](?:token|access_token|refresh_token|X-Amz-[^=&\s]+)=)[^&\s]+',
  caseSensitive: false,
);

String _redactSensitiveParams(String message) =>
    message.replaceAllMapped(_sensitiveQueryParam, (m) => '${m[1]}<redacted>');

void logNonProdError(
  String context,
  Object error, {
  StackTrace? stackTrace,
  bool enabled = kErrorLogsEnabled,
}) {
  if (!enabled) return;
  final sanitized = _redactSensitiveParams('$error');
  debugPrint('[owner-app] $context: $sanitized');
  if (stackTrace != null) {
    debugPrintStack(stackTrace: stackTrace, label: '[owner-app] $context');
  }
}

/// Logs failures from Riverpod providers, including screens that display a
/// generic error state and discard the underlying exception.
final class ErrorLogProviderObserver extends ProviderObserver {
  const ErrorLogProviderObserver({this.enabled = kErrorLogsEnabled});

  final bool enabled;

  @override
  void providerDidFail(
    ProviderBase<Object?> provider,
    Object error,
    StackTrace stackTrace,
    ProviderContainer container,
  ) {
    final label = provider.name ?? provider.runtimeType.toString();
    logNonProdError('provider $label failed', error, stackTrace: stackTrace, enabled: enabled);
  }
}
