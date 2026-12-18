// Layer:   Custom widget
// Purpose: RatingStars: read-only or tappable 1-5 star rating.

import 'package:material_ui/material_ui.dart';

/// Star rating; interactive when [onChanged] is set.
class RatingStars extends StatelessWidget {
  const RatingStars({super.key, required this.rating, this.onChanged, this.size = 20});

  final double rating;
  final ValueChanged<int>? onChanged;
  final double size;

  @override
  Widget build(BuildContext context) {
    const colour = Color(0xFFFFA000);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final value = i + 1;
        final icon = rating >= value
            ? Icons.star_rounded
            : rating >= value - 0.5
                ? Icons.star_half_rounded
                : Icons.star_outline_rounded;
        final star = Icon(icon, color: colour, size: size);
        if (onChanged == null) return star;
        return IconButton(
          tooltip: '$value star${value == 1 ? '' : 's'}',
          visualDensity: VisualDensity.compact,
          onPressed: () => onChanged!(value),
          icon: star,
        );
      }),
    );
  }
}
