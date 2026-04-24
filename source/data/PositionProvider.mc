import Toybox.System;

class PositionProvider {
    static function fromPositionInfo(info) {
        var loc = info.position.toDegrees();
        var speed = info.speed == null ? 0.0 : info.speed;
        var heading = info.heading == null ? 0.0 : info.heading;
        return new PositionModel(loc[0], loc[1], speed, heading, System.getTimer());
    }
}
