/// Base32 geohash encoding (graduate extension: spatial prefilter for driver pool).
const _base32 = '0123456789bcdefghjkmnpqrstuvwxyz';

String encodeGeohash(double latitude, double longitude, {int precision = 9}) {
  var idx = 0;
  var bit = 0;
  var evenBit = true;
  var latMin = -90.0;
  var latMax = 90.0;
  var lonMin = -180.0;
  var lonMax = 180.0;
  final geohash = StringBuffer();

  while (geohash.length < precision) {
    if (evenBit) {
      final lonMid = (lonMin + lonMax) / 2;
      if (longitude > lonMid) {
        idx = idx * 2 + 1;
        lonMin = lonMid;
      } else {
        idx *= 2;
        lonMax = lonMid;
      }
    } else {
      final latMid = (latMin + latMax) / 2;
      if (latitude > latMid) {
        idx = idx * 2 + 1;
        latMin = latMid;
      } else {
        idx *= 2;
        latMax = latMid;
      }
    }
    evenBit = !evenBit;

    if (++bit == 5) {
      geohash.write(_base32[idx]);
      bit = 0;
      idx = 0;
    }
  }
  return geohash.toString();
}

String prefixForRestaurantFilter(String geohash, {int prefixLen = 4}) {
  if (geohash.length <= prefixLen) return geohash;
  return geohash.substring(0, prefixLen);
}
