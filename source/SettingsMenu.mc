import Toybox.Lang;
import Toybox.WatchUi;

// On-watch Customize menu. Tap an item to cycle its value.
class SettingsMenu extends WatchUi.Menu2 {

    function initialize() {
        Menu2.initialize({:title => "Customize"});
        addItem(new WatchUi.MenuItem("Ring color",
                                     Settings.colorName("ringColor"),
                                     "ringColor", null));
        addItem(new WatchUi.MenuItem("Data color",
                                     Settings.colorName("dataColor"),
                                     "dataColor", null));
        addItem(new WatchUi.ToggleMenuItem(
            "Red ring under 20%", null, "lowBatteryRed",
            Settings.boolValue("lowBatteryRed", false), null));
    }
}

class SettingsMenuDelegate extends WatchUi.Menu2InputDelegate {

    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId();
        if (!(id instanceof Lang.String)) {
            return;
        }
        if (id.equals("ringColor") || id.equals("dataColor")) {
            var name = Settings.cycleColor(id as String);
            item.setSubLabel(name);
        } else if (id.equals("lowBatteryRed")) {
            Settings.toggleBool("lowBatteryRed", false);
        }
        WatchUi.requestUpdate();
    }
}
