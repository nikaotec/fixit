import '../models/order.dart';

class TechPerformance {
  final String name;
  final int completedCount;
  final String tma;

  TechPerformance({
    required this.name,
    required this.completedCount,
    required this.tma,
  });
}

class KpiCalculator {
  static String calculateTMA(List<Order> orders) {
    final completedOrders = orders.where((o) => o.status == 'FINALIZADA').toList();
    if (completedOrders.isEmpty) return '-';

    int totalMinutes = 0;
    int validCount = 0;

    for (final order in completedOrders) {
      if (order.tempoExecucaoMinutos != null && order.tempoExecucaoMinutos! > 0) {
        totalMinutes += order.tempoExecucaoMinutos!;
        validCount++;
      } else if (order.dataInicioExecucao != null && order.dataFinalizacao != null) {
        final diff = order.dataFinalizacao!.difference(order.dataInicioExecucao!).inMinutes;
        if (diff > 0) {
          totalMinutes += diff;
          validCount++;
        }
      }
    }

    if (validCount == 0) return '-';
    final avgMinutes = (totalMinutes / validCount).round();

    if (avgMinutes < 60) {
      return '${avgMinutes}m';
    } else {
      final hours = avgMinutes ~/ 60;
      final mins = avgMinutes % 60;
      return mins > 0 ? '${hours}h ${mins}m' : '${hours}h';
    }
  }

  static String calculateCompletionRate(List<Order> orders) {
    if (orders.isEmpty) return '0%';
    final completed = orders.where((o) => o.status == 'FINALIZADA').length;
    final rate = (completed / orders.length) * 100;
    return '${rate.round()}%';
  }

  static List<TechPerformance> calculateTechPerformance(List<Order> orders) {
    final Map<String, List<Order>> techOrders = {};

    for (final order in orders) {
      final techName = order.responsavel?.name;
      if (techName == null || techName.isEmpty) continue;
      techOrders.putIfAbsent(techName, () => []).add(order);
    }

    final List<TechPerformance> performanceList = [];

    techOrders.forEach((techName, ordersList) {
      final completed = ordersList.where((o) => o.status == 'FINALIZADA').toList();
      if (completed.isEmpty) {
        performanceList.add(TechPerformance(
          name: techName,
          completedCount: 0,
          tma: '-',
        ));
        return;
      }

      int totalMinutes = 0;
      int validCount = 0;
      for (final order in completed) {
        if (order.tempoExecucaoMinutos != null && order.tempoExecucaoMinutos! > 0) {
          totalMinutes += order.tempoExecucaoMinutos!;
          validCount++;
        } else if (order.dataInicioExecucao != null && order.dataFinalizacao != null) {
          final diff = order.dataFinalizacao!.difference(order.dataInicioExecucao!).inMinutes;
          if (diff > 0) {
            totalMinutes += diff;
            validCount++;
          }
        }
      }

      String tmaStr = '-';
      if (validCount > 0) {
        final avg = (totalMinutes / validCount).round();
        if (avg < 60) {
          tmaStr = '${avg}m';
        } else {
          final h = avg ~/ 60;
          final m = avg % 60;
          tmaStr = m > 0 ? '${h}h ${m}m' : '${h}h';
        }
      }

      performanceList.add(TechPerformance(
        name: techName,
        completedCount: completed.length,
        tma: tmaStr,
      ));
    });

    performanceList.sort((a, b) => b.completedCount.compareTo(a.completedCount));
    return performanceList;
  }
}
