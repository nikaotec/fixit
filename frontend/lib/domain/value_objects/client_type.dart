enum ClientType {
  individual('PF', 'Pessoa Física'),
  company('PJ', 'Pessoa Jurídica'),
  government('ORG', 'Órgão Público');

  final String value;
  final String displayName;

  const ClientType(this.value, this.displayName);

  factory ClientType.fromString(String value) {
    final upper = value.toUpperCase();
    if (upper == 'PJ' || upper == 'PJRL') return ClientType.company;
    if (upper == 'ORG' || upper == 'GOVERNMENT') return ClientType.government;
    return ClientType.values.firstWhere(
      (t) => t.value == upper || t.name.toUpperCase() == upper,
      orElse: () => ClientType.individual,
    );
  }
}