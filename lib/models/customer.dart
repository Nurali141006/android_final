/// The person who placed the order (DummyJSON `/users`).
class Customer {
  const Customer({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.phone,
    required this.image,
  });

  /// Used when the user record could not be loaded.
  factory Customer.unknown(int id) => Customer(
        id: id,
        firstName: 'Клиент',
        lastName: '#$id',
        phone: '',
        image: '',
      );

  final int id;
  final String firstName;
  final String lastName;
  final String phone;
  final String image;

  String get fullName => '$firstName $lastName'.trim();

  String get initials {
    final f = firstName.isNotEmpty ? firstName[0] : '';
    final l = lastName.isNotEmpty ? lastName[0] : '';
    final s = '$f$l'.toUpperCase();
    return s.isEmpty ? '?' : s;
  }

  factory Customer.fromJson(Map<String, dynamic> json) => Customer(
        id: (json['id'] as num?)?.toInt() ?? 0,
        firstName: json['firstName'] as String? ?? '',
        lastName: json['lastName'] as String? ?? '',
        phone: json['phone'] as String? ?? '',
        image: json['image'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'firstName': firstName,
        'lastName': lastName,
        'phone': phone,
        'image': image,
      };
}
