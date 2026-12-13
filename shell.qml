//@ pragma Env QS_CRASHREPORT_URL=https://github.com/lumen-dots/shell/issues/new?template=crash.yml
//@ pragma DefaultEnv QS_NO_RELOAD_POPUP=1
//@ pragma DefaultEnv QS_DROP_EXPENSIVE_FONTS=1
//@ pragma DefaultEnv QSG_RENDER_LOOP=threaded
//@ pragma DefaultEnv QT_QUICK_FLICKABLE_WHEEL_DECELERATION=10000

import "modules"
import "modules/drawers"
import "modules/background"
import "modules/areapicker"
import "modules/lock"
import "modules/widgets"
import QtQuick
import Quickshell
import qs.core
import qs.services

ShellRoot {
    id: root

    settings.watchFiles: true

    Binding {
        target: ShellState
        property: "shellRoot"
        value: root
    }

    readonly property var updater: Updater

    FontLoader {}
    ServiceLoader {}
    PluginServicesLoader {}

    Background {}
    DesktopWidgets {}
    WidgetEditorWindow {}
    Drawers {}
    AreaPicker {}
    Lock {
        id: lock
    }

    WidgetShortcuts {}
    Shortcuts {}
    BatteryMonitor {}
    IdleMonitors {
        lock: lock
    }
}
