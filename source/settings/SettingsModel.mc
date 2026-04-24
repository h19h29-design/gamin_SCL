import Toybox.Application;

class SettingsModel {
    var displayMode;
    var showFriends;
    var targetRiderId;
    var refreshProfile;

    function initialize(mode, friendsEnabled, targetId, refresh) {
        displayMode = mode;
        showFriends = friendsEnabled;
        targetRiderId = targetId;
        refreshProfile = refresh;
    }

    static function defaults() {
        return new SettingsModel(DisplayMode.MAP, true, "rider-lee", "normal");
    }
}

class SettingsStore {
    function load() {
        var mode = Application.Properties.getValue("displayMode");
        var friends = Application.Properties.getValue("showFriends");
        var target = Application.Properties.getValue("targetRiderId");
        var refresh = Application.Properties.getValue("refreshProfile");

        if (mode == null) {
            mode = DisplayMode.MAP;
        }
        if (friends == null) {
            friends = true;
        }
        if (target == null) {
            target = "rider-lee";
        }
        if (refresh == null) {
            refresh = "normal";
        }

        return new SettingsModel(mode, friends, target, refresh);
    }

    function save(settings) {
        Application.Properties.setValue("displayMode", settings.displayMode);
        Application.Properties.setValue("showFriends", settings.showFriends);
        Application.Properties.setValue("targetRiderId", settings.targetRiderId);
        Application.Properties.setValue("refreshProfile", settings.refreshProfile);
    }
}
