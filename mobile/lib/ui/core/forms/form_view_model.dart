import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

import '../../../domain/models/app_exception.dart';

/// What a form shows besides the text typed by the user.
@immutable
class FormStatus {
  const FormStatus({
    this.isSending = false,
    this.message,
    this.errorCode,
    this.fieldErrors = const {},
  });

  factory FormStatus.failed(AppException error) {
    final fieldErrors = {
      ...error.fieldErrors,
      if (error.code == emailAlreadyExists) 'email': error.message,
    };
    return FormStatus(
      message: fieldErrors.isEmpty ? error.message : null,
      errorCode: error.code,
      fieldErrors: fieldErrors,
    );
  }

  static const emailAlreadyExists = 'EMAIL_ALREADY_EXISTS';

  final bool isSending;

  /// Error of the whole form, shown above the button.
  final String? message;

  /// Code sent by the server, see `docs/API-CONTRACTS.md` section 6.
  final String? errorCode;

  /// Field name to error, shown under the field.
  final Map<String, String> fieldErrors;
}

/// Checks, sends and reports the errors of a form.
abstract class FormViewModel extends Notifier<FormStatus> {
  @override
  FormStatus build() => const FormStatus();

  /// Called when the user corrects [field].
  void clearError(String field) {
    if (state.isSending || !state.fieldErrors.containsKey(field)) return;
    state = FormStatus(
      message: state.message,
      fieldErrors: {...state.fieldErrors}..remove(field),
    );
  }

  /// Runs [send] when no field has an error. Returns whether it succeeded.
  @protected
  Future<bool> submit({
    required Map<String, String?> errors,
    required Future<void> Function() send,
  }) async {
    if (state.isSending) return false;
    final fieldErrors = {
      for (final MapEntry(:key, :value) in errors.entries) key: ?value,
    };
    if (fieldErrors.isNotEmpty) {
      state = FormStatus(fieldErrors: fieldErrors);
      return false;
    }
    state = const FormStatus(isSending: true);
    try {
      await send();
      if (ref.mounted) state = const FormStatus();
      return true;
    } on AppException catch (error) {
      if (ref.mounted) state = FormStatus.failed(error);
      return false;
    }
  }

  /// Runs [action], then waits until the screen behind the form is loaded
  /// again, given by [screen]. An old button never comes back for a moment.
  @protected
  Future<void> thenReload(
    Future<void> Function() action, {
    required ProviderListenable<Future<Object?>> screen,
  }) async {
    try {
      await action();
    } finally {
      // The user can leave the screen before the end.
      if (ref.mounted) {
        try {
          await ref.read(screen);
        } on Exception {
          // The screen shows its own error.
        }
      }
    }
  }
}
