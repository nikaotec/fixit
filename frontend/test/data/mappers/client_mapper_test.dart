import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fixit/data/mappers/client_mapper.dart';
import 'package:fixit/domain/entities/client/client_entity.dart';
import 'package:fixit/domain/value_objects/client_id.dart';
import 'package:fixit/domain/value_objects/address.dart';
import 'package:fixit/domain/value_objects/client_type.dart';
import 'package:fixit/domain/value_objects/geolocation.dart';
import 'package:fixit/domain/value_objects/contact_person.dart';

void main() {
  group('ClientMapper', () {
    group('fromMap', () {
      test('should convert map to ClientEntity', () {
        // Arrange
        final map = {
          'id': 'client-001',
          'nome': 'Test Company',
          'email': 'test@company.com',
          'tipo': 'PJ',
          'documento': '12.345.678/0001-90',
          'telefone': '+5511999999999',
          'rua': 'Av. Paulista',
          'numero': '1000',
          'bairro': 'Bela Vista',
          'cidade': 'São Paulo',
          'estado': 'SP',
          'cep': '01310-100',
          'complemento': ' sala 50',
          'nomeContato': 'John Doe',
          'cargoContato': 'Manager',
          'notasInternas': 'Important client',
          'latitude': -23.5629,
          'longitude': -46.6544,
          'ativo': true,
        };

        // Act
        final entity = ClientMapper.fromMap(map, 'doc-001');

        // Assert
        expect(entity.id.value, equals('client-001'));
        expect(entity.name, equals('Test Company'));
        expect(entity.email, equals('test@company.com'));
        expect(entity.type, equals(ClientType.company));
        expect(entity.document, equals('12.345.678/0001-90'));
        expect(entity.phone, equals('+5511999999999'));
        expect(entity.address.street, equals('Av. Paulista'));
        expect(entity.address.number, equals('1000'));
        expect(entity.address.neighborhood, equals('Bela Vista'));
        expect(entity.address.city, equals('São Paulo'));
        expect(entity.address.state, equals('SP'));
        expect(entity.address.zipCode, equals('01310-100'));
        expect(entity.address.complement, equals(' sala 50'));
        expect(entity.contactPerson, isNotNull);
        expect(entity.contactPerson!.name, equals('John Doe'));
        expect(entity.contactPerson!.role, equals('Manager'));
        expect(entity.internalNotes, equals('Important client'));
        expect(entity.geolocation, isNotNull);
        expect(entity.geolocation!.latitude, equals(-23.5629));
        expect(entity.geolocation!.longitude, equals(-46.6544));
        expect(entity.isActive, isTrue);
      });

      test('should use docId when id missing in map', () {
        // Arrange
        final map = <String, dynamic>{
          'nome': 'Test Client',
          'tipo': 'PF',
        };

        // Act
        final entity = ClientMapper.fromMap(map, 'doc-from-firestore');

        // Assert
        expect(entity.id.value, equals('doc-from-firestore'));
      });

      test('should default to PF type when missing', () {
        // Arrange
        final map = <String, dynamic>{
          'nome': 'Individual',
        };

        // Act
        final entity = ClientMapper.fromMap(map, 'doc-002');

        // Assert
        expect(entity.type, equals(ClientType.individual));
      });

      test('should handle PF type correctly', () {
        // Arrange
        final map = {
          'id': 'client-pf',
          'nome': 'John Persona',
          'tipo': 'PF',
          'documento': '123.456.789-00',
          'rua': 'Rua das Flores',
          'numero': '50',
          'bairro': 'Centro',
          'cidade': 'Rio de Janeiro',
          'estado': 'RJ',
          'cep': '20000-000',
        };

        // Act
        final entity = ClientMapper.fromMap(map, 'doc-pf');

        // Assert
        expect(entity.type, equals(ClientType.individual));
      });

      test('should handle null optional fields', () {
        // Arrange
        final map = <String, dynamic>{
          'id': 'client-min',
          'nome': 'Minimal Client',
          'tipo': 'PJ',
          'rua': 'Street',
          'numero': '1',
          'bairro': 'Neighborhood',
          'cidade': 'City',
          'estado': 'ST',
          'cep': '00000-000',
        };

        // Act
        final entity = ClientMapper.fromMap(map, 'doc-min');

        // Assert
        expect(entity.email, isNull);
        expect(entity.document, isNull);
        expect(entity.phone, isNull);
        expect(entity.address.complement, isNull);
        expect(entity.contactPerson, isNull);
        expect(entity.internalNotes, isNull);
        expect(entity.geolocation, isNull);
      });

      test('should handle geolocation with null values', () {
        // Arrange
        final map = {
          'id': 'client-geo',
          'nome': 'Geo Client',
          'tipo': 'PJ',
          'rua': 'S',
          'numero': '1',
          'bairro': 'N',
          'cidade': 'C',
          'estado': 'S',
          'cep': '00000-000',
          'latitude': null,
          'longitude': null,
        };

        // Act
        final entity = ClientMapper.fromMap(map, 'doc-geo');

        // Assert
        expect(entity.geolocation, isNull);
      });

      test('should default isActive to true when missing', () {
        // Arrange
        final map = <String, dynamic>{
          'id': 'client-active',
          'nome': 'Active Client',
          'tipo': 'PJ',
          'rua': 'S',
          'numero': '1',
          'bairro': 'N',
          'cidade': 'C',
          'estado': 'S',
          'cep': '00000-000',
        };

        // Act
        final entity = ClientMapper.fromMap(map, 'doc-active');

        // Assert
        expect(entity.isActive, isTrue);
      });
    });

    group('toMap', () {
      test('should convert ClientEntity to map', () {
        // Arrange
        final entity = ClientEntity(
          id: ClientId('client-001'),
          name: 'Test Company',
          email: 'test@company.com',
          type: ClientType.company,
          document: '12.345.678/0001-90',
          phone: '+5511999999999',
          address: const Address(
            street: 'Av. Paulista',
            number: '1000',
            neighborhood: 'Bela Vista',
            city: 'São Paulo',
            state: 'SP',
            zipCode: '01310-100',
            complement: 'sala 50',
          ),
          contactPerson: const ContactPerson(name: 'John Doe', role: 'Manager'),
          internalNotes: 'Important client',
          geolocation: const Geolocation(latitude: -23.5629, longitude: -46.6544),
          isActive: true,
        );

        // Act
        final map = ClientMapper.toMap(entity);

        // Assert
        expect(map['id'], equals('client-001'));
        expect(map['nome'], equals('Test Company'));
        expect(map['email'], equals('test@company.com'));
        expect(map['tipo'], equals('PJ'));
        expect(map['documento'], equals('12.345.678/0001-90'));
        expect(map['telefone'], equals('+5511999999999'));
        expect(map['rua'], equals('Av. Paulista'));
        expect(map['numero'], equals('1000'));
        expect(map['bairro'], equals('Bela Vista'));
        expect(map['cidade'], equals('São Paulo'));
        expect(map['estado'], equals('SP'));
        expect(map['cep'], equals('01310-100'));
        expect(map['complemento'], equals('sala 50'));
        expect(map['nomeContato'], equals('John Doe'));
        expect(map['cargoContato'], equals('Manager'));
        expect(map['notasInternas'], equals('Important client'));
        expect(map['latitude'], equals(-23.5629));
        expect(map['longitude'], equals(-46.6544));
        expect(map['ativo'], equals(true));
      });

      test('should omit null optional fields', () {
        // Arrange
        final entity = ClientEntity(
          id: ClientId('client-002'),
          name: 'Minimal Corp',
          type: ClientType.company,
          address: const Address(
            street: 'S',
            number: '1',
            neighborhood: 'N',
            city: 'C',
            state: 'S',
            zipCode: '00000-000',
          ),
        );

        // Act
        final map = ClientMapper.toMap(entity);

        // Assert
        expect(map.containsKey('email'), isFalse);
        expect(map.containsKey('documento'), isFalse);
        expect(map.containsKey('telefone'), isFalse);
        expect(map.containsKey('complemento'), isFalse);
        expect(map.containsKey('nomeContato'), isFalse);
        expect(map.containsKey('notasInternas'), isFalse);
        expect(map.containsKey('latitude'), isFalse);
      });

      test('should correctly represent PF type', () {
        // Arrange
        final entity = ClientEntity(
          id: ClientId('client-pf'),
          name: 'John Persona',
          type: ClientType.individual,
          document: '123.456.789-00',
          address: const Address(
            street: 'S',
            number: '1',
            neighborhood: 'N',
            city: 'C',
            state: 'S',
            zipCode: '00000-000',
          ),
        );

        // Act
        final map = ClientMapper.toMap(entity);

        // Assert
        expect(map['tipo'], equals('PF'));
      });
    });

    group('toUpdateMap', () {
      test('should convert to map for updates without createdAt', () {
        // Arrange
        final entity = ClientEntity(
          id: ClientId('client-upd'),
          name: 'Updated Name',
          type: ClientType.company,
          address: const Address(
            street: 'S',
            number: '1',
            neighborhood: 'N',
            city: 'C',
            state: 'S',
            zipCode: '00000-000',
          ),
        );

        // Act
        final map = ClientMapper.toUpdateMap(entity);

        // Assert
        expect(map.containsKey('createdAt'), isFalse);
        expect(map.containsKey('updatedAt'), isTrue);
      });
    });

    group('roundtrip', () {
      test('should preserve data through fromMap -> toMap -> fromMap', () {
        // Arrange
        final originalMap = {
          'id': 'client-rt-001',
          'nome': 'Roundtrip Company',
          'email': 'rt@company.com',
          'tipo': 'PJ',
          'documento': '98.765.432/0001-10',
          'telefone': '+5511888888888',
          'rua': 'Av. Brasil',
          'numero': '500',
          'bairro': 'Centro',
          'cidade': 'Brasília',
          'estado': 'DF',
          'cep': '70000-000',
          'complemento': 'andar 3',
          'nomeContato': 'Jane Doe',
          'cargoContato': 'Director',
          'notasInternas': 'Test roundtrip',
          'latitude': -15.7801,
          'longitude': -47.9292,
          'ativo': false,
        };

        // Act
        final entity = ClientMapper.fromMap(originalMap, 'doc-rt-001');
        final convertedMap = ClientMapper.toMap(entity);
        final roundtrippedEntity = ClientMapper.fromMap(convertedMap, 'doc-rt-001');

        // Assert
        expect(roundtrippedEntity.id.value, equals('client-rt-001'));
        expect(roundtrippedEntity.name, equals('Roundtrip Company'));
        expect(roundtrippedEntity.email, equals('rt@company.com'));
        expect(roundtrippedEntity.type, equals(ClientType.company));
        expect(roundtrippedEntity.document, equals('98.765.432/0001-10'));
        expect(roundtrippedEntity.phone, equals('+5511888888888'));
        expect(roundtrippedEntity.address.street, equals('Av. Brasil'));
        expect(roundtrippedEntity.address.number, equals('500'));
        expect(roundtrippedEntity.address.city, equals('Brasília'));
        expect(roundtrippedEntity.contactPerson, isNotNull);
        expect(roundtrippedEntity.contactPerson!.name, equals('Jane Doe'));
        expect(roundtrippedEntity.contactPerson!.role, equals('Director'));
        expect(roundtrippedEntity.internalNotes, equals('Test roundtrip'));
        expect(roundtrippedEntity.isActive, isFalse);
      });

      test('should preserve minimal client through roundtrip', () {
        // Arrange
        final originalMap = {
          'id': 'client-min-rt',
          'nome': 'Minimal Roundtrip',
          'tipo': 'PF',
          'rua': 'S',
          'numero': '1',
          'bairro': 'N',
          'cidade': 'C',
          'estado': 'S',
          'cep': '00000-000',
        };

        // Act
        final entity = ClientMapper.fromMap(originalMap, 'doc-min-rt');
        final convertedMap = ClientMapper.toMap(entity);
        final roundtrippedEntity = ClientMapper.fromMap(convertedMap, 'doc-min-rt');

        // Assert
        expect(roundtrippedEntity.name, equals('Minimal Roundtrip'));
        expect(roundtrippedEntity.type, equals(ClientType.individual));
        expect(roundtrippedEntity.email, isNull);
        expect(roundtrippedEntity.document, isNull);
      });
    });
  });
}