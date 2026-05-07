enum SubscriptionType {
  free('FREE', 'Gratuito'),
  basic('BASIC', 'Básico'),
  premium('PREMIUM', 'Premium'),
  enterprise('ENTERPRISE', 'Empresarial');

  final String value;
  final String displayName;

  const SubscriptionType(this.value, this.displayName);

  factory SubscriptionType.fromString(String value) {
    return SubscriptionType.values.firstWhere(
      (t) => t.value == value.toUpperCase(),
      orElse: () => SubscriptionType.free,
    );
  }
}