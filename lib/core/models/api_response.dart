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
      payload:
          json['payload'] != null && fromJsonT != null ? fromJsonT(json['payload']) : null,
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

  factory PageableResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) fromJsonT,
  ) {
    return PageableResponse(
      content: (json['content'] as List? ?? [])
          .map((e) => fromJsonT(e as Map<String, dynamic>))
          .toList(),
      totalPages: json['totalPages'] ?? 1,
      totalElements: json['totalElements'] ?? 0,
      pageNumber: json['pageNumber'] ?? 0,
    );
  }
}
