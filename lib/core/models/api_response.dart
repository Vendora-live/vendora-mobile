class ApiResponse<T> {
  final int status;
  final T? payload;
  final String? errorMessage;
  final String? message;

  ApiResponse({
    required this.status,
    this.payload,
    this.errorMessage,
    this.message,
  });

  bool get isSuccess => status == 200;

  factory ApiResponse.fromJson(
    Map<String, dynamic> json,
    T Function(dynamic)? fromJsonT,
  ) {
    return ApiResponse(
      status: json['status'] ?? 500,
      payload: json['payload'] != null && fromJsonT != null
          ? fromJsonT(json['payload'])
          : null,
      errorMessage: json['errorMessage'],
      message: json['message'],
    );
  }
}

class PageableResponse<T> {
  final List<T> content;
  final int totalPages;
  final int totalElements;
  final int pageNumber;

  PageableResponse({
    required this.content,
    required this.totalPages,
    required this.totalElements,
    required this.pageNumber,
  });

  /// Backend RestPageableEntity: {content, pageNumber, pageSize, totalElement}
  /// (singular, no totalPages), so totalPages is derived here.
  factory PageableResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) fromJsonT,
  ) {
    final content = (json['content'] as List? ?? [])
        .map((e) => fromJsonT(e as Map<String, dynamic>))
        .toList();
    final total = (json['totalElement'] as num?)?.toInt() ?? content.length;
    final size = (json['pageSize'] as num?)?.toInt() ?? 0;
    return PageableResponse(
      content: content,
      totalPages: size > 0 ? (total + size - 1) ~/ size : (total > 0 ? 1 : 0),
      totalElements: total,
      pageNumber: (json['pageNumber'] as num?)?.toInt() ?? 0,
    );
  }
}
