pragma Singleton

import QtQuick
import Quickshell
import Lumen
import qs.core
import qs.utils

Singleton {
    id: root

    property var layout: ({ version: 1, surfaces: ({}) })
    property bool loaded: false

    readonly property var surfaces: layout.surfaces ?? ({})

    signal changed()

    function placements(surface, screen) {
        const list = root.surfaces[surface];
        if (!Array.isArray(list))
            return [];
        if (screen === undefined || screen === null)
            return list;
        return list.filter(p => p.screen === undefined || p.screen === "*" || p.screen === screen);
    }

    function placement(surface, uid) {
        return root.placements(surface).find(p => p.uid === uid) ?? null;
    }

    function nextUid(surface) {
        let index = 1;
        const used = new Set(root.placements(surface).map(p => p.uid));
        while (used.has(`${surface}:${index}`))
            index += 1;
        return `${surface}:${index}`;
    }

    function write(surface, list) {
        const surfaces = Object.assign({}, root.surfaces);
        surfaces[surface] = list;
        root.layout = Object.assign({}, root.layout, { surfaces: surfaces });
        store.patch({ surfaces: surfaces });
        root.changed();
    }

    function place(surface, widgetId, options) {
        const opts = options ?? ({});
        const list = root.placements(surface).slice();
        const uid = opts.uid ?? root.nextUid(surface);

        list.push({
            uid: uid,
            widget: widgetId,
            screen: opts.screen ?? "*",
            x: opts.x ?? 0,
            y: opts.y ?? 0,
            w: opts.w ?? 1,
            h: opts.h ?? 1,
            enabled: opts.enabled ?? true,
            config: opts.config ?? ({})
        });

        root.write(surface, list);
        return uid;
    }

    function remove(surface, uid) {
        const list = root.placements(surface).filter(p => p.uid !== uid);
        root.write(surface, list);
    }

    function update(surface, uid, changes) {
        const list = root.placements(surface).map(p => p.uid === uid ? Object.assign({}, p, changes) : p);
        root.write(surface, list);
    }

    function move(surface, uid, x, y) {
        root.update(surface, uid, { x: x, y: y });
    }

    function setConfig(surface, uid, config) {
        const current = root.placement(surface, uid);
        const merged = Object.assign({}, current?.config ?? ({}), config);
        root.update(surface, uid, { config: merged });
    }

    function setEnabled(surface, uid, enabled) {
        root.update(surface, uid, { enabled: enabled });
    }

    function clear(surface) {
        root.write(surface, []);
    }

    function reset() {
        root.layout = { version: 1, surfaces: ({}) };
        store.save(root.layout);
        root.changed();
    }

    function importLayout(value) {
        if (!value || typeof value !== "object" || typeof value.surfaces !== "object")
            return false;
        root.layout = { version: 1, surfaces: value.surfaces };
        store.save(root.layout);
        root.changed();
        return true;
    }

    JsonStore {
        id: store

        path: `${Paths.config}/layout.json`
        defaults: ({ version: 1, surfaces: ({}) })

        onApplied: value => {
            root.layout = {
                version: Number(value.version ?? 1),
                surfaces: value.surfaces ?? ({})
            };
            root.loaded = true;
            root.changed();
        }
    }
}
