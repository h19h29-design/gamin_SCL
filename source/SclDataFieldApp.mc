import Toybox.Application;

class SclDataFieldApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() {
        var appState = new AppState();
        var settings = new SettingsStore();
        var provider = new MockGroupLocationClient();
        return [ new SclDataFieldView(appState, settings, provider) ];
    }
}
