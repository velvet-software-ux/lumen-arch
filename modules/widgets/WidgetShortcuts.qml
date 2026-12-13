import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.components.misc
import qs.core

Scope {
    CustomShortcut {
        name: "toggleWidgets"
        description: "Toggle widget editor"
        onPressed: WidgetEditor.toggle("desktop")
    }

    CustomShortcut {
        name: "widgets"
        description: "Open widget editor"
        onPressed: WidgetEditor.begin("desktop")
    }
}
