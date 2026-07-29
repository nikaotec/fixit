import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fixit/core/error/failures.dart';

class ExceptionMapper {
  static Failure toFailure(Object error, {String? context}) {
    return switch (error) {
      FirebaseAuthException() => _mapAuthError(error),
      FirebaseException() => _mapFirestoreError(error),
      _ => _mapGenericError(error, context),
    };
  }

  static Failure _mapAuthError(FirebaseAuthException error) {
    final code = error.code;
    if (code == 'user-not-found' ||
        code == 'wrong-password' ||
        code == 'invalid-credential') {
      return NotFoundFailure(error.message ?? 'Usuário não encontrado');
    }
    if (code == 'permission-denied' || code == 'unauthenticated') {
      return const UnauthorizedFailure();
    }
    return UnexpectedFailure(error.message ?? 'Erro de autenticação');
  }

  static Failure _mapFirestoreError(FirebaseException error) {
    final code = error.code;
    if (code == 'not-found') {
      return NotFoundFailure(error.message ?? 'Documento não encontrado');
    }
    if (code == 'permission-denied') {
      return const PermissionFailure();
    }
    if (code == 'network-error' || code == 'failed-precondition') {
      return const NetworkFailure();
    }
    if (code == 'invalid-argument' || code == 'data-loss') {
      return ValidationFailure(error.message ?? 'Dados inválidos');
    }
    return FirestoreFailure(error.message ?? 'Erro no banco de dados');
  }

  static Failure _mapGenericError(Object error, String? context) {
    final message = error is Exception ? error.toString() : 'Erro desconhecido';
    return switch (error) {
      ArgumentError() => ValidationFailure(message),
      FormatException() => ValidationFailure(message),
      UnimplementedError() => const ServiceUnavailableFailure(),
      StateError() => ValidationFailure(message),
      _ => UnexpectedFailure(context != null ? '$context: $message' : message),
    };
  }
}