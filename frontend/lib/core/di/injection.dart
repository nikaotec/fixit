import 'package:get_it/get_it.dart';

import 'package:fixit/domain/repositories/order_repository.dart';
import 'package:fixit/domain/repositories/client_repository.dart';
import 'package:fixit/domain/repositories/technician_repository.dart';
import 'package:fixit/domain/repositories/quotation_repository.dart';
import 'package:fixit/domain/repositories/equipment_repository.dart';
import 'package:fixit/domain/repositories/route_repository.dart';

import 'package:fixit/domain/usecases/order/get_orders_usecase.dart';
import 'package:fixit/domain/usecases/order/get_order_by_id_usecase.dart';
import 'package:fixit/domain/usecases/order/create_order_usecase.dart';
import 'package:fixit/domain/usecases/order/update_order_status_usecase.dart';
import 'package:fixit/domain/usecases/order/complete_order_usecase.dart';
import 'package:fixit/domain/usecases/order/start_order_execution_usecase.dart';
import 'package:fixit/domain/usecases/client/get_clients_usecase.dart';

import 'package:fixit/data/repositories/firestore_order_repository.dart';
import 'package:fixit/data/repositories/firestore_client_repository.dart';
import 'package:fixit/data/repositories/firestore_technician_repository.dart';
import 'package:fixit/data/repositories/firestore_quotation_repository.dart';
import 'package:fixit/data/repositories/firestore_equipment_repository.dart';
import 'package:fixit/data/repositories/firestore_route_repository.dart';

final getIt = GetIt.instance;

Future<void> setupDependencies() async {
  getIt.registerLazySingleton<OrderRepository>(
    () => FirestoreOrderRepository(),
  );

  getIt.registerLazySingleton<ClientRepository>(
    () => FirestoreClientRepository(),
  );

  getIt.registerLazySingleton<TechnicianRepository>(
    () => FirestoreTechnicianRepository(),
  );

  getIt.registerLazySingleton<QuotationRepository>(
    () => FirestoreQuotationRepository(),
  );

  getIt.registerLazySingleton<EquipmentRepository>(
    () => FirestoreEquipmentRepository(),
  );

  getIt.registerLazySingleton<RouteRepository>(
    () => FirestoreRouteRepository(),
  );

  getIt.registerFactory<GetOrdersUseCase>(
    () => GetOrdersUseCase(getIt<OrderRepository>()),
  );

  getIt.registerFactory<GetOrderByIdUseCase>(
    () => GetOrderByIdUseCase(getIt<OrderRepository>()),
  );

  getIt.registerFactory<CreateOrderUseCase>(
    () => CreateOrderUseCase(getIt<OrderRepository>()),
  );

  getIt.registerFactory<UpdateOrderStatusUseCase>(
    () => UpdateOrderStatusUseCase(getIt<OrderRepository>()),
  );

  getIt.registerFactory<CompleteOrderUseCase>(
    () => CompleteOrderUseCase(getIt<OrderRepository>()),
  );

  getIt.registerFactory<StartOrderExecutionUseCase>(
    () => StartOrderExecutionUseCase(getIt<OrderRepository>()),
  );

  getIt.registerFactory<GetClientsUseCase>(
    () => GetClientsUseCase(getIt<ClientRepository>()),
  );
}

Future<void> resetDependencies() async {
  await getIt.reset();
}
