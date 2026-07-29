import 'package:equatable/equatable.dart';

class ContactPerson extends Equatable {
  final String name;
  final String? role;
  final String? phone;
  final String? email;

  const ContactPerson({
    required this.name,
    this.role,
    this.phone,
    this.email,
  });

  bool get isValid => name.isNotEmpty;

  ContactPerson copyWith({
    String? name,
    String? role,
    String? phone,
    String? email,
  }) {
    return ContactPerson(
      name: name ?? this.name,
      role: role ?? this.role,
      phone: phone ?? this.phone,
      email: email ?? this.email,
    );
  }

  @override
  List<Object?> get props => [name, role, phone, email];
}