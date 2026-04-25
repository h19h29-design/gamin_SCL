import Toybox.Application;

class SettingsModel {
    var displayMode;
    var showFriends;
    var targetRiderId;
    var refreshProfile;
    var apiBaseUrl;

    function initialize(mode, friendsEnabled, targetId, refresh, apiUrl) {
        displayMode = mode;
        showFriends = friendsEnabled;
        targetRiderId = targetId;
        refreshProfile = refresh;
        apiBaseUrl = apiUrl;
    }

    static function defaults() {
        return new SettingsModel(DisplayMode.MAP, true, "rider-lee", "normal", "");
    }
}

class SettingsStore {
    function load() {
        var mode = Application.Properties.getValue("displayMode");
        var friends = Application.Properties.getValue("showFriends");
        var target = Application.Properties.getValue("targetRiderId");
        var refresh = Application.Properties.getValue("refreshProfile");
        var apiBaseUrl = Application.Properties.getValue("apiBaseUrl");

        if (mode == null) {
            mode = 0;
        }
        if (friends == null) {
            friends = true;
        }
        if (target == null) {
            target = 0;
        }
        if (refresh == null) {
            refresh = 1;
        }
        if (apiBaseUrl == null) {
            apiBaseUrl = "";
        }

        return new SettingsModel(_displayModeFromValue(mode), friends, _targetFromValue(target), _refreshFromValue(refresh), apiBaseUrl);
    }

    function save(settings) {
        Application.Properties.setValue("displayMode", _displayModeToValue(settings.displayMode));
        Application.Properties.setValue("showFriends", settings.showFriends);
        Application.Properties.setValue("targetRiderId", _targetToValue(settings.targetRiderId));
        Application.Properties.setValue("refreshProfile", _refreshToValue(settings.refreshProfile));
        Application.Properties.setValue("apiBaseUrl", settings.apiBaseUrl);
    }

    function _displayModeFromValue(value) {
        if (value == 1) {
            return DisplayMode.TARGET;
        }
        if (value == 2) {
            return DisplayMode.OFF;
        }
        return DisplayMode.MAP;
    }

    function _targetFromValue(value) {
        if (value == 1) {
            return "rider-kim";
        }
        if (value == 2) {
            return "";
        }
        return "rider-lee";
    }

    function _refreshFromValue(value) {
        if (value == 0) {
            return "fast";
        }
        if (value == 2) {
            return "battery";
        }
        if (value == 3) {
            return "timeout";
        }
        if (value == 4) {
            return "offline";
        }
        return "normal";
    }

    function _displayModeToValue(value) {
        if (value == DisplayMode.TARGET) {
            return 1;
        }
        if (value == DisplayMode.OFF) {
            return 2;
        }
        return 0;
    }

    function _targetToValue(value) {
        if (value == "rider-kim") {
            return 1;
        }
        if (value == "") {
            return 2;
        }
        return 0;
    }

    function _refreshToValue(value) {
        if (value == "fast") {
            return 0;
        }
        if (value == "battery") {
            return 2;
        }
        if (value == "timeout") {
            return 3;
        }
        if (value == "offline") {
            return 4;
        }
        return 1;
    }
}
