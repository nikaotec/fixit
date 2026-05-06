import 'package:flutter/material.dart';
import 'package:fixit/services/firestore_order_service.dart';
import 'package:fixit/models/order.dart' as models;

/// Provider for Order state management.
/// Currently uses legacy FirestoreOrderService for backward compatibility.
/// Can be extended to use use cases once domain layer is stable.
class OrderProvider with ChangeNotifier {
  List<models.Order> _orders = [];
  List<models.Order> get orders => _orders;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _error;
  String? get error => _error;

  /// Load all orders
  Future<void> loadOrders() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _orders = await FirestoreOrderService.getAll();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Create new order (legacy compatible)
  Future<models.Order?> createOrder({
    String? equipamentoId,
    String? checklistId,
    String? clienteId,
    String? responsavelId,
    required String prioridade,
    required String orderType,
    String? problemDescription,
    String? equipmentBrand,
    String? equipmentModel,
    DateTime? dataPrevista,
    Map<String, dynamic>? equipamentoData,
    Map<String, dynamic>? checklistData,
    Map<String, dynamic>? clienteData,
    Map<String, dynamic>? responsavelData,
  }) async {
    try {
      _isLoading = true;
      notifyListeners();

      final order = await FirestoreOrderService.create(
        equipamentoId: equipamentoId,
        checklistId: checklistId,
        clienteId: clienteId,
        responsavelId: responsavelId,
        prioridade: prioridade,
        orderType: orderType,
        problemDescription: problemDescription,
        equipmentBrand: equipmentBrand,
        equipmentModel: equipmentModel,
        dataPrevista: dataPrevista,
        equipamentoData: equipamentoData,
        checklistData: checklistData,
        clienteData: clienteData,
        responsavelData: responsavelData,
      );

      await loadOrders();
      return order;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  /// Filter orders by status
  List<models.Order> getOrdersByStatus(String status) {
    return _orders.where((o) => o.status == status).toList();
  }

  /// Get order by ID
  models.Order? getOrderById(String id) {
    try {
      return _orders.firstWhere((o) => o.id == id);
    } catch (_) {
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
    _orders = [];
    _isLoading = false;
    _error = null;
    notifyListeners();
  }
}