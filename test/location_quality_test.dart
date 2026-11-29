import 'package:flutter_test/flutter_test.dart';
import 'package:rsu_project/utils/location_quality.dart';

void main() {
  group('GPS coordinate validation', () {
    test('accepts valid Chiclayo coordinates', () {
      expect(isValidGpsCoordinates(-6.78, -79.83), isTrue);
    });

    test('rejects non-finite and out-of-range coordinates', () {
      expect(isValidGpsCoordinates(double.nan, -79.83), isFalse);
      expect(isValidGpsCoordinates(-6.78, double.infinity), isFalse);
      expect(isValidGpsCoordinates(91, -79.83), isFalse);
      expect(isValidGpsCoordinates(-6.78, -181), isFalse);
    });
  });

  group('GPS accuracy policy', () {
    test('shows a coarse fix on the map up to 250 metres', () {
      expect(isGpsAccuracyAcceptableForMap(250), isTrue);
      expect(isGpsAccuracyAcceptableForMap(251), isFalse);
    });

    test('persists only fixes up to 100 metres', () {
      expect(isGpsAccuracyAcceptableForRoute(100), isTrue);
      expect(isGpsAccuracyAcceptableForRoute(100.1), isFalse);
    });

    test('rejects invalid accuracy values', () {
      expect(isGpsAccuracyAcceptableForMap(-1), isFalse);
      expect(isGpsAccuracyAcceptableForRoute(double.nan), isFalse);
      expect(isGpsAccuracyAcceptableForRoute(double.infinity), isFalse);
    });

    test('route threshold is stricter than map display threshold', () {
      const accuracy = 150.0;
      expect(isGpsAccuracyAcceptableForMap(accuracy), isTrue);
      expect(isGpsAccuracyAcceptableForRoute(accuracy), isFalse);
    });
  });
}
