import 'package:flutter/material.dart';

import '../models/delivery.dart';
import '../utils/format.dart';

/// Vertical list of delivery steps with the time each one was reached.
class DeliveryTimeline extends StatelessWidget {
  const DeliveryTimeline({super.key, required this.delivery});

  final Delivery delivery;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    const steps = DeliveryStatus.values;

    return Column(
      children: [
        for (final step in steps)
          Builder(builder: (context) {
            final reached = step.index <= delivery.status.index;
            final current = step == delivery.status && !step.isDone;
            final time = delivery.times[step];
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Icon(
                    reached
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    color: reached ? scheme.primary : scheme.outline,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      step.label,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: current ? FontWeight.bold : null,
                        color: reached ? null : scheme.outline,
                      ),
                    ),
                  ),
                  if (time != null)
                    Text(timeOf(time), style: theme.textTheme.bodySmall),
                ],
              ),
            );
          }),
      ],
    );
  }
}

/// Colored chip with the delivery status.
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});

  final DeliveryStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final done = status.isDone;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: done ? scheme.tertiaryContainer : scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status.label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: done
                  ? scheme.onTertiaryContainer
                  : scheme.onSecondaryContainer,
            ),
      ),
    );
  }
}
