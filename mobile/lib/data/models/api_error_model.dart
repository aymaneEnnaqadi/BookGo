/// Common error body, see `docs/API-CONTRACTS.md` section 1.
class ApiErrorModel {
  const ApiErrorModel({
    required this.code,
    required this.message,
    required this.fieldErrors,
  });

  final String code;
  final String message;
  final Map<String, String> fieldErrors;

  /// Returns null when [body] is not the agreed error format.
  static ApiErrorModel? tryParse(Object? body) {
    if (body case {'code': String code, 'message': String message}) {
      final rawFields = body['fieldErrors'];
      return ApiErrorModel(
        code: code,
        message: message,
        fieldErrors: {
          if (rawFields is List)
            for (final item in rawFields)
              if (item case {'field': String field, 'message': String text})
                field: text,
        },
      );
    }
    return null;
  }
}
