import 'package:equatable/equatable.dart';

class Address extends Equatable {
  final String street;
  final String? number;
  final String? complement;
  final String neighborhood;
  final String city;
  final String state;
  final String zipCode;
  final String? reference;

  const Address({
    required this.street,
    this.number,
    this.complement,
    required this.neighborhood,
    required this.city,
    required this.state,
    required this.zipCode,
    this.reference,
  });

  String get formattedAddress {
    final parts = <String>[
      if (number != null && number!.isNotEmpty) '$street, $number' else street,
      if (complement != null && complement!.isNotEmpty) complement!,
      neighborhood,
      '$city, $state',
      zipCode,
    ];
    return parts.join(', ');
  }

  bool get isValid => street.isNotEmpty && city.isNotEmpty && state.isNotEmpty && zipCode.isNotEmpty;

  Address copyWith({
    String? street,
    String? number,
    String? complement,
    String? neighborhood,
    String? city,
    String? state,
    String? zipCode,
    String? reference,
  }) {
    return Address(
      street: street ?? this.street,
      number: number ?? this.number,
      complement: complement ?? this.complement,
      neighborhood: neighborhood ?? this.neighborhood,
      city: city ?? this.city,
      state: state ?? this.state,
      zipCode: zipCode ?? this.zipCode,
      reference: reference ?? this.reference,
    );
  }

  @override
  List<Object?> get props => [street, number, complement, neighborhood, city, state, zipCode, reference];
}