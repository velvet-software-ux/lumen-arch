pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Lumen
import Lumen.I18n
import qs.components
import qs.core
import qs.utils

Singleton {
    id: root

    property string installed: ""
    property string latest: ""
    property string date: ""
    property string message: ""
    property bool available: false
    property bool checking: false
    property bool updating: false
    property bool checked: false

    readonly property string cachePath: `${Paths.cache}/update.json`
    readonly property string statePath: `${Paths.state}/update.json`

    property string notifiedVersion: ""

    signal changed()
    signal updateApplied()

    function check() {
        if (root.checking || root.updating)
            return;

        root.checking = true;
        checker.running = true;
    }

    function apply() {
        if (root.updating)
            return;

        root.updating = true;
        applier.running = true;
    }

    function applyFromTerminal() {
        const terminal = GlobalConfig.general.apps.terminal;
        const command = ["lumen-update", "apply"];
        const args = terminal.length > 0 ? [...terminal, "-e", ...command] : command;
        Quickshell.execDetached(args);
    }

    function readState(raw) {
        let parsed = null;
        try {
            parsed = JSON.parse(raw);
        } catch (e) {
            return;
        }

        root.installed = String(parsed.installed ?? "");
        root.latest = String(parsed.latest ?? "");
        root.date = String(parsed.date ?? "");
        root.message = String(parsed.message ?? "");
        root.available = parsed.available === true;
        root.checked = Number(parsed.checked ?? 0) > 0;
        root.changed();
        root.announce();
    }

    function announce() {
        if (!root.available || root.latest === "")
            return;
        if (root.notifiedVersion === root.latest)
            return;

        root.notifiedVersion = root.latest;
        Toaster.toast(Tr.tr("Доступно обновление Lumen"), Tr.tr("Версия %1. Откройте настройки, вкладка Updates.").arg(root.latest), "system_update", Toast.Info);
    }

    FileView {
        id: cacheView

        path: root.cachePath
        watchChanges: true
        printErrors: false

        onLoaded: root.readState(text())
        onFileChanged: reload()
    }

    Process {
        id: checker

        command: ["lumen-update", "check"]
        running: false

        onExited: {
            root.checking = false;
            cacheView.reload();
        }
    }

    Process {
        id: applier

        command: ["lumen-update", "apply"]
        running: false

        onExited: code => {
            root.updating = false;
            if (code !== 0) {
                root.message = "обновление не удалось";
                root.changed();
                return;
            }
            root.updateApplied();
            root.check();
        }
    }

    // Фоновая проверка редкая: чаще всего версию ловят при запуске
    // оболочки и при открытии вкладки Updates, а не фоновым опросом.
    readonly property int checkInterval: 15 * 60 * 1000

    Timer {
        id: periodic

        interval: root.checkInterval + Math.floor(Math.random() * 120000)
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            root.check();
            interval = root.checkInterval + Math.floor(Math.random() * 120000);
        }
    }
}
