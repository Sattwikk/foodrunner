enum UserRole {
  customer,
  restaurant,
  driver;

  String get firestoreValue => name;

  static UserRole? fromString(String? v) {
    if (v == null) return null;
    for (final r in UserRole.values) {
      if (r.name == v) return r;
    }
    return null;
  }
}
