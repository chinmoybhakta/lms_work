/// Domain-safe failure returned to feature controllers or UI.
class ApiError implements Exception {
  final int status;
  final String code, message, requestId;
  final int? retryAfter;
  const ApiError(this.status, this.code, this.message,
      {this.requestId = '', this.retryAfter});

  bool get transient => status == 0 || status == 429 || status >= 500;
  @override
  String toString() => message;
}
