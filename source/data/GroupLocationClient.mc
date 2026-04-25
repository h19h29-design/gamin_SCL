class GroupLocationClient {
    var _mock;
    var _api;

    function initialize() {
        _mock = new MockGroupLocationClient();
        _api = new SclApiClient();
    }

    function fetchGroup(state) {
        var settings = state.getSettings();
        if (settings.apiBaseUrl != null && settings.apiBaseUrl != "") {
            var result = _api.fetchGroup(state);
            if (result != null) {
                return result;
            }
        }

        return _mock.fetchGroup(state);
    }
}
