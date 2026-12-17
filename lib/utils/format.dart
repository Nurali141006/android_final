/// Small formatting helpers (no intl dependency needed).
String money(double v) => '\$${v.toStringAsFixed(2)}';

String km(double v) => '${v.toStringAsFixed(1)} км';

/// Russian plural form: 1 заказ, 2 заказа, 5 заказов, 11 заказов, 21 заказ.
String plural(int n, String one, String few, String many) {
  final mod10 = n % 10;
  final mod100 = n % 100;
  if (mod10 == 1 && mod100 != 11) return one;
  if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) return few;
  return many;
}

/// "1 товар", "3 товара", "5 товаров"
String itemsCount(int n) => '$n ${plural(n, 'товар', 'товара', 'товаров')}';

/// "1 заказ", "3 заказа", "5 заказов"
String ordersCount(int n) => '$n ${plural(n, 'заказ', 'заказа', 'заказов')}';

/// API category -> label, the same names as in the shop app.
String categoryLabel(String category) => switch (category) {
      'mens-shirts' => 'Рубашки',
      'tops' => 'Топы',
      'womens-dresses' => 'Платья',
      'mens-shoes' => 'Мужская обувь',
      'womens-shoes' => 'Женская обувь',
      'womens-bags' => 'Сумки',
      _ => category,
    };

String _two(int v) => v.toString().padLeft(2, '0');

/// "14:05"
String timeOf(DateTime d) => '${_two(d.hour)}:${_two(d.minute)}';

const _months = [
  'янв.', 'февр.', 'марта', 'апр.', 'мая', 'июня',
  'июля', 'авг.', 'сент.', 'окт.', 'нояб.', 'дек.',
];

/// "Сегодня, 14:05" or "3 дек., 14:05"
String dateTimeOf(DateTime d, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final sameDay = d.year == n.year && d.month == n.month && d.day == n.day;
  final day = sameDay ? 'Сегодня' : '${d.day} ${_months[d.month - 1]}';
  return '$day, ${timeOf(d)}';
}
