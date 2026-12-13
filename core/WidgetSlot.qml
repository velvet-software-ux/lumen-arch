import QtQuick
import Lumen.Config
import qs.core
import qs.components
import qs.services

Item {
    id: root

    property var placement: null
    property string surface: ""
    property real cellWidth: 120
    property real cellHeight: 120
    property real gap: 8
    property bool interactive: true
    property bool editing: false

    property int maxColumns: 24
    property int maxRows: 16

    readonly property int column: Math.max(0, Math.min(root.maxColumns - 1, root.placement?.x ?? 0))
    readonly property int row: Math.max(0, Math.min(root.maxRows - 1, root.placement?.y ?? 0))
    readonly property int spanW: Math.max(1, Math.min(root.maxColumns, root.placement?.w ?? 1))
    readonly property int spanH: Math.max(1, Math.min(root.maxRows, root.placement?.h ?? 1))
    readonly property bool selected: WidgetEditor.selected === (root.placement?.uid ?? "")

    readonly property real slotWidth: root.spanW * root.cellWidth + (root.spanW - 1) * root.gap
    readonly property real slotHeight: root.spanH * root.cellHeight + (root.spanH - 1) * root.gap

    x: root.column * (root.cellWidth + root.gap)
    y: root.row * (root.cellHeight + root.gap)
    width: root.slotWidth
    height: root.slotHeight

    Behavior on width {
        enabled: !root.editing
        Anim {}
    }

    Behavior on height {
        enabled: !root.editing
        Anim {}
    }

    WidgetInstance {
        id: instance

        anchors.fill: parent
        anchors.margins: root.editing ? 2 : 0
        placement: root.placement
        surface: root.surface
        interactive: root.interactive && !root.editing
    }

    Rectangle {
        anchors.fill: parent
        visible: root.editing
        color: "transparent"
        radius: Tokens.rounding.large
        border.width: root.selected ? 2 : 1
        border.color: root.selected ? Colours.palette.m3primary : Qt.alpha(Colours.palette.m3outline, 0.5)
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.editing
        cursorShape: Qt.SizeAllCursor
        drag.target: root
        drag.axis: Drag.XAndYAxis

        onPressed: WidgetEditor.select(root.placement?.uid ?? "")

        onReleased: {
            const stepX = root.cellWidth + root.gap;
            const stepY = root.cellHeight + root.gap;
            WidgetEditor.move(root.placement?.uid ?? "", Math.round(root.x / stepX), Math.round(root.y / stepY));
            root.x = Qt.binding(() => root.column * stepX);
            root.y = Qt.binding(() => root.row * stepY);
        }
    }

    Item {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        width: 18
        height: 18
        visible: root.editing && root.selected

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: Colours.palette.m3primary
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.SizeFDiagCursor
            property real startX
            property real startY
            property int startW
            property int startH

            onPressed: {
                root.startX = root.x;
                root.startY = root.y;
                root.startW = root.spanW;
                root.startH = root.spanH;
            }

            onPositionChanged: {
                const stepX = root.cellWidth + root.gap;
                const stepY = root.cellHeight + root.gap;
                const deltaW = Math.round((root.x - root.startX) / stepX);
                const deltaH = Math.round((root.y - root.startY) / stepY);
                WidgetEditor.resize(root.placement?.uid ?? "", root.startW + deltaW, root.startH + deltaH);
            }
        }
    }
}
