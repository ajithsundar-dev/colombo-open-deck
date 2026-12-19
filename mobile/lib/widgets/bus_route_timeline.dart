// Layer:   Custom widget
// Purpose: BusRouteTimeline: vertical stop timeline drawn with CustomPainter.

import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../models/stop.dart';

/// Vertical timeline of the stops on a route, drawn in the route's colour.
/// The first and last stops get larger markers; tapping a stop calls [onStopTap].
class BusRouteTimeline extends StatelessWidget {
  const BusRouteTimeline({
    super.key,
    required this.stops,
    required this.colour,
    this.onStopTap,
    this.minutesBetweenStops,
  });

  final List<Stop> stops;
  final Color colour;
  final ValueChanged<Stop>? onStopTap;

  /// If given, shows an approximate "+N min" under each stop.
  final int? minutesBetweenStops;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        for (var i = 0; i < stops.length; i++)
          InkWell(
            onTap: onStopTap == null ? null : () => onStopTap!(stops[i]),
            borderRadius: BorderRadius.circular(12),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 40,
                    child: CustomPaint(
                      painter: _TimelinePainter(
                        colour: colour,
                        isFirst: i == 0,
                        isLast: i == stops.length - 1,
                        background: theme.colorScheme.surface,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        children: [
                          Icon(AppTheme.categoryIcon(stops[i].category), size: 20, color: colour),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  stops[i].name,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: i == 0 || i == stops.length - 1 ? FontWeight.bold : FontWeight.w500,
                                  ),
                                ),
                                if (minutesBetweenStops != null)
                                  Text(
                                    i == 0 ? 'Departure' : '≈ +${minutesBetweenStops! * i} min',
                                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
                                  ),
                              ],
                            ),
                          ),
                          if (onStopTap != null) Icon(Icons.chevron_right, color: theme.colorScheme.outline),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _TimelinePainter extends CustomPainter {
  _TimelinePainter({required this.colour, required this.isFirst, required this.isLast, required this.background});

  final Color colour;
  final bool isFirst;
  final bool isLast;
  final Color background;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final line = Paint()
      ..color = colour
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    if (!isFirst) canvas.drawLine(Offset(cx, 0), Offset(cx, cy), line);
    if (!isLast) canvas.drawLine(Offset(cx, cy), Offset(cx, size.height), line);

    final terminal = isFirst || isLast;
    final radius = terminal ? 9.0 : 6.0;
    canvas.drawCircle(Offset(cx, cy), radius, Paint()..color = colour);
    canvas.drawCircle(
      Offset(cx, cy),
      radius - 3,
      Paint()..color = terminal ? background : colour.withValues(alpha: 0.4),
    );
  }

  @override
  bool shouldRepaint(covariant _TimelinePainter old) =>
      old.colour != colour || old.isFirst != isFirst || old.isLast != isLast || old.background != background;
}
