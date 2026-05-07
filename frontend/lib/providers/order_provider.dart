import 'package:flutter/material.dart';
import 'package:fixit/core/di/injection.dart';
import 'package:fixit/domain/entities/order/order_entity.dart';
import 'package:fixit/domain/usecases/order/get_orders_usecase.dart';
import 'package:fixit/domain/usecases/order/create_order_usecase.dart';
import 'package:fixit/domain/usecases/order/update_order_status_usecase.dart';
import 'package:fixit/domain/usecases/usecase.dart';
import 'package:fixit/domain/value_objects/order_id.dart';
import 'package:fixit/domain/value_objects/order_status.dart';
import 'package:fixit/domain/value_objects/client_id.dart';
import 'package:fixit/domain/value_objects/technician_id.dart';

class OrderProvider with ChangeNotifier {
  List<OrderEntity> _orders = [];
  List<OrderEntity> get orders => _orders;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _error;
  String? get error => _error;

  Future<void> loadOrders() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final useCase = getIt<GetOrdersUseCase>();
      final result = await useCase(NoParams());
      
      result.fold(
        (failure) {
          _error = failure.message;
          _orders = [];
        },
        (orders) {
          _orders = orders;
          _error = null;
        },
      );
    } catch (e) {
      _error = e.toString();
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<OrderEntity?> createOrder({
    String? equipamentoId,
    String? checklistId,
    String? clienteId,
    String? responsavelId,
    required Priority priority,
    required OrderType orderType,
    String? problemDescription,
    DateTime? dataPrevista,
    required String creatorId,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final useCase = getIt<CreateOrderUseCase>();
      final params = CreateOrderParams(
        priority: priority,
        orderType: orderType,
        problemDescription: problemDescription,
        clientId: clienteId != null ? ClientId(clienteId) : null,
        equipmentId: equipamentoId,
        checklistId: checklistId,
        scheduledDate: dataPrevista,
        technicianId: responsavelId != null ? TechnicianId(responsavelId) : null,
        creatorId: creatorId,
      );

      final result = await useCase(params);
      
      return result.fold(
        (failure) {
          _error = failure.message;
          _isLoading = false;
          notifyListeners();
          return null;
        },
        (order) async {
          await loadOrders();
          return order;
        },
      );
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  Future<void> updateOrderStatus(OrderId orderId, OrderStatus newStatus) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final useCase = getIt<UpdateOrderStatusUseCase>();
      final params = UpdateOrderStatusParams(
        orderId: orderId,
        newStatus: newStatus,
      );
      
      final result = await useCase(params);
      
      result.fold(
        (failure) {
          _error = failure.message;
        },
        (_) async {
          await loadOrders();
        },
      );
    } catch (e) {
      _error = e.toString();
    }
    _isLoading = false;
    notifyListeners();
  }

  List<OrderEntity> getOrdersByStatus(OrderStatus status) {
    return _orders.where((o) => o.status == status).toList();
  }

  OrderEntity? getOrderById(String id) {
    try {
      return _orders.firstWhere((o) => o.id.value == id);
    } catch (_) {
      return null;
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  void reset() {
    _orders = [];
    _isLoading = false;
    _error = null;
    notifyListeners();
  }

  int get totalOrders => _orders.length;

  int countByStatus(OrderStatus status) {
    return _orders.where((o) => o.status == status).length;
  }
}