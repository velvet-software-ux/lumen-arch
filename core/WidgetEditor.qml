pragma Singleton

import QtQuick
import Quickshell
import qs.core
import qs.utils

Singleton {
    id: root

    property bool active: false
    property string surface: "desktop"
    property string selected: ""
    property bool gridVisible: true
    property int gridStep: 20

    signal started(string surface)
    signal stopped()

    function begin(surface) {
        root.surface = surface ?? "desktop";
        root.active = true;
        root.selected = "";
        root.started(root.surface);
    }

    function end() {
        root.active = false;
        root.selected = "";
        root.stopped();
    }

    function toggle(surface) {
        if (root.active)
            root.end();
        else
            root.begin(surface);
    }

    function select(uid) {
        root.selected = root.selected === uid ? "" : uid;
    }

    function add(widgetId) {
        if (!WidgetRegistry.has(widgetId))
            return "";

        const uid = LayoutStore.place(root.surface, widgetId, {
            x: root.nextFreeColumn(),
            y: 0,
            w: 2,
            h: 2
        });

        root.selected = uid;
        return uid;
    }

    function nextFreeColumn() {
        const list = LayoutStore.placements(root.surface);
        let column = 0;
        for (const placement of list)
            column = Math.max(column, (placement.x ?? 0) + (placement.w ?? 1));
        return Math.min(column, 20);
    }

    function remove(uid) {
        LayoutStore.remove(root.surface, uid ?? root.selected);
        root.selected = "";
    }

    function duplicate(uid) {
        const source = LayoutStore.placement(root.surface, uid ?? root.selected);
        if (!source)
            return;

        const copy = Object.assign({}, source);
        delete copy.uid;
        copy.y = (source.y ?? 0) + (source.h ?? 1);
        copy.config = Object.assign({}, source.config ?? ({}));

        root.selected = LayoutStore.place(root.surface, source.widget, copy);
    }

    function move(uid, x, y) {
        LayoutStore.move(root.surface, uid, Math.max(0, x), Math.max(0, y));
    }

    function resize(uid, w, h) {
        LayoutStore.update(root.surface, uid, {
            w: Math.max(1, Math.min(24, w)),
            h: Math.max(1, Math.min(16, h))
        });
    }

    function setWidgetConfig(uid, config) {
        LayoutStore.setConfig(root.surface, uid, config);
    }
}
