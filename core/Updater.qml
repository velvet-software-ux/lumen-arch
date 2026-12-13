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
    property string message: ""
    property string repository: "https://github.com/velvet-software-ux/lumen-arch"
    property string author: "Velvet"
    property var commits: []
    property bool available: false
    property bool checking: false
    property bool updating: false
    property bool checked: false
    property int checkedAt: 0

    property string notifiedVersion: ""

    readonly property string cachePath: `${Paths.cache}/update.json`
    readonly property string statePath: `${Paths.state}/update.json`

    readonly property int checkInterval: 15 * 60 * 1000

    signal changed()
    signal updateApplied()

    function check() {
        if (root.checking || root.updating)
            return;

        root.checking = true;
        checker.running = true;
    }

    function refresh() {
        statusReader.running = true;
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

    function announce() {
        if (!root.available || root.latest === "")
            return;
        if (root.notifiedVersion === root.latest)
            return;

        root.notifiedVersion = root.latest;
        Toaster.toast(Tr.tr("Доступно обновление Lumen"), Tr.tr("Версия %1. Откройте настройки, вкладка Updates.").arg(root.latest), "system_update", Toast.Info);
    }

    function applyState(raw) {
        let parsed = null;
        try {
            parsed = JSON.parse(raw);
        } catch (e) {
            return;
        }

        root.installed = String(parsed.installed ?? "");
        root.latest = String(parsed.latest ?? "");
        root.message = String(parsed.message ?? "");
        root.available = parsed.available === true;
        root.checkedAt = Number(parsed.checked ?? 0);
        root.checked = root.checkedAt > 0;

        if (typeof parsed.repository === "string" && parsed.repository !== "")
            root.repository = parsed.repository;
        if (typeof parsed.author === "string" && parsed.author !== "")
            root.author = parsed.author;
        if (Array.isArray(parsed.commits))
            root.commits = parsed.commits;

        root.changed();
        root.announce();
    }

    Process {
        id: checker

        command: ["lumen-update", "check"]
        running: false

        onExited: {
            root.checking = false;
            root.refresh();
        }
    }

    Process {
        id: statusReader

        command: ["lumen-update", "status"]
        running: false

        stdout: StdioCollector {
            onStreamFinished: root.applyState(text)
        }
    }

    Process {
        id: applier

        command: ["lumen-update", "apply"]
        running: false

        onExited: code => {
            root.updating = false;
            if (code !== 0) {
                root.message = Tr.tr("обновление не удалось");
                root.changed();
                return;
            }
            root.updateApplied();
            root.check();
        }
    }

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

    Component.onCompleted: root.refresh()
}
