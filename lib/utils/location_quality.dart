/// Accuracy limits for showing and persisting GPS fixes.
///
/// A coarse Android fix can still be useful to show an approximate marker,
/// but should not be written into the route polyline as if it were precise.
const double maximumMapAccuracyMeters = 250;
const double maximumRouteAccuracyMeters = 100;

bool isValidGpsCoordinates(double latitude, double longitude) {
  return latitude.isFinite &&
      longitude.isFinite &&
      latitude >= -90 &&
      latitude <= 90 &&
      longitude >= -180 &&
      longitude <= 180;
}

bool isGpsAccuracyAcceptableForMap(double accuracyMeters) {
  return accuracyMeters.isFinite &&
      accuracyMeters >= 0 &&
      accuracyMeters <= maximumMapAccuracyMeters;
}

bool isGpsAccuracyAcceptableForRoute(double accuracyMeters) {
  return accuracyMeters.isFinite &&
      accuracyMeters >= 0 &&
      accuracyMeters <= maximumRouteAccuracyMeters;
}
