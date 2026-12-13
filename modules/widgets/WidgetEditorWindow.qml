pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Lumen.Config
import qs.components.containers
import qs.core
import qs.services

Variants {
    model: Screens.screens

    StyledWindow {
        id: win

        required property ShellScreen modelData

        readonly property var placements: LayoutStore.placements("desktop", win.modelData.name)

        screen: win.modelData
        name: "widget-editor"
        visible: WidgetEditor.active && WidgetEditor.surface === "desktop"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

        anchors.top: true
        anchors.bottom: true
        anchors.left: true
        anchors.right: true

        Item {
            anchors.fill: parent
            anchors.margins: WidgetSettings.margin

            WidgetSurface {
                anchors.fill: parent
                surface: "desktop"
                screenName: win.modelData.name
                cellWidth: WidgetSettings.cellWidth
                cellHeight: WidgetSettings.cellHeight
                gap: WidgetSettings.gap
            }
        }

        WidgetPalette {
            anchors.fill: parent
            surface: "desktop"
            screenName: win.modelData.name
        }
    }
}
