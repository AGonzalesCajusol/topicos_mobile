import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import 'package:rsu_project/utils/route_points.dart';

void main() {
  group('deduplicateConsecutiveRoutePoints', () {
    const origin = LatLng(-6.7800000, -79.8300000);

    test('discards exact consecutive repetitions and keeps any changed coordinate', () {
      final points = deduplicateConsecutiveRoutePoints([
        origin,
        origin,
        const LatLng(-6.7799000, -79.8300000), // Coordinate changed
        const LatLng(-6.7798000, -79.8300000), // Coordinate changed again
      ]);

      expect(points, hasLength(3));
      expect(points.first.latitude, closeTo(origin.latitude, 0.0000001));
      expect(points[1].latitude, closeTo(-6.7799000, 0.0000001));
      expect(points.last.latitude, closeTo(-6.7798000, 0.0000001));
    });

    test('keeps any changed coordinate', () {
      final points = deduplicateConsecutiveRoutePoints([
        origin,
        const LatLng(-6.7798000, -79.8300000),
      ]);

      expect(points, hasLength(2));
    });

    test('keeps a return to a previously visited location after moving away', () {
      final points = deduplicateConsecutiveRoutePoints([
        origin,
        const LatLng(-6.7798000, -79.8300000),
        origin,
      ]);

      expect(points, hasLength(3));
      expect(points.last.latitude, closeTo(origin.latitude, 0.0000001));
      expect(points.last.longitude, closeTo(origin.longitude, 0.0000001));
    });

    test('ignores invalid GPS coordinates', () {
      final points = deduplicateConsecutiveRoutePoints([
        origin,
        LatLng(double.nan, -79.8300000),
        const LatLng(91, -79.8300000),
        const LatLng(-6.7798000, -79.8300000),
      ]);

      expect(points, hasLength(2));
    });
  });
}
