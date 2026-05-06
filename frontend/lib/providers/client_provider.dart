import 'package:flutter/material.dart';
import 'package:fixit/services/firestore_client_service.dart';
import 'package:fixit/models/order.dart' as models;

/// Provider for Client state management.
/// Uses legacy FirestoreClientService for backward compatibility.
class ClientProvider with ChangeNotifier {
  List<models.Cliente> _clients = [];
  List<models.Cliente> get clients => _clients;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _error;
  String? get error => _error;

  /// Load clients
  Future<void> loadClients({
    bool activeOnly = true,
    String? searchQuery,
    String? type,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _clients = await FirestoreClientService.getAll(
        apenasAtivos: activeOnly,
        nome: searchQuery,
        tipo: type,
      );
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Get clients by type
  List<models.Cliente> getClientsByType(String type) {
    return _clients.where((c) => c.tipo == type).toList();
  }

  /// Search clients by name
  List<models.Cliente> searchClients(String query) {
    if (query.isEmpty) return _clients;
    final lower = query.toLowerCase();
    return _clients.where((c) => c.nome.toLowerCase().contains(lower)).toList();
  }

  /// Get client by ID
  models.Cliente? getClientById(String id) {
    try {
      return _clients.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
    }
  }

  /// Create client
  Future<models.Cliente?> createClient({
    required String tipo,
    required String nome,
    required String documento,
    String? email,
    String? telefone,
    String? cep,
    String? rua,
    String? numero,
    String? bairro,
    String? cidade,
    String? estado,
    String? complemento,
    String? nomeContato,
    String? cargoContato,
    String? notasInternas,
    double? latitude,
    double? longitude,
  }) async {
    try {
      _isLoading = true;
      notifyListeners();

      final client = await FirestoreClientService.create(
        tipo: tipo,
        nome: nome,
        documento: documento,
        email: email,
        telefone: telefone,
        cep: cep,
        rua: rua,
        numero: numero,
        bairro: bairro,
        cidade: cidade,
        estado: estado,
        complemento: complemento,
        nomeContato: nomeContato,
        cargoContato: cargoContato,
        notasInternas: notasInternas,
        latitude: latitude,
        longitude: longitude,
      );

      await loadClients();
      return client;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  /// Update client
  Future<models.Cliente?> updateClient({
    required String id,
    required String tipo,
    required String nome,
    required String documento,
    String? email,
    String? telefone,
    String? cep,
    String? rua,
    String? numero,
    String? bairro,
    String? cidade,
    String? estado,
    String? complemento,
    String? nomeContato,
    String? cargoContato,
    String? notasInternas,
    double? latitude,
    double? longitude,
  }) async {
    try {
      _isLoading = true;
      notifyListeners();

      final client = await FirestoreClientService.update(
        id: id,
        tipo: tipo,
        nome: nome,
        documento: documento,
        email: email,
        telefone: telefone,
        cep: cep,
        rua: rua,
        numero: numero,
        bairro: bairro,
        cidade: cidade,
        estado: estado,
        complemento: complemento,
        nomeContato: nomeContato,
        cargoContato: cargoContato,
        notasInternas: notasInternas,
        latitude: latitude,
        longitude: longitude,
      );

      await loadClients();
      return client;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  /// Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }

  /// Reset state
  void reset() {
    _clients = [];
    _isLoading = false;
    _error = null;
    notifyListeners();
  }
}