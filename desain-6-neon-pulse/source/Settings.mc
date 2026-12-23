import Toybox.Application;
import Toybox.Application.Properties;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

module HudConfig {
    const METRIC_COUNT = 7;   // valid metrics: 0..7
    const ENABLED_SLOTS = 3;

    function metricName(metric as Number) as String {
        switch (metric) {
            case 0: return "OFF";
            case 1: return "HR";
            case 2: return "STRESS";
            case 3: return "RECOVERY";
            case 4: return "STEPS";
            case 5: return "DISTANCE";
            case 6: return "CALORIES";
            case 7: return "BATTERY";
        }
        return "OFF";
    }

    function defaultSlot(key as String) as Number {
        if (key.equals("Slot2")) { return 2; }
        if (key.equals("Slot3")) { return 3; }
        return 1;
    }

    function getSlot(key as String) as Number {
        try {
            var v = Properties.getValue(key);
            if (v instanceof Number) {
                var n = v as Number;
                if (n >= 0 && n <= METRIC_COUNT) { return n; }
            }
        } catch (e) {
            return defaultSlot(key);
        }
        return defaultSlot(key);
    }

    function setSlot(key as String, metric as Number) as Void {
        try {
            Properties.setValue(key, metric);
        } catch (e) {
            return;
        }
    }

    function slotLabel(key as String, metric as Number) as String {
        var prefix = "Data 1: ";
        if (key.equals("Slot2")) { prefix = "Data 2: "; }
        else if (key.equals("Slot3")) { prefix = "Data 3: "; }
        return prefix + metricName(metric);
    }
}

class HudSettingsView extends WatchUi.View {
    function initialize() {
        View.initialize();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        dc.clearClip();
        dc.setColor(0x120A16, 0x120A16);
        dc.clear();
        dc.setColor(0xFFF1E6, Graphics.COLOR_TRANSPARENT);
        dc.drawText(dc.getWidth() / 2, dc.getHeight() / 2 - 26, Graphics.FONT_SMALL,
                    "CUSTOMIZE DATA",
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.setColor(0xFFC857, Graphics.COLOR_TRANSPARENT);
        dc.drawText(dc.getWidth() / 2, dc.getHeight() / 2 + 10, Graphics.FONT_TINY,
                    "Press Menu",
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}

class HudSettingsDelegate extends WatchUi.BehaviorDelegate {
    function initialize() {
        BehaviorDelegate.initialize();
    }

    private function _openMenu() as Boolean {
        var menu = new WatchUi.Menu2({:title=>"DATA SLOTS"});
        var keys = ["Slot1", "Slot2", "Slot3"];
        for (var i = 0; i < HudConfig.ENABLED_SLOTS; i++) {
            var key = keys[i] as String;
            var metric = HudConfig.getSlot(key);
            menu.addItem(new WatchUi.MenuItem(HudConfig.slotLabel(key, metric), null, key, null));
        }
        WatchUi.pushView(menu, new HudSettingsMenuDelegate(), WatchUi.SLIDE_IMMEDIATE);
        return true;
    }

    function onMenu() as Boolean {
        return _openMenu();
    }

    function onSelect() as Boolean {
        return _openMenu();
    }
}

class HudSettingsMenuDelegate extends WatchUi.Menu2InputDelegate {
    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var key = item.getId() as String;
        var current = HudConfig.getSlot(key);
        var title = "SLOT 1";
        if (key.equals("Slot2")) { title = "SLOT 2"; }
        else if (key.equals("Slot3")) { title = "SLOT 3"; }
        var sub = new WatchUi.Menu2({:title=>title});
        for (var m = 0; m <= HudConfig.METRIC_COUNT; m++) {
            var subLabel = null;
            if (m == current) { subLabel = "AKTIF"; }
            sub.addItem(new WatchUi.MenuItem(HudConfig.metricName(m), subLabel, m, null));
        }
        WatchUi.pushView(sub, new HudSlotDelegate(item, key), WatchUi.SLIDE_IMMEDIATE);
    }
}

class HudSlotDelegate extends WatchUi.Menu2InputDelegate {
    private var _parent as WatchUi.MenuItem;
    private var _key as String;

    function initialize(parent as WatchUi.MenuItem, key as String) {
        Menu2InputDelegate.initialize();
        _parent = parent;
        _key = key;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var metric = item.getId() as Number;
        HudConfig.setSlot(_key, metric);
        _parent.setLabel(HudConfig.slotLabel(_key, metric));
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        WatchUi.requestUpdate();
    }
}
