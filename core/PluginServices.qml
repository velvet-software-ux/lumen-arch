pragma Singleton

import QtQuick
import Quickshell
import qs.core
import qs.utils

Singleton {
    id: root

    property var services: ({})
    property var failures: ({})

    property int revision: 0

    readonly property var enabled: PluginRegistry.enabledFor("dashboard")

    signal changed()

    function service(id) {
        return root.services[id] ?? null;
    }

    function register(id, item) {
        const next = Object.assign({}, root.services);
        next[id] = item;
        root.services = next;
        root.changed();
    }

    function unregister(id, item) {
        if (root.services[id] !== item)
            return;
        const next = Object.assign({}, root.services);
        delete next[id];
        root.services = next;
        root.changed();
    }

    function bump() {
        root.revision += 1;
    }

    function reportFailure(id, reason) {
        Guard.reportFailure(id, reason);
        const next = Object.assign({}, root.failures);
        next[id] = reason;
        root.failures = next;
    }

    function clearFailure(id) {
        if (root.failures[id] === undefined)
            return;
        const next = Object.assign({}, root.failures);
        delete next[id];
        root.failures = next;
    }
}
