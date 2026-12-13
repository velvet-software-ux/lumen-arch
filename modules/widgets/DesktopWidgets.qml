pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Lumen.Config
import qs.components.containers
import qs.core
import qs.services
import qs.utils

Variants {
    id: root

    model: Screens.screens

    Scope {
        id: scope

        required property ShellScreen modelData

        readonly property var placements: LayoutStore.placements("desktop", scope.modelData.name)
        readonly property bool hidden: WidgetEditor.active && WidgetEditor.surface === "desktop"

        Repeater {
            model: scope.placements

            StyledWindow {
                id: win

                required property var modelData

                readonly property var placement: modelData
                readonly property int column: Math.max(0, placement.x ?? 0)
                readonly property int row: Math.max(0, placement.y ?? 0)
                readonly property int spanW: Math.max(1, Math.min(24, placement.w ?? 1))
                readonly property int spanH: Math.max(1, Math.min(16, placement.h ?? 1))

                readonly property real cellWidth: WidgetSettings.cellWidth
                readonly property real cellHeight: WidgetSettings.cellHeight
                readonly property real gap: WidgetSettings.gap

                readonly property real slotWidth: spanW * cellWidth + (spanW - 1) * gap
                readonly property real slotHeight: spanH * cellHeight + (spanH - 1) * gap

                screen: scope.modelData
                name: "desktop-widget"
                visible: !scope.hidden && (placement.enabled ?? true)
                WlrLayershell.layer: WlrLayer.Bottom
                WlrLayershell.exclusionMode: ExclusionMode.Ignore
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

                anchors.left: true
                anchors.top: true
                margins.left: WidgetSettings.margin + column * (cellWidth + gap)
                margins.top: WidgetSettings.margin + row * (cellHeight + gap)

                implicitWidth: slotWidth
                implicitHeight: slotHeight

                WidgetInstance {
                    anchors.fill: parent
                    placement: win.placement
                    surface: "desktop"
                }
            }
        }
    }
}
