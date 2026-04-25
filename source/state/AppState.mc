class AppState {
    var _settings;
    var _metrics;
    var _ownPosition;
    var _riders;
    var _connectionState;
    var _targetGap;
    var _message;

    function initialize() {
        _settings = SettingsModel.defaults();
        _metrics = null;
        _ownPosition = null;
        _riders = [];
        _connectionState = SyncState.IDLE;
        _targetGap = null;
        _message = "Ready";
    }

    function applySettings(settings) {
        _settings = settings;
    }

    function getSettings() {
        return _settings;
    }

    function getDisplayMode() {
        return _settings.displayMode;
    }

    function getRefreshIntervalMs() {
        if (_settings.refreshProfile == "fast") {
            return 5000;
        }
        if (_settings.refreshProfile == "battery") {
            return 30000;
        }
        return 10000;
    }

    function setMetrics(metrics) {
        _metrics = metrics;
    }

    function getMetrics() {
        return _metrics;
    }

    function setOwnPosition(position) {
        _ownPosition = position;
    }

    function getOwnPosition() {
        return _ownPosition;
    }

    function applySyncResult(result) {
        if (result == null) {
            _connectionState = SyncState.SERVER_ERROR;
            _message = "Group data unavailable";
            return;
        }

        _connectionState = result.state;
        _message = result.message;

        if (result.riders != null) {
            _riders = result.riders;
        }
    }

    function setConnectionState(state) {
        _connectionState = state;
    }

    function getConnectionState() {
        return _connectionState;
    }

    function getConnectionMessage() {
        if (_connectionState == SyncState.SYNCED && _riders.size() == 0) {
            return "No riders";
        }
        return _message;
    }

    function getVisibleRiders() {
        if (!_settings.showFriends) {
            return [];
        }

        var visible = [];
        for (var i = 0; i < _riders.size(); i += 1) {
            if (!_riders[i].isStale) {
                visible.add(_riders[i]);
            }
        }
        return visible;
    }

    function recomputeTargetGap() {
        var target = getSelectedTarget();
        if (target == null || _ownPosition == null) {
            _targetGap = null;
            return;
        }

        _targetGap = TargetGap.fromPositions(_ownPosition, target);
    }

    function getSelectedTarget() {
        if (_settings.targetRiderId == null || _settings.targetRiderId == "") {
            return null;
        }

        for (var i = 0; i < _riders.size(); i += 1) {
            if (_riders[i].id == _settings.targetRiderId) {
                return _riders[i];
            }
        }
        return null;
    }

    function getTargetGap() {
        return _targetGap;
    }

    function getDisplaySummary() {
        if (_connectionState == SyncState.NO_GPS) {
            return "GPS wait";
        }
        if (_settings.displayMode == DisplayMode.OFF) {
            return "SCL off";
        }
        if (_settings.displayMode == DisplayMode.TARGET) {
            if (_targetGap == null) {
                return "No target";
            }
            return _targetGap.formatDistance();
        }
        return getVisibleRiders().size() + " riders";
    }
}
