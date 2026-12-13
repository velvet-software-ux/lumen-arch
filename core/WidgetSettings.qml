pragma Singleton

import QtQuick
import Quickshell
import qs.core
import qs.utils

Singleton {
    id: root

    property real cellWidth: 140
    property real cellHeight: 140
    property real gap: 12
    property real margin: 24
    property bool editOnSuperClick: false
    property string defaultSurface: "desktop"

    function store() {
        settings.patch({
            cellWidth: root.cellWidth,
            cellHeight: root.cellHeight,
            gap: root.gap,
            margin: root.margin
        });
    }

    JsonStore {
        id: settings

        path: `${Paths.config}/widgets.json`
        defaults: ({ cellWidth: 140, cellHeight: 140, gap: 12, margin: 24 })

        onApplied: value => {
            root.cellWidth = Number(value.cellWidth ?? 140);
            root.cellHeight = Number(value.cellHeight ?? 140);
            root.gap = Number(value.gap ?? 12);
            root.margin = Number(value.margin ?? 24);
        }
    }
}
