import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    property string path
    property var defaults: ({})
    property bool readOnly: false
    property bool loaded: false
    property bool valid: true
    property string lastError: ""

    readonly property var value: data
    readonly property string directory: root.path.replace(/\/[^\/]*$/, "")

    property var data: ({})

    signal applied(var value)
    signal rejected(string reason)

    function deepMerge(base, patch) {
        if (patch === undefined || patch === null)
            return base;

        if (typeof base !== "object" || base === null || Array.isArray(base))
            return patch;

        const out = {};
        for (const key in base)
            out[key] = base[key];

        for (const key in patch) {
            const b = base[key];
            const p = patch[key];
            const mergeable = b !== undefined && typeof b === "object" && b !== null && !Array.isArray(b) && typeof p === "object" && p !== null && !Array.isArray(p);
            out[key] = mergeable ? deepMerge(b, p) : p;
        }

        return out;
    }

    function apply(raw) {
        let parsed;
        try {
            parsed = raw.trim().length > 0 ? JSON.parse(raw) : {};
        } catch (e) {
            root.valid = false;
            root.lastError = String(e);
            root.rejected(String(e));
            return false;
        }

        root.valid = true;
        root.lastError = "";
        root.data = root.deepMerge(root.defaults, parsed);
        root.loaded = true;
        root.applied(root.data);
        return true;
    }

    function save(next) {
        if (root.readOnly)
            return false;

        root.data = next;
        view.setText(JSON.stringify(next, null, 4) + "\n");
        return true;
    }

    function patch(changes) {
        return root.save(root.deepMerge(root.data, changes));
    }

    function reload() {
        view.reload();
    }

    Process {
        id: prepare

        command: ["mkdir", "-p", root.directory]
        running: false

        onExited: {
            if (root.path.length > 0)
                view.reload();
        }
    }

    Component.onCompleted: prepare.running = true

    FileView {
        id: view

        path: root.path
        watchChanges: !root.readOnly
        atomicWrites: true
        printErrors: false
        blockWrites: root.readOnly

        onLoaded: root.apply(view.text())
        onFileChanged: root.apply(view.text())

        onSaved: root.applied(root.data)

        onSaveFailed: error => {
            root.valid = false;
            root.lastError = FileViewError.toString(error);
            root.rejected(root.lastError);
        }

        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound) {
                root.apply("{}");
                if (!root.readOnly)
                    root.save(root.data);
                return;
            }

            root.valid = false;
            root.lastError = FileViewError.toString(error);
            root.rejected(root.lastError);
        }
    }
}
