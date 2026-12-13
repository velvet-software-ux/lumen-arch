pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Lumen.Models
import qs.core
import qs.utils

Singleton {
    id: root

    property var widgets: []
    property var paths: []
    property bool scanning: false
    property int generation: 0

    readonly property var sources: [Paths.systemWidgets, Paths.builtinWidgets, Paths.widgets]
    readonly property var ids: widgets.map(w => w.id)

    signal rescanned()

    function byId(id) {
        for (const widget of root.widgets) {
            if (widget.id === id)
                return widget;
        }
        return null;
    }

    function has(id) {
        return root.byId(id) !== null;
    }

    function compatible(widget, surface) {
        if (!widget)
            return false;
        if (!Array.isArray(widget.surfaces) || widget.surfaces.length === 0)
            return true;
        return widget.surfaces.includes(surface);
    }

    function forSurface(surface) {
        return root.widgets.filter(w => root.compatible(w, surface));
    }

    function rescan() {
        if (root.scanning)
            return;
        root.scanning = true;
        root.generation += 1;
        scan.running = true;
    }

    function commit(manifest, dir) {
        if (!manifest || typeof manifest !== "object")
            return;

        const id = String(manifest.id ?? "");
        if (id.length === 0)
            return;

        const entry = manifest.entry ?? "Widget.qml";
        const normalised = {
            id: id,
            name: String(manifest.name ?? id),
            description: String(manifest.description ?? ""),
            version: String(manifest.version ?? "0.0.0"),
            author: String(manifest.author ?? ""),
            api: Number(manifest.api ?? 1),
            entry: entry,
            dir: dir,
            source: `${dir}/${entry}`,
            surfaces: Array.isArray(manifest.surfaces) ? manifest.surfaces : [],
            sizes: Array.isArray(manifest.sizes) ? manifest.sizes : ["small"],
            defaults: manifest.defaults ?? ({}),
            schema: manifest.schema ?? ({}),
            builtin: !dir.startsWith(Paths.widgets)
        };

        const next = root.widgets.filter(w => w.id !== id);
        next.push(normalised);
        next.sort((a, b) => a.name.localeCompare(b.name));
        root.widgets = next;
    }

    onWidgetsChanged: root.rescanned()

    Process {
        id: scan

        command: [
            "sh", "-c",
            `for dir in ${root.sources.map(d => `'${d}'`).join(" ")}; do
                [ -d "$dir" ] || continue
                find "$dir" -mindepth 2 -maxdepth 4 -name manifest.json -type f 2>/dev/null
            done`
        ]

        stdout: StdioCollector {
            onStreamFinished: {
                root.paths = text.trim().split("\n").filter(p => p.length > 0);
                root.widgets = [];
            }
        }

        onExited: root.scanning = false
    }

    Instantiator {
        model: root.paths

        delegate: FileView {
            required property string modelData

            path: modelData
            printErrors: false
            blockLoading: false

            onLoaded: {
                let manifest = null;
                try {
                    manifest = JSON.parse(text());
                } catch (e) {
                    console.warn(`lumen: invalid widget manifest ${path}`);
                    return;
                }
                root.commit(manifest, path.replace(/\/manifest\.json$/, ""));
            }
        }

        onObjectAdded: (index, object) => object.reload()
    }

    Component.onCompleted: root.rescan()
}
