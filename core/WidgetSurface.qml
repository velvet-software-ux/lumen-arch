import QtQuick
import Quickshell
import qs.core

Item {
    id: root

    property string surface: ""
    property string screenName: "*"
    property real cellWidth: 120
    property real cellHeight: 120
    property real gap: 8
    property bool interactive: true
    property bool editing: WidgetEditor.active && WidgetEditor.surface === root.surface

    readonly property var placements: LayoutStore.placements(root.surface, root.screenName)
    readonly property int columns: Math.max(1, Math.floor((root.width + root.gap) / (root.cellWidth + root.gap)))
    readonly property int rows: Math.max(1, Math.floor((root.height + root.gap) / (root.cellHeight + root.gap)))

    Repeater {
        model: root.placements

        delegate: WidgetSlot {
            required property var modelData

            placement: modelData
            surface: root.surface
            cellWidth: root.cellWidth
            cellHeight: root.cellHeight
            gap: root.gap
            maxColumns: root.columns
            maxRows: root.rows
            interactive: root.interactive
            editing: root.editing
        }
    }
}
