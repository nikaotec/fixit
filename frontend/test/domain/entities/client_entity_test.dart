import 'package:flutter_test/flutter_test.dart';
import 'package:fixit/domain/entities/client/client_entity.dart';
import 'package:fixit/domain/value_objects/client_id.dart';
import 'package:fixit/domain/value_objects/address.dart';
import 'package:fixit/domain/value_objects/client_type.dart';
import 'package:fixit/domain/value_objects/geolocation.dart';
import 'package:fixit/domain/value_objects/contact_person.dart';

void main() {
  group('ClientEntity', () {
    final testAddress = Address(
      street: 'Rua Test',
      number: '123',
      neighborhood: 'Bairro Test',
      city: 'Cidade Test',
      state: 'SP',
      zipCode: '12345-678',
    );

    final testClient = ClientEntity(
      id: ClientId('client-001'),
      name: 'Test Client',
      email: 'test@client.com',
      type: ClientType.company,
      document: '12.345.678/0001-90',
      phone: '+5511999999999',
      address: testAddress,
      contactPerson: ContactPerson(name: 'John Doe', role: 'Manager'),
      internalNotes: 'Test notes',
      geolocation: Geolocation(latitude: -23.5505, longitude: -46.6333),
      isActive: true,
    );

    test('should create with required fields', () {
      expect(testClient.id.value, equals('client-001'));
      expect(testClient.name, equals('Test Client'));
      expect(testClient.type, equals(ClientType.company));
    });

    test('isValid returns true when name is not empty and id is valid', () {
      expect(testClient.isValid, isTrue);
      final emptyNameClient = testClient.copyWith(name: '');
      expect(emptyNameClient.isValid, isFalse);
    });

    test('canHaveOrders returns isActive status', () {
      expect(testClient.canHaveOrders, isTrue);
      final inactiveClient = testClient.copyWith(isActive: false);
      expect(inactiveClient.canHaveOrders, isFalse);
    });

    test('copyWith creates new instance with updated fields', () {
      final copy = testClient.copyWith(name: 'Updated Client');
      expect(copy.name, equals('Updated Client'));
      expect(copy.id, equals(testClient.id));
      expect(copy.email, equals(testClient.email));
    });

    test('copyWith preserves fields when not specified', () {
      final copy = testClient.copyWith();
      expect(copy.name, equals(testClient.name));
      expect(copy.type, equals(testClient.type));
      expect(copy.address, equals(testClient.address));
    });

    test('copyWith can update multiple fields', () {
      final copy = testClient.copyWith(
        name: 'New Name',
        phone: '+5511888888888',
        isActive: false,
      );
      expect(copy.name, equals('New Name'));
      expect(copy.phone, equals('+5511888888888'));
      expect(copy.isActive, isFalse);
    });

    test('should handle null optional fields', () {
      final minimalClient = ClientEntity(
        id: ClientId('client-min'),
        name: 'Minimal Client',
        type: ClientType.individual,
        address: testAddress,
      );
      expect(minimalClient.email, isNull);
      expect(minimalClient.document, isNull);
      expect(minimalClient.contactPerson, isNull);
      expect(minimalClient.geolocation, isNull);
      expect(minimalClient.isActive, equals(true)); // default
    });
  });
}