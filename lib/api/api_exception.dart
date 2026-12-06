import 'dart:convert';

import '../i18n.dart';
/// A transport or HTTP failure with a message that is safe to show in the UI.
class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.statusCode,
    this.fieldErrors = const <String, String>{},
  });

  final String message;
  final int? statusCode;
  final Map<String, String> fieldErrors;

  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isValidation => statusCode == 422 || fieldErrors.isNotEmpty;

  @override
  String toString() => message;

  /// FastAPI errors are usually `{"detail":"..."}`; validation errors are a
  /// list of `{loc, msg}` objects. Both become a readable sentence.
  factory ApiException.fromBody(int statusCode, String body) {
    String message = 'The server returned an error ($statusCode).';
    final Map<String, String> fields = <String, String>{};
    bool hasDetail = false;

    if (body.trim().isNotEmpty) {
      try {
        final Object? decoded = jsonDecode(body);
        if (decoded is Map && decoded['detail'] != null) {
          final Object? detail = decoded['detail'];
          if (detail is String) {
            message = detail;
            hasDetail = true;
          } else if (detail is List) {
            final List<String> parts = <String>[];
            for (final Object? item in detail) {
              if (item is Map) {
                final String field = _fieldName(item['loc']);
                final String msg = (item['msg'] ?? tr('Invalid value')).toString();
                parts.add(field.isEmpty ? msg : tr('$field: $msg'));
                if (field.isNotEmpty) {
                  fields[field] = msg;
                }
              }
            }
            if (parts.isNotEmpty) {
              message = parts.join(' ');
              hasDetail = true;
            }
          }
        } else if (decoded is Map && decoded['message'] != null) {
          message = decoded['message'].toString();
          hasDetail = true;
        }
      } catch (_) {
        // Keep the generic status message when the body is not JSON.
      }
    }

    if (statusCode == 401 && !hasDetail) {
      message = 'Your session is not valid. Sign in again.';
    } else if (statusCode == 403 && !hasDetail) {
      message = 'Your role does not allow this action.';
    }

    return ApiException(message, statusCode: statusCode, fieldErrors: fields);
  }

  static String _fieldName(Object? loc) {
    if (loc is List && loc.isNotEmpty) {
      return loc.last.toString().replaceAll('body.', '');
    }
    return '';
  }
}