import Toybox.Math;

class LayoutMetrics {
    var width;
    var height;
    var centerX;
    var centerY;
    var mapRadius;

    function initialize(w, h) {
        width = w;
        height = h;
        centerX = w / 2;
        centerY = h / 2;
        var shortSide = (w < (h - 56)) ? w : (h - 56);
        mapRadius = shortSide / 2 - 10;
        if (mapRadius < 56) {
            mapRadius = 56;
        }
    }

    static function fromDc(dc) {
        return new LayoutMetrics(dc.getWidth(), dc.getHeight());
    }

    static function projectRelative(own, rider, radius) {
        if (own == null || rider == null) {
            return [0, 0];
        }

        var distance = GeoMath.distanceMeters(own.lat, own.lon, rider.lat, rider.lon);
        var bearing = GeoMath.bearingDegrees(own.lat, own.lon, rider.lat, rider.lon);
        var clamped = distance < 1000.0 ? distance : 1000.0;
        var scale = radius / 1000.0;
        var angle = Math.toRadians(bearing);
        return [
            (Math.sin(angle) * clamped * scale).toNumber(),
            (-Math.cos(angle) * clamped * scale).toNumber()
        ];
    }
}
