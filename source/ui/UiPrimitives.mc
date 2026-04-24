import Toybox.Graphics;

module UiPrimitives {
    function header(dc, title, status) {
        dc.setColor(Colors.primaryText(), Colors.background());
        dc.drawText(8, 6, Graphics.FONT_XTINY, title, Graphics.TEXT_JUSTIFY_LEFT);
        dc.setColor(Colors.secondaryText(), Colors.background());
        dc.drawText(dc.getWidth() - 8, 6, Graphics.FONT_XTINY, status, Graphics.TEXT_JUSTIFY_RIGHT);
    }

    function centerMessage(dc, message) {
        dc.setColor(Colors.primaryText(), Colors.background());
        dc.drawText(dc.getWidth() / 2, dc.getHeight() / 2 - 12, Graphics.FONT_SMALL, message, Graphics.TEXT_JUSTIFY_CENTER);
    }
}
