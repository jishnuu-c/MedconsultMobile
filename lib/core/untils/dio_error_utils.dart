import 'package:dio/dio.dart';

/// Extracts a human-readable message from any error.
///
/// DioException's default toString() ("This exception was thrown because
/// the response has a status code of 400...") never contains the backend's
/// actual validation message - it's just Dio explaining what an HTTP status
/// code means. The real reason (e.g. "doctorCode already exists",
/// "speciality is required") lives in `error.response.data`, which this
/// unwraps instead.
String extractErrorMessage(Object error) {
  if (error is DioException) {
    final data = error.response?.data;
    if (data is Map) {
      final msg = data['message'] ?? data['error'] ?? data['detail'];
      if (msg != null && msg.toString().trim().isNotEmpty) {
        return msg.toString();
      }
      if (data.isNotEmpty) return data.toString();
    }
    if (data is String && data.trim().isNotEmpty) {
      return data;
    }
    // No response body at all (e.g. timeout, no connection) - fall back to
    // Dio's own short message rather than the full generic explanation.
    return error.message ?? 'Something went wrong. Please try again.';
  }
  return error.toString();
}
