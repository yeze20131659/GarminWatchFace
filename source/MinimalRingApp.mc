import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class MinimalRingApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        return [new MinimalRingView()];
    }

    // On-watch Customize menu (hold UP -> Watch Face -> Minimal Ring ->
    // Customize). This is how colors are changed on a sideloaded build,
    // which has no phone-side settings screen.
    function getSettingsView() as [Views] or [Views, InputDelegates] or Null {
        return [new SettingsMenu(), new SettingsMenuDelegate()];
    }

    function onSettingsChanged() as Void {
        WatchUi.requestUpdate();
    }
}

function getApp() as MinimalRingApp {
    return Application.getApp() as MinimalRingApp;
}
