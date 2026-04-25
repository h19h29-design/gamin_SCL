import Toybox.Graphics;

class MapModeRenderer {
    function render(dc, state) {
        var metrics = state.getMetrics();
        if (metrics == null) {
            return;
        }

        UiPrimitives.header(dc, "SCL Map", state.getConnectionMessage());

        if (state.getConnectionState() == SyncState.NO_GPS) {
            UiPrimitives.centerMessage(dc, "Waiting for GPS");
            return;
        }

        var riders = state.getVisibleRiders();
        if (riders.size() == 0) {
            UiPrimitives.centerMessage(dc, "No nearby riders");
            return;
        }

        var cx = metrics.centerX;
        var cy = metrics.centerY + 12;
        var radius = metrics.mapRadius;

        dc.setColor(Colors.grid(), Colors.background());
        dc.drawCircle(cx, cy, radius);
        dc.drawCircle(cx, cy, radius / 2);
        dc.drawLine(cx - radius, cy, cx + radius, cy);
        dc.drawLine(cx, cy - radius, cx, cy + radius);

        dc.setColor(Colors.ownMarker(), Colors.background());
        dc.fillCircle(cx, cy, 5);

        var own = state.getOwnPosition();
        for (var i = 0; i < riders.size(); i += 1) {
            var rider = riders[i];
            var point = LayoutMetrics.projectRelative(own, rider, radius);
            var x = cx + point[0];
            var y = cy + point[1];
            dc.setColor(Colors.friendMarker(), Colors.background());
            dc.fillCircle(x, y, 4);
            dc.drawText(x + 6, y - 7, Graphics.FONT_XTINY, rider.name, Graphics.TEXT_JUSTIFY_LEFT);
        }
    }
}
