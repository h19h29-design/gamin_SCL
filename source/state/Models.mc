import Toybox.Lang;

module DisplayMode {
    const MAP = "map";
    const TARGET = "target";
    const OFF = "off";
}

module SyncState {
    const IDLE = "idle";
    const SYNCING = "syncing";
    const SYNCED = "synced";
    const EMPTY = "empty";
    const STALE = "stale";
    const TIMEOUT = "timeout";
    const NO_GPS = "no_gps";
    const NO_PHONE = "no_phone";
    const SERVER_ERROR = "server_error";
}

class PositionModel {
    var lat;
    var lon;
    var speedMps;
    var headingDeg;
    var timestampMs;

    function initialize(latitude, longitude, speed, heading, timestamp) {
        lat = latitude;
        lon = longitude;
        speedMps = speed;
        headingDeg = heading;
        timestampMs = timestamp;
    }
}

class RiderModel extends PositionModel {
    var id;
    var name;
    var isStale;

    function initialize(riderId, riderName, latitude, longitude, speed, heading, timestamp, stale) {
        PositionModel.initialize(latitude, longitude, speed, heading, timestamp);
        id = riderId;
        name = riderName;
        isStale = stale;
    }
}

class TargetGap {
    var distanceMeters;
    var bearingDegrees;
    var relation;
    var etaDeltaSeconds;

    function initialize(distance, bearing, positionRelation, etaDelta) {
        distanceMeters = distance;
        bearingDegrees = bearing;
        relation = positionRelation;
        etaDeltaSeconds = etaDelta;
    }

    static function fromPositions(own, target) {
        var distance = GeoMath.distanceMeters(own.lat, own.lon, target.lat, target.lon);
        var bearing = GeoMath.bearingDegrees(own.lat, own.lon, target.lat, target.lon);
        var delta = GeoMath.normalizeBearing(bearing - own.headingDeg);
        var relation = (delta < 90 || delta > 270) ? "ahead" : "behind";
        var speed = own.speedMps;
        var eta = null;

        if (speed != null && speed > 0.5) {
            eta = distance / speed;
        }

        return new TargetGap(distance, bearing, relation, eta);
    }

    function formatDistance() {
        if (distanceMeters >= 1000) {
            return Lang.format("$1$ km", [ (distanceMeters / 1000.0).format("%.1f") ]);
        }
        return Lang.format("$1$ m", [ distanceMeters.toNumber().format("%d") ]);
    }

    function formatRelation() {
        return relation == "ahead" ? "Ahead" : "Behind";
    }
}

class SyncResult {
    var state;
    var message;
    var riders;

    function initialize(syncState, syncMessage, riderList) {
        state = syncState;
        message = syncMessage;
        riders = riderList;
    }
}
