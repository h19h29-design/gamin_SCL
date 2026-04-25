import Toybox.Graphics;

class TargetDistanceRenderer {
    function render(dc, state) {
        UiPrimitives.header(dc, "SCL Gap", state.getConnectionMessage());

        var target = state.getSelectedTarget();
        var gap = state.getTargetGap();
        if (target == null || gap == null) {
            UiPrimitives.centerMessage(dc, "Select target rider");
            return;
        }

        var metrics = state.getMetrics();
        dc.setColor(Colors.primaryText(), Colors.background());
        dc.drawText(metrics.centerX, metrics.centerY - 48, Graphics.FONT_MEDIUM, target.name, Graphics.TEXT_JUSTIFY_CENTER);
        dc.drawText(metrics.centerX, metrics.centerY - 6, Graphics.FONT_NUMBER_HOT, gap.formatDistance(), Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(Colors.accent(), Colors.background());
        dc.drawText(metrics.centerX, metrics.centerY + 42, Graphics.FONT_SMALL, gap.formatRelation(), Graphics.TEXT_JUSTIFY_CENTER);

        if (gap.etaDeltaSeconds != null) {
            dc.setColor(Colors.secondaryText(), Colors.background());
            dc.drawText(metrics.centerX, metrics.height - 30, Graphics.FONT_XTINY, "ETA delta " + TimeFormat.seconds(gap.etaDeltaSeconds), Graphics.TEXT_JUSTIFY_CENTER);
        }
    }
}

class OffModeRenderer {
    function render(dc, state) {
        UiPrimitives.header(dc, "SCL", "Display off");
        UiPrimitives.centerMessage(dc, "Hidden for ride screen");
    }
}
