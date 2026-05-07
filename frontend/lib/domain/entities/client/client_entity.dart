import 'package:fixit/domain/value_objects/client_id.dart';
import 'package:fixit/domain/value_objects/address.dart';
import 'package:fixit/domain/value_objects/client_type.dart';
import 'package:fixit/domain/value_objects/geolocation.dart';
import 'package:fixit/domain/value_objects/contact_person.dart';

class ClientEntity {
  final ClientId id;
  final String name;
  final String? email;
  final ClientType type;
  final String? document;
  final String? phone;
  final Address address;
  final ContactPerson? contactPerson;
  final String? internalNotes;
  final Geolocation? geolocation;
  final bool isActive;

  const ClientEntity({
    required this.id,
    required this.name,
    this.email,
    required this.type,
    this.document,
    this.phone,
    required this.address,
    this.contactPerson,
    this.internalNotes,
    this.geolocation,
    this.isActive = true,
  });

  bool get isValid => name.isNotEmpty && id.isValid;

  bool get canHaveOrders => isActive;

  ClientEntity copyWith({
    ClientId? id,
    String? name,
    String? email,
    ClientType? type,
    String? document,
    String? phone,
    Address? address,
    ContactPerson? contactPerson,
    String? internalNotes,
    Geolocation? geolocation,
    bool? isActive,
  }) {
    return ClientEntity(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      type: type ?? this.type,
      document: document ?? this.document,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      contactPerson: contactPerson ?? this.contactPerson,
      internalNotes: internalNotes ?? this.internalNotes,
      geolocation: geolocation ?? this.geolocation,
      isActive: isActive ?? this.isActive,
    );
  }
}