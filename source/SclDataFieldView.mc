import Toybox.Activity;
import Toybox.Graphics;
import Toybox.Position;
import Toybox.System;
import Toybox.WatchUi;

class SclDataFieldView extends WatchUi.DataField {
    var _state;
    var _settings;
    var _client;
    var _modeController;
    var _lastSyncMs;

    function initialize(state, settings, client) {
        DataField.initialize();
        _state = state;
        _settings = settings;
        _client = client;
        _modeController = new ModeController();
        _lastSyncMs = 0;
    }

    function onLayout(dc) {
        _state.setMetrics(LayoutMetrics.fromDc(dc));
    }

    function compute(info) {
        _state.applySettings(_settings.load());
        _updateOwnPosition(info);
        _refreshGroupData();
        _state.recomputeTargetGap();
        return _state.getDisplaySummary();
    }

    function onUpdate(dc) {
        dc.setColor(Colors.background(), Colors.background());
        dc.clear();

        var renderer = _modeController.rendererFor(_state.getDisplayMode());
        renderer.render(dc, _state);
    }

    function _updateOwnPosition(info) {
        var pos = Position.getInfo();
        if (pos == null || pos.position == null) {
            _state.setOwnPosition(null);
            _state.setConnectionState(SyncState.NO_GPS);
            return;
        }

        _state.setOwnPosition(PositionProvider.fromPositionInfo(pos));
    }

    function _refreshGroupData() {
        if (_state.getOwnPosition() == null) {
            return;
        }

        var now = System.getTimer();
        if ((now - _lastSyncMs) < _state.getRefreshIntervalMs()) {
            return;
        }

        _lastSyncMs = now;
        var result = _client.fetchGroup(_state);
        _state.applySyncResult(result);
    }
}
