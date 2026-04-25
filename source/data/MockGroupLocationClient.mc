import Toybox.System;

class MockGroupLocationClient {
    var _scenario;

    function initialize() {
        _scenario = "happy_path";
    }

    function fetchGroup(state) {
        var mode = state.getSettings().refreshProfile;

        if (mode == "timeout") {
            return new SyncResult(SyncState.TIMEOUT, "Server timeout - keep cache", null);
        }

        if (mode == "offline") {
            return new SyncResult(SyncState.NO_PHONE, "Waiting for phone", null);
        }

        var now = System.getTimer();
        var riders = [
            new RiderModel("rider-lee", "Lee", 37.56672, 126.97892, 7.1, 84.0, now, false),
            new RiderModel("rider-kim", "Kim", 37.56580, 126.97770, 6.4, 260.0, now, false),
            new RiderModel("rider-park", "Park", 37.56720, 126.98050, 5.9, 35.0, now - 180000, true)
        ];

        return new SyncResult(SyncState.SYNCED, "Mock group synced", riders);
    }
}
