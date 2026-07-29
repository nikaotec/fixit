import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fixit/domain/entities/client/client_entity.dart';
import 'package:fixit/domain/value_objects/client_id.dart';
import 'package:fixit/domain/value_objects/address.dart';
import 'package:fixit/domain/value_objects/client_type.dart';
import 'package:fixit/domain/value_objects/geolocation.dart';
import 'package:fixit/domain/value_objects/contact_person.dart';

class ClientMapper {
  static ClientEntity fromMap(Map<String, dynamic> map, String docId) {
    final clientType = ClientType.fromString(map['tipo'] ?? '');

    return ClientEntity(
      id: ClientId(map['id']?.toString() ?? docId),
      name: map['nome'] ?? '',
      email: map['email'],
      type: clientType,
      document: map['documento'],
      phone: map['telefone'],
      address: Address(
        street: map['rua'] ?? '',
        number: map['numero']?.toString(),
        neighborhood: map['bairro'] ?? '',
        city: map['cidade'] ?? '',
        state: map['estado'] ?? '',
        zipCode: map['cep'] ?? '',
        complement: map['complemento']?.toString(),
      ),
      contactPerson: map['nomeContato'] != null
          ? ContactPerson(
              name: map['nomeContato'],
              role: map['cargoContato'],
            )
          : null,
      internalNotes: map['notasInternas'],
      geolocation: (map['latitude'] != null || map['longitude'] != null)
          ? Geolocation(
              latitude: (map['latitude'] as num?)?.toDouble() ?? 0.0,
              longitude: (map['longitude'] as num?)?.toDouble() ?? 0.0,
            )
          : null,
      isActive: map['ativo'] ?? true,
    );
  }

  static Map<String, dynamic> toMap(ClientEntity client) {
    return {
      'id': client.id.value,
      'nome': client.name,
      if (client.email != null) 'email': client.email,
      'tipo': client.type.value,
      if (client.document != null) 'documento': client.document,
      if (client.phone != null) 'telefone': client.phone,
      'rua': client.address.street,
      'numero': client.address.number,
      'bairro': client.address.neighborhood,
      'cidade': client.address.city,
      'estado': client.address.state,
      'cep': client.address.zipCode,
      if (client.address.complement != null)
        'complemento': client.address.complement,
      if (client.contactPerson != null) ...{
        'nomeContato': client.contactPerson!.name,
        if (client.contactPerson!.role != null)
          'cargoContato': client.contactPerson!.role,
      },
      if (client.internalNotes != null) 'notasInternas': client.internalNotes,
      if (client.geolocation != null) ...{
        'latitude': client.geolocation!.latitude,
        'longitude': client.geolocation!.longitude,
      },
      'ativo': client.isActive,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  static Map<String, dynamic> toUpdateMap(ClientEntity client) {
    return {
      'nome': client.name,
      if (client.email != null) 'email': client.email,
      'tipo': client.type.value,
      if (client.document != null) 'documento': client.document,
      if (client.phone != null) 'telefone': client.phone,
      'rua': client.address.street,
      'numero': client.address.number,
      'bairro': client.address.neighborhood,
      'cidade': client.address.city,
      'estado': client.address.state,
      'cep': client.address.zipCode,
      if (client.address.complement != null)
        'complemento': client.address.complement,
      if (client.contactPerson != null) ...{
        'nomeContato': client.contactPerson!.name,
        if (client.contactPerson!.role != null)
          'cargoContato': client.contactPerson!.role,
      },
      if (client.internalNotes != null) 'notasInternas': client.internalNotes,
      if (client.geolocation != null) ...{
        'latitude': client.geolocation!.latitude,
        'longitude': client.geolocation!.longitude,
      },
      'ativo': client.isActive,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}