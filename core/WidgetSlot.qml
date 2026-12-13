import QtQuick
import qs.core
import qs.utils

Item {
    id: root

    property var placement: null
    property string surface: ""
    property real cellWidth: 120
    property real cellHeight: 120
    property real gap: 8
    property bool interactive: true

    readonly property int column: Math.max(0, Math.min(root.maxColumns - 1, root.placement?.x ?? 0))
    readonly property int row: Math.max(0, Math.min(root.maxRows - 1, root.placement?.y ?? 0))
    readonly property int spanW: Math.max(1, Math.min(root.maxColumns, root.placement?.w ?? 1))
    readonly property int spanH: Math.max(1, Math.min(root.maxRows, root.placement?.h ?? 1))

    property int maxColumns: 24
    property int maxRows: 16

    readonly property real slotWidth: root.spanW * root.cellWidth + (root.spanW - 1) * root.gap
    readonly property real slotHeight: root.spanH * root.cellHeight + (root.spanH - 1) * root.gap

    x: root.column * (root.cellWidth + root.gap)
    y: root.row * (root.cellHeight + root.gap)
    width: root.slotWidth
    height: root.slotHeight

    WidgetInstance {
        anchors.fill: parent
        placement: root.placement
        surface: root.surface
        interactive: root.interactive
    }
}
