class ModeController {
    var _mapRenderer;
    var _targetRenderer;
    var _offRenderer;

    function initialize() {
        _mapRenderer = new MapModeRenderer();
        _targetRenderer = new TargetDistanceRenderer();
        _offRenderer = new OffModeRenderer();
    }

    function rendererFor(mode) {
        if (mode == DisplayMode.TARGET) {
            return _targetRenderer;
        }
        if (mode == DisplayMode.OFF) {
            return _offRenderer;
        }
        return _mapRenderer;
    }
}
