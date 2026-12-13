pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import qs.utils

Singleton {
    id: root

    property var plugins: []
    property bool scanning: false
    property bool loaded: false

    readonly property string settingsPath: `${Paths.config}/plugins.json`
    readonly property var searchPaths: [Paths.systemPlugins, Paths.builtinPlugins, Paths.plugins]

    signal changed()
    signal rescanFinished()

    function isEnabled(id) {
        const stored = store.data.enabled ?? ({});
        if (stored[id] !== undefined)
            return stored[id] === true;

        const plugin = root.byId(id);
        return plugin?.enabledByDefault === true;
    }

    function byId(id) {
        for (const plugin of root.plugins) {
            if (plugin.id === id)
                return plugin;
        }
        return null;
    }

    function has(id) {
        return root.byId(id) !== null;
    }

    function available() {
        return root.plugins;
    }

    function withSurface(surface) {
        return root.plugins.filter(plugin => {
            if (!Array.isArray(plugin.surfaces) || plugin.surfaces.length === 0)
                return true;
            return plugin.surfaces.includes(surface);
        });
    }

    function enabledFor(surface) {
        return root.withSurface(surface).filter(plugin => root.isEnabled(plugin.id) && Guard.allows(plugin.id) && !root.needsSetup(plugin));
    }

    function setEnabled(id, enabled) {
        if (!root.has(id))
            return;

        const next = Object.assign({}, store.data.enabled ?? ({}));
        next[id] = enabled === true;
        store.patch({ enabled: next });
        root.changed();
    }

    function toggle(id) {
        root.setEnabled(id, !root.isEnabled(id));
    }

    function setting(id, key, fallback) {
        const values = store.data.settings ?? ({});
        const plugin = values[id] ?? ({});
        return plugin[key] !== undefined ? plugin[key] : fallback;
    }

    function setSetting(id, key, value) {
        const settings = Object.assign({}, store.data.settings ?? ({}));
        const plugin = Object.assign({}, settings[id] ?? ({}));
        plugin[key] = value;
        settings[id] = plugin;
        store.patch({ settings: settings });
        root.changed();
    }

    function needsSetup(plugin) {
        if (!plugin || !Array.isArray(plugin.setupCommands) || plugin.setupCommands.length === 0)
            return false;

        for (const command of plugin.setupCommands) {
            if (!root.commandCache[command])
                return true;
        }
        return false;
    }

    property var commandCache: ({})

    function probeCommands() {
        const all = [];
        for (const plugin of root.plugins) {
            for (const command of plugin.setupCommands ?? [])
                all.push(command);
        }

        if (all.length === 0) {
            root.commandCache = ({});
            return;
        }

        probe.command = ["sh", "-c", all.map(c => `command -v '${c}' >/dev/null 2>&1 && echo '${c}=1' || echo '${c}=0'`).join("\n")];
        probe.running = true;
    }

    Process {
        id: probe

        stdout: StdioCollector {
            onStreamFinished: {
                const next = {};
                for (const line of text.trim().split("\n")) {
                    const idx = line.indexOf("=");
                    if (idx > 0)
                        next[line.slice(0, idx)] = line.slice(idx + 1) === "1";
                }
                root.commandCache = next;
                root.changed();
            }
        }
    }

    function rescan() {
        if (root.scanning)
            return;

        root.scanning = true;
        scan.running = true;
    }

    function commit(manifest, dir) {
        if (!manifest || typeof manifest !== "object")
            return;

        const id = String(manifest.id ?? "");
        if (id.length === 0)
            return;

        const entry = manifest.entry ?? ({});
        const plugin = {
            id: id,
            name: String(manifest.name ?? id),
            version: String(manifest.version ?? "0.0.0"),
            api: Number(manifest.api ?? 1),
            author: String(manifest.author ?? ""),
            repository: String(manifest.repository ?? ""),
            license: String(manifest.license ?? ""),
            description: String(manifest.description ?? ""),
            credits: manifest.credits ?? null,
            system: manifest.system === true,
            enabledByDefault: manifest.enabledByDefault === true,
            surfaces: Array.isArray(manifest.surfaces) ? manifest.surfaces : [],
            settings: Array.isArray(manifest.settings) ? manifest.settings : [],
            requires: manifest.requires ?? ({}),
            setup: manifest.setup ?? null,
            setupCommands: Array.isArray(manifest.setup?.commands) ? manifest.setup.commands : [],
            tabIcon: String(manifest.tabIcon ?? ""),
            visibleWhen: String(manifest.visibleWhen ?? ""),
            dir: dir,
            service: entry.service ? `${dir}/${entry.service}` : "",
            tab: entry.tab ? `${dir}/${entry.tab}` : "",
            icon: entry.icon ? `${dir}/${entry.icon}` : "",
            model: entry.model ? `${dir}/${entry.model}` : ""
        };

        const next = root.plugins.filter(p => p.id !== id);
        next.push(plugin);
        next.sort((a, b) => a.name.localeCompare(b.name));
        root.plugins = next;
        root.loaded = true;
        root.changed();
    }

    JsonStore {
        id: store

        path: root.settingsPath
        defaults: ({ enabled: ({}), settings: ({}) })
    }

    Process {
        id: scan

        readonly property int expected: 0

        command: [
            "sh", "-c",
            `mkdir -p '${Paths.plugins}'
            for dir in ${root.searchPaths.map(d => `'${d}'`).join(" ")}; do
                [ -d "$dir" ] || continue
                find "$dir" -mindepth 1 -maxdepth 3 -name manifest.json -type f 2>/dev/null
            done`
        ]

        stdout: StdioCollector {
            id: scanOut

            onStreamFinished: {
                const paths = text.trim().split("\n").filter(p => p.length > 0);
                root.plugins = [];

                for (const path of paths) {
                    const reader = readerComponent.createObject(root, {
                        manifestPath: path
                    });
                    if (!reader)
                        console.warn(`lumen: could not read ${path}`);
                }
            }
        }

        onExited: {
            root.scanning = false;
            root.probeCommands();
            root.rescanFinished();
        }
    }

    Component {
        id: readerComponent

        FileView {
            id: manifestView

            property string manifestPath

            printErrors: false
            watchChanges: false

            onLoaded: {
                let manifest = null;
                try {
                    manifest = JSON.parse(text());
                } catch (e) {
                    console.warn(`lumen: invalid plugin manifest ${manifestPath}`);
                    destroy();
                    return;
                }
                root.commit(manifest, manifestPath.replace(/\/manifest\.json$/, ""));
                destroy();
            }

            onLoadFailed: destroy()

            Component.onCompleted: path = manifestPath
        }
    }

    Process {
        id: watcher

        command: [
            "sh", "-c",
            `mkdir -p '${Paths.plugins}'
            dirs=""
            for dir in ${root.searchPaths.map(d => `'${d}'`).join(" ")}; do
                [ -d "$dir" ] && dirs="$dirs $dir"
            done
            [ -n "$dirs" ] || exit 0
            exec inotifywait -m -r -e create -e delete -e moved_to -e moved_from -e close_write --format '%w%f' $dirs 2>/dev/null`
        ]

        running: true

        stdout: SplitParser {
            onRead: root.scheduleRescan()
        }

        onExited: restartTimer.restart()
    }

    function scheduleRescan() {
        debounce.restart();
    }

    Timer {
        id: debounce

        interval: 400
        onTriggered: root.rescan()
    }

    Timer {
        id: restartTimer

        interval: 3000
        onTriggered: watcher.running = true
    }

    Timer {
        interval: 4000
        repeat: true
        running: root.plugins.some(plugin => root.needsSetup(plugin))
        onTriggered: root.probeCommands()
    }

    Component.onCompleted: root.rescan()
}
