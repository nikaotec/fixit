import 'dart:async';
import 'package:flutter/material.dart';
import '../../domain/repositories/schedule_repository.dart';
import '../../data/repositories/firestore_schedule_repository.dart';
import '../../domain/entities/technician_availability.dart';
import '../../domain/entities/schedule_block.dart';
import '../../domain/entities/schedule_slot.dart';
import '../../domain/usecases/schedule_slot_calculator.dart';
import '../../models/order.dart';

class ScheduleProvider with ChangeNotifier {
  final ScheduleRepository _repository;

  DateTime _selectedDate = DateTime.now();
  TechnicianAvailability _availability = const TechnicianAvailability(userId: '');
  List<ScheduleBlock> _blocks = [];
  List<Order> _assignedOrders = [];
  List<Order> _companyOrders = [];
  bool _isLoading = false;
  String? _error;
  StreamSubscription? _ordersSubscription;
  StreamSubscription? _companyOrdersSubscription;

  ScheduleProvider({ScheduleRepository? repository})
      : _repository = repository ?? FirestoreScheduleRepository();

  DateTime get selectedDate => _selectedDate;
  TechnicianAvailability get availability => _availability;
  List<ScheduleBlock> get blocks => _blocks;
  List<Order> get assignedOrders => _assignedOrders;
  List<Order> get companyOrders => _companyOrders;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Calcula a timeline de slots de horários do dia selecionado
  List<ScheduleSlot> get dailySlots => ScheduleSlotCalculator.calculateDailySlots(
        date: _selectedDate,
        availability: _availability,
        blocks: _blocks,
        orders: _assignedOrders,
      );

  void setSelectedDate(DateTime date, {String? userId}) {
    _selectedDate = date;
    if (userId != null && userId.isNotEmpty) {
      loadSchedule(userId);
    } else {
      notifyListeners();
    }
  }

  /// Carrega os dados da agenda do técnico para o dia selecionado
  Future<void> loadSchedule(String userId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _availability = await _repository.getAvailability(userId);
      _blocks = await _repository.getBlocks(userId, _selectedDate);

      // Ouvir OSs atribuídas em tempo real
      _ordersSubscription?.cancel();
      _ordersSubscription = _repository.streamAssignedOrders(userId).listen((orders) {
        _assignedOrders = orders;
        notifyListeners();
      });
    } catch (e) {
      _error = 'Erro ao carregar agenda: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Inicia o monitoramento em tempo real de todas as OSs da empresa (visão do gerente)
  void startCompanyMonitoring() {
    _companyOrdersSubscription?.cancel();
    _companyOrdersSubscription =
        _repository.streamCompanyAssignedOrders().listen((orders) {
      _companyOrders = orders;
      notifyListeners();
    });
  }

  /// Salva as configurações de disponibilidade do técnico
  Future<void> saveAvailability(TechnicianAvailability config) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _repository.saveAvailability(config);
      _availability = config;
    } catch (e) {
      _error = 'Erro ao salvar disponibilidade: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Adiciona um novo bloqueio de agenda
  Future<void> addBlock(ScheduleBlock block) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _repository.addBlock(block);
      _blocks.add(block);
    } catch (e) {
      _error = 'Erro ao adicionar bloqueio: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Remove um bloqueio
  Future<void> deleteBlock(String blockId) async {
    try {
      await _repository.deleteBlock(blockId);
      _blocks.removeWhere((b) => b.id == blockId);
      notifyListeners();
    } catch (e) {
      _error = 'Erro ao remover bloqueio: $e';
      notifyListeners();
    }
  }

  /// Aceitar atribuição de Ordem de Serviço
  Future<void> acceptOrder(String orderId) async {
    try {
      await _repository.updateOrderStatus(orderId, 'ACEITA');
    } catch (e) {
      _error = 'Erro ao aceitar OS: $e';
      notifyListeners();
    }
  }

  /// Recusar atribuição de Ordem de Serviço
  Future<void> refuseOrder(String orderId, String reason) async {
    try {
      await _repository.updateOrderStatus(orderId, 'AGUARDANDO_ATRIBUICAO', reason: reason);
    } catch (e) {
      _error = 'Erro ao recusar OS: $e';
      notifyListeners();
    }
  }

  /// Atualizar status operacional (ACEITA -> EM_DESLOCAMENTO -> EM_ATENDIMENTO -> CONCLUIDA)
  Future<void> updateOrderStatus(String orderId, String newStatus) async {
    try {
      await _repository.updateOrderStatus(orderId, newStatus);
    } catch (e) {
      _error = 'Erro ao atualizar status da OS: $e';
      notifyListeners();
    }
  }

  /// Atribuir OS a um técnico (visão do gerente)
  Future<void> assignOrder(String orderId, String technicianId, DateTime scheduledDate) async {
    try {
      await _repository.assignOrderToTechnician(orderId, technicianId, scheduledDate);
    } catch (e) {
      _error = 'Erro ao atribuir OS: $e';
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _ordersSubscription?.cancel();
    _companyOrdersSubscription?.cancel();
    super.dispose();
  }
}
