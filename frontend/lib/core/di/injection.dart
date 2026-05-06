import 'package:get_it/get_it.dart';

import 'package:fixit/data/repositories/firestore_order_repository.dart';
import 'package:fixit/data/repositories/firestore_client_repository.dart';
import 'package:fixit/data/repositories/firestore_technician_repository.dart';

import 'package:fixit/domain/repositories/order_repository.dart';
import 'package:fixit/domain/repositories/client_repository.dart';
import 'package:fixit/domain/repositories/technician_repository.dart';

import 'package:fixit/domain/usecases/order/get_orders_usecase.dart';
import 'package:fixit/domain/usecases/order/get_order_by_id_usecase.dart';
import 'package:fixit/domain/usecases/order/create_order_usecase.dart';
import 'package:fixit/domain/usecases/order/update_order_status_usecase.dart';
import 'package:fixit/domain/usecases/client/get_clients_usecase.dart';

final getIt = GetIt.instance;

Future<void> configureDependencies() async {
  final orderRepo = FirestoreOrderRepository.new();
  final clientRepo = FirestoreClientRepository.new();
  final techRepo = FirestoreTechnicianRepository.new();

  getIt.registerLazySingleton<OrderRepository>(() => orderRepo);
  getIt.registerLazySingleton<ClientRepository>(() => clientRepo);
  getIt.registerLazySingleton<TechnicianRepository>(() => techRepo);

  getIt.registerFactory(() => GetOrdersUseCase(getIt<OrderRepository>()));
  getIt.registerFactory(() => GetOrderByIdUseCase(getIt<OrderRepository>()));
  getIt.registerFactory(() => CreateOrderUseCase(getIt<OrderRepository>()));
  getIt.registerFactory(() => UpdateOrderStatusUseCase(getIt<OrderRepository>()));
  getIt.registerFactory(() => GetClientsUseCase(getIt<ClientRepository>()));
}

Future<void> resetDependencies() async {
  await getIt.reset();
}