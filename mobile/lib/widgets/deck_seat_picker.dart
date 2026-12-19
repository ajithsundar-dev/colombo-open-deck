// Layer:   Custom widget
// Purpose: DeckSeatPicker: seat map for the upper or lower deck.

import 'package:material_ui/material_ui.dart';

/// Seat map for one deck of the bus. Seats are laid out 2 + aisle + 2 per row and named
/// U1..Un (upper) or L1..Ln (lower). Taken seats are greyed out and cannot be picked.
class DeckSeatPicker extends StatelessWidget {
  const DeckSeatPicker({
    super.key,
    required this.deck,
    required this.capacity,
    required this.selected,
    required this.taken,
    required this.onSeatTap,
    this.enabled = true,
  });

  final String deck; // upper | lower
  final int capacity;
  final Set<String> selected;
  final Set<String> taken;
  final ValueChanged<String> onSeatTap;
  final bool enabled;

  static const seatsPerRow = 4;

  String get _prefix => deck == 'upper' ? 'U' : 'L';

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final rows = (capacity / seatsPerRow).ceil();

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
          decoration: BoxDecoration(
            border: Border.all(color: scheme.outlineVariant, width: 2),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(36), bottom: Radius.circular(12)),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(
                    deck == 'upper' ? Icons.wb_sunny_outlined : Icons.airline_seat_recline_normal,
                    color: scheme.outline,
                    size: 20,
                  ),
                  Text(
                    deck == 'upper' ? 'OPEN TOP DECK · FRONT' : 'LOWER DECK · FRONT',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(color: scheme.outline, letterSpacing: 1.2),
                  ),
                  Icon(
                    deck == 'upper' ? Icons.camera_alt_outlined : Icons.trip_origin,
                    color: scheme.outline,
                    size: 20,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              for (var r = 0; r < rows; r++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var c = 0; c < seatsPerRow; c++) ...[
                        if (c == 2) const SizedBox(width: 28),
                        _seat(context, r * seatsPerRow + c + 1),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 16,
          children: [
            _legend(context, scheme.surfaceContainerHighest, 'Available'),
            _legend(context, scheme.primary, 'Selected'),
            _legend(context, scheme.outlineVariant.withValues(alpha: 0.5), 'Taken', icon: Icons.close),
          ],
        ),
      ],
    );
  }

  Widget _seat(BuildContext context, int number) {
    if (number > capacity) return const SizedBox(width: 52, height: 44);
    final scheme = Theme.of(context).colorScheme;
    final id = '$_prefix$number';
    final isTaken = taken.contains(id);
    final isSelected = selected.contains(id);

    final bg = isSelected
        ? scheme.primary
        : isTaken
        ? scheme.outlineVariant.withValues(alpha: 0.5)
        : scheme.surfaceContainerHighest;
    final fg = isSelected ? scheme.onPrimary : (isTaken ? scheme.outline : scheme.onSurface);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Semantics(
        button: true,
        selected: isSelected,
        label:
            'Seat $id ${isTaken
                ? 'taken'
                : isSelected
                ? 'selected'
                : 'available'}',
        child: Material(
          color: bg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(12), bottom: Radius.circular(6)),
          child: InkWell(
            key: ValueKey('seat-$id'),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12), bottom: Radius.circular(6)),
            onTap: enabled ? () => onSeatTap(id) : null,
            child: SizedBox(
              width: 46,
              height: 44,
              child: Center(
                child: isTaken
                    ? Icon(Icons.close, size: 18, color: fg)
                    : Text(
                        id,
                        style: TextStyle(color: fg, fontWeight: FontWeight.w600, fontSize: 12),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _legend(BuildContext context, Color colour, String label, {IconData? icon}) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 16,
        height: 16,
        decoration: BoxDecoration(color: colour, borderRadius: BorderRadius.circular(4)),
        child: icon == null ? null : Icon(icon, size: 12),
      ),
      const SizedBox(width: 6),
      Text(label, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}
