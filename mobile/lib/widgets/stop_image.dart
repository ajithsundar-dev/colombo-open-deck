// Layer:   Custom widget
// Purpose: StopImage: stop photo with a category-icon placeholder.

import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../models/stop.dart';

/// Photo of a stop, or a coloured placeholder with the category icon when there is no photo
/// or it cannot be loaded (e.g. offline).
class StopImage extends StatelessWidget {
  const StopImage({super.key, required this.stop, this.height = 120, this.borderRadius = 12});

  final Stop stop;
  final double height;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final placeholder = Container(
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [scheme.primaryContainer, scheme.tertiaryContainer],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Icon(AppTheme.categoryIcon(stop.category), size: height * 0.4, color: scheme.onPrimaryContainer),
      ),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: stop.imageUrl == null
          ? placeholder
          : Image.network(
              stop.imageUrl!,
              height: height,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => placeholder,
              loadingBuilder: (context, child, progress) => progress == null ? child : placeholder,
            ),
    );
  }
}
