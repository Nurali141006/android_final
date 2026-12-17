import 'delivery_order.dart';

/// Steps of a delivery, in order.
enum DeliveryStatus {
  accepted('Принят', 'Заказ забран'),
  pickedUp('В пути', 'Я на месте'),
  arrived('У клиента', 'Завершить доставку'),
  delivered('Доставлен', null);

  const DeliveryStatus(this.label, this.nextActionLabel);

  final String label;

  /// Label of the button that moves to the next step (null when done).
  final String? nextActionLabel;

  DeliveryStatus? get next =>
      index + 1 < values.length ? values[index + 1] : null;

  bool get isDone => this == delivered;

  /// 0.0 .. 1.0 for progress bars.
  double get progress => index / (values.length - 1);

  static DeliveryStatus parse(String? name) => values.firstWhere(
        (s) => s.name == name,
        orElse: () => accepted,
      );
}

/// An order taken by a courier, with the time of every step.
class Delivery {
  const Delivery({
    required this.order,
    required this.courier,
    required this.status,
    required this.times,
    this.photoPath,
  });

  final DeliveryOrder order;
  final String courier;
  final DeliveryStatus status;

  /// When each reached step happened.
  final Map<DeliveryStatus, DateTime> times;

  /// Proof-of-delivery photo saved on the device.
  final String? photoPath;

  int get id => order.id;
  double get fee => order.fee;
  DateTime get acceptedAt => times[DeliveryStatus.accepted]!;
  DateTime? get deliveredAt => times[DeliveryStatus.delivered];

  Delivery copyWith({
    DeliveryStatus? status,
    Map<DeliveryStatus, DateTime>? times,
    String? photoPath,
  }) =>
      Delivery(
        order: order,
        courier: courier,
        status: status ?? this.status,
        times: times ?? this.times,
        photoPath: photoPath ?? this.photoPath,
      );

  factory Delivery.fromJson(Map<String, dynamic> json) {
    final rawTimes = json['times'] as Map<String, dynamic>? ?? const {};
    final times = <DeliveryStatus, DateTime>{};
    for (final e in rawTimes.entries) {
      final t = DateTime.tryParse(e.value as String? ?? '');
      if (t != null) times[DeliveryStatus.parse(e.key)] = t;
    }
    times.putIfAbsent(DeliveryStatus.accepted, DateTime.now);
    return Delivery(
      order: DeliveryOrder.fromJson(
        json['order'] as Map<String, dynamic>? ?? const {},
      ),
      courier: json['courier'] as String? ?? '',
      status: DeliveryStatus.parse(json['status'] as String?),
      times: times,
      photoPath: json['photoPath'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'order': order.toJson(),
        'courier': courier,
        'status': status.name,
        'times': {
          for (final e in times.entries) e.key.name: e.value.toIso8601String(),
        },
        'photoPath': photoPath,
      };
}
