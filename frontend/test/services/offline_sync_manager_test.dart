import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fixit/services/offline_sync_manager.dart';

void main() {
  group('OfflineUploadTask serialization', () {
    test('toMap and fromMap round-trip preserves data', () {
      final task = OfflineUploadTask(
        localPath: '/data/user/0/com.fixit/offline_uploads/evidence_123.png',
        storagePath: 'evidences/order1/exec1/photo.png',
        firestoreDocPath: 'companies/abc/serviceOrders/order1/executions/exec1',
        firestoreField: 'evidences',
        additionalData: {
          'checklistExecutionItemId': 'item-001',
          'fileName': 'photo.png',
          'mimeType': 'image/png',
        },
      );

      final map = task.toMap();
      final restored = OfflineUploadTask.fromMap(map);

      expect(restored.localPath, task.localPath);
      expect(restored.storagePath, task.storagePath);
      expect(restored.firestoreDocPath, task.firestoreDocPath);
      expect(restored.firestoreField, task.firestoreField);
      expect(restored.additionalData?['checklistExecutionItemId'], 'item-001');
      expect(restored.additionalData?['fileName'], 'photo.png');
      expect(restored.additionalData?['mimeType'], 'image/png');
    });

    test('toMap and fromMap with no additionalData', () {
      final task = OfflineUploadTask(
        localPath: '/tmp/sig.png',
        storagePath: 'signatures/order1/exec1.png',
        firestoreDocPath: 'companies/abc/serviceOrders/order1',
        firestoreField: 'signature_url',
      );

      final map = task.toMap();
      final restored = OfflineUploadTask.fromMap(map);

      expect(restored.localPath, task.localPath);
      expect(restored.storagePath, task.storagePath);
      expect(restored.firestoreDocPath, task.firestoreDocPath);
      expect(restored.firestoreField, task.firestoreField);
      expect(restored.additionalData, isNull);
    });

    test('JSON encode/decode round-trip for queue persistence', () {
      final tasks = [
        OfflineUploadTask(
          localPath: '/path/a.png',
          storagePath: 'evidences/o1/e1/a.png',
          firestoreDocPath: 'companies/c1/serviceOrders/o1/executions/e1',
          firestoreField: 'evidences',
          additionalData: {'fileName': 'a.png'},
        ),
        OfflineUploadTask(
          localPath: '/path/b.png',
          storagePath: 'signatures/o2/e2.png',
          firestoreDocPath: 'companies/c1/serviceOrders/o2',
          firestoreField: 'signature_url',
        ),
      ];

      // Simula a serialização para SharedPreferences
      final jsonStr = jsonEncode(tasks.map((t) => t.toMap()).toList());

      // Simula a desserialização da fila
      final List<dynamic> decoded = jsonDecode(jsonStr);
      final restored = decoded
          .map((item) => OfflineUploadTask.fromMap(Map<String, dynamic>.from(item)))
          .toList();

      expect(restored.length, 2);
      expect(restored[0].storagePath, 'evidences/o1/e1/a.png');
      expect(restored[0].firestoreField, 'evidences');
      expect(restored[0].additionalData?['fileName'], 'a.png');
      expect(restored[1].storagePath, 'signatures/o2/e2.png');
      expect(restored[1].firestoreField, 'signature_url');
      expect(restored[1].additionalData, isNull);
    });
  });

  group('OfflineSyncManager operations', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await OfflineSyncManager.initialize();
    });

    test('enqueueUpload adds task to queue and persists it', () async {
      expect(OfflineSyncManager.queue, isEmpty);

      await OfflineSyncManager.enqueueUpload(
        localPath: '/local/test.jpg',
        storagePath: 'storage/test.jpg',
        firestoreDocPath: 'docs/test',
        firestoreField: 'photos',
        additionalData: {'fileName': 'test.jpg'},
      );

      expect(OfflineSyncManager.queue.length, equals(1));
      final task = OfflineSyncManager.queue.first;
      expect(task.localPath, equals('/local/test.jpg'));
      expect(task.storagePath, equals('storage/test.jpg'));
      expect(task.firestoreDocPath, equals('docs/test'));
      expect(task.firestoreField, equals('photos'));
      expect(task.additionalData?['fileName'], equals('test.jpg'));

      // Verifica se salvou no SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString('offline_upload_queue');
      expect(jsonStr, isNotNull);
      final List<dynamic> decoded = jsonDecode(jsonStr!);
      expect(decoded.length, equals(1));
      expect(decoded.first['storagePath'], equals('storage/test.jpg'));
    });

    test('initialize loads existing queue from SharedPreferences', () async {
      final tasks = [
        {
          'localPath': '/local/old1.jpg',
          'storagePath': 'storage/old1.jpg',
          'firestoreDocPath': 'docs/old1',
          'firestoreField': 'signature',
        },
        {
          'localPath': '/local/old2.jpg',
          'storagePath': 'storage/old2.jpg',
          'firestoreDocPath': 'docs/old2',
          'firestoreField': 'evidences',
        }
      ];

      SharedPreferences.setMockInitialValues({
        'offline_upload_queue': jsonEncode(tasks),
      });

      // Reinicializa para carregar a fila mockada
      await OfflineSyncManager.initialize();

      expect(OfflineSyncManager.queue.length, equals(2));
      expect(OfflineSyncManager.queue[0].localPath, equals('/local/old1.jpg'));
      expect(OfflineSyncManager.queue[1].localPath, equals('/local/old2.jpg'));
    });

    test('processQueue does nothing when queue is empty', () async {
      expect(OfflineSyncManager.queue, isEmpty);
      // Não deve quebrar ou disparar erros
      await OfflineSyncManager.processQueue();
      expect(OfflineSyncManager.queue, isEmpty);
    });
  });
}
