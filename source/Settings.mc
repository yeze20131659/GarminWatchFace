import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;

// Shared color palette + property accessors.
// Colors are adjustable on the watch: hold UP -> Watch Face -> Minimal Ring
// -> Customize. Defaults match the v8 design: gold rings (index 8),
// white data. Gold is used only for rings unless the user changes it.
module Settings {

    const COLOR_NAMES = ["White", "Light grey", "Green", "Blue",
                         "Cyan", "Yellow", "Orange", "Red", "Gold"];
    const COLOR_VALUES = [0xFFFFFF, 0xBEBEBE, 0x00C853, 0x2979FF,
                          0x00E5FF, 0xFFD600, 0xFF6D00, 0xFF1744,
                          0xE8C350];

    function colorIndex(key as String) as Number {
        return colorIndexOr(key, 0);
    }

    function colorIndexOr(key as String, fallback as Number) as Number {
        var v = null;
        try {
            v = Application.Properties.getValue(key);
        } catch (e) {
            v = null;
        }
        if (v == null || !(v instanceof Number)) {
            return fallback;
        }
        if (v < 0 || v >= COLOR_VALUES.size()) {
            return fallback;
        }
        return v;
    }

    function ringColor() as Number {
        // Default gold (index 8) even if the property read fails.
        return COLOR_VALUES[colorIndexOr("ringColor", 8)];
    }

    function dataColor() as Number {
        return COLOR_VALUES[colorIndexOr("dataColor", 0)];
    }

    function cycleColor(key as String) as String {
        var cur = key.equals("ringColor") ? colorIndexOr(key, 8)
                                          : colorIndex(key);
        var next = (cur + 1) % COLOR_VALUES.size();
        try {
            Application.Properties.setValue(key, next);
        } catch (e) {
        }
        return COLOR_NAMES[next];
    }

    function colorName(key as String) as String {
        var idx = key.equals("ringColor") ? colorIndexOr(key, 8)
                                          : colorIndex(key);
        return COLOR_NAMES[idx];
    }

    function boolValue(key as String, fallback as Boolean) as Boolean {
        var v = null;
        try {
            v = Application.Properties.getValue(key);
        } catch (e) {
            v = null;
        }
        if (v == null || !(v instanceof Boolean)) {
            return fallback;
        }
        return v;
    }

    function toggleBool(key as String, fallback as Boolean) as Boolean {
        var next = !boolValue(key, fallback);
        try {
            Application.Properties.setValue(key, next);
        } catch (e) {
        }
        return next;
    }
}
