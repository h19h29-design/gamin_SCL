import Toybox.Math;

module GeoMath {
    const EARTH_RADIUS_M = 6371000.0;

    function distanceMeters(lat1, lon1, lat2, lon2) {
        var dLat = Math.toRadians(lat2 - lat1);
        var dLon = Math.toRadians(lon2 - lon1);
        var rLat1 = Math.toRadians(lat1);
        var rLat2 = Math.toRadians(lat2);
        var a = Math.pow(Math.sin(dLat / 2), 2) + Math.cos(rLat1) * Math.cos(rLat2) * Math.pow(Math.sin(dLon / 2), 2);
        var c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
        return EARTH_RADIUS_M * c;
    }

    function bearingDegrees(lat1, lon1, lat2, lon2) {
        var rLat1 = Math.toRadians(lat1);
        var rLat2 = Math.toRadians(lat2);
        var dLon = Math.toRadians(lon2 - lon1);
        var y = Math.sin(dLon) * Math.cos(rLat2);
        var x = Math.cos(rLat1) * Math.sin(rLat2) - Math.sin(rLat1) * Math.cos(rLat2) * Math.cos(dLon);
        return normalizeBearing(Math.toDegrees(Math.atan2(y, x)));
    }

    function normalizeBearing(value) {
        var normalized = value;
        while (normalized >= 360) {
            normalized -= 360;
        }
        if (normalized < 0) {
            while (normalized < 0) {
                normalized += 360;
            }
        }
        return normalized;
    }
}
