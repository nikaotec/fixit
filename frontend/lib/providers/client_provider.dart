import 'package:flutter/material.dart';
import 'package:fixit/core/di/injection.dart';
import 'package:fixit/domain/entities/client/client_entity.dart';
import 'package:fixit/domain/usecases/client/get_clients_usecase.dart';
import 'package:fixit/domain/value_objects/client_type.dart';

class ClientProvider with ChangeNotifier {
  List<ClientEntity> _clients = [];
  List<ClientEntity> get clients => _clients;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _error;
  String? get error => _error;

  Future<void> loadClients({bool activeOnly = true}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final useCase = getIt<GetClientsUseCase>();
      final params = GetClientsParams(activeOnly: activeOnly);
      final result = await useCase(params);
      
      result.fold(
        (failure) {
          _error = failure.message;
          _clients = [];
        },
        (clients) {
          _clients = clients;
          _error = null;
        },
      );
    } catch (e) {
      _error = e.toString();
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> searchClients(String query) async {
    if (query.isEmpty) {
      await loadClients();
      return;
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final useCase = getIt<GetClientsUseCase>();
      final params = GetClientsParams(
        searchQuery: query,
        activeOnly: true,
      );
      final result = await useCase(params);
      
      result.fold(
        (failure) {
          _error = failure.message;
          _clients = [];
        },
        (clients) {
          _clients = clients;
        },
      );
    } catch (e) {
      _error = e.toString();
    }
    _isLoading = false;
    notifyListeners();
  }

  List<ClientEntity> getClientsByType(ClientType type) {
    return _clients.where((c) => c.type == type).toList();
  }

  ClientEntity? getClientById(String id) {
    try {
      return _clients.firstWhere((c) => c.id.value == id);
    } catch (_) {
      return null;
    }
  }

  int get totalClients => _clients.length;

  int countByType(ClientType type) {
    return _clients.where((c) => c.type == type).length;
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  void reset() {
    _clients = [];
    _isLoading = false;
    _error = null;
    notifyListeners();
  }
}