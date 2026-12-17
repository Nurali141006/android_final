import 'package:flutter/material.dart';

import '../models/customer.dart';

/// Customer photo with initials as the fallback.
class CustomerAvatar extends StatelessWidget {
  const CustomerAvatar({super.key, required this.customer, this.radius = 22});

  final Customer customer;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final initials = Text(customer.initials);
    if (customer.image.isEmpty) {
      return CircleAvatar(radius: radius, child: initials);
    }
    return CircleAvatar(
      radius: radius,
      foregroundImage: NetworkImage(customer.image),
      onForegroundImageError: (_, _) {},
      child: initials,
    );
  }
}
