import Toybox.Communications;
import Toybox.Lang;
import Toybox.PersistedContent;
import Toybox.System;

class SclApiClient {
    var _pending;
    var _lastResult;
    var _lastRequestedAt;
    var _timeoutMs;

    function initialize() {
        _pending = false;
        _lastResult = null;
        _lastRequestedAt = 0;
        _timeoutMs = 15000;
    }

    function fetchGroup(state) {
        var settings = state.getSettings();
        if (settings.apiBaseUrl == null || settings.apiBaseUrl == "") {
            return null;
        }

        var now = System.getTimer();
        if (_pending) {
            if ((now - _lastRequestedAt) > _timeoutMs) {
                _pending = false;
                _lastResult = new SyncResult(SyncState.TIMEOUT, "API request timeout", null);
                return _lastResult;
            }
            return _lastResult == null ? new SyncResult(SyncState.SYNCING, "API request pending", null) : _lastResult;
        }

        if ((now - _lastRequestedAt) < state.getRefreshIntervalMs()) {
            return _lastResult;
        }

        _pending = true;
        _lastRequestedAt = now;

        var groupId = settings.groupId;
        if (groupId == null || groupId == "") {
            groupId = "mockhanriver";
        }

        var baseUrl = _trimTrailingSlash(settings.apiBaseUrl);
        var url = baseUrl + "/v1/scl/groups/" + groupId + "/locations";
        var options = {
            :method => Communications.HTTP_REQUEST_METHOD_GET,
            :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON,
            :headers => _headers(settings)
        };

        Communications.makeWebRequest(url, null, options, method(:onGroupResponse));

        if (_lastResult == null) {
            return new SyncResult(SyncState.SYNCING, "API request started", null);
        }
        return _lastResult;
    }

    function _trimTrailingSlash(value) {
        if (value == null || value == "") {
            return "";
        }

        while (value.length() > 0 && value.substring(value.length() - 1, value.length()) == "/") {
            value = value.substring(0, value.length() - 1);
        }

        return value;
    }

    function _headers(settings) {
        if (settings.groupAccessKey == null || settings.groupAccessKey == "") {
            return {};
        }

        return {
            "x-scl-access-key" => settings.groupAccessKey
        };
    }

    function onGroupResponse(responseCode as Lang.Number, data as Null or Lang.Dictionary or Lang.String or PersistedContent.Iterator) as Void {
        _pending = false;

        if (responseCode != 200 || data == null) {
            _lastResult = new SyncResult(SyncState.SERVER_ERROR, "API unavailable", null);
            return;
        }

        var riders = [];
        var responseRiders = data["riders"];
        if (responseRiders != null) {
            for (var i = 0; i < responseRiders.size(); i += 1) {
                var item = responseRiders[i];
                var age = item["ageSeconds"];
                if (age == null) {
                    age = 999;
                }
                riders.add(new RiderModel(
                    item["id"],
                    item["name"],
                    item["lat"],
                    item["lon"],
                    item["speedMps"],
                    item["headingDeg"],
                    System.getTimer() - (age * 1000),
                    age > 120
                ));
            }
        }

        if (riders.size() == 0) {
            _lastResult = new SyncResult(SyncState.EMPTY, "API group empty", riders);
            return;
        }

        _lastResult = new SyncResult(SyncState.SYNCED, "API group synced", riders);
    }
}
