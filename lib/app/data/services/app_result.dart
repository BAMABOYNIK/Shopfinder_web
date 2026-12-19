class AppResult<T> {
  final bool success;
  final T? data;
  final String? message;

  AppResult({required this.success, this.data, this.message});

  factory AppResult.success(T data) => AppResult(success: true, data: data);

  factory AppResult.error(String message) =>
      AppResult(success: false, message: message);
}
