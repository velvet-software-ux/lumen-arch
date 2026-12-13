pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Lumen
import qs.core

Singleton {
    id: root

    property bool safeMode: false
    property bool reducedEffects: false
    property bool degraded: safeMode || reducedEffects
    property bool bootstrapped: false

    property int stallCount: 0
    property int stallThreshold: 3
    property int stallLimit: 1500

    property var failures: ({})
    property int maxFailures: 3

    readonly property var quarantined: Object.keys(failures).filter(id => failures[id] >= maxFailures)

    function notify(title, message, icon, type) {
        Toaster.toast(title, message, icon ?? "shield", type ?? Toast.Warning);
    }

    function setSafeMode(enabled) {
        root.safeMode = enabled;
        root.reducedEffects = enabled;
        root.bootstrapped = true;
        persist.save({ safeMode: enabled, reducedEffects: enabled });
    }

    function reportFailure(id, reason) {
        const next = Object.assign({}, root.failures);
        next[id] = (next[id] ?? 0) + 1;
        root.failures = next;
        persist.save({ safeMode: root.safeMode, reducedEffects: root.reducedEffects, failures: next });

        if (next[id] === root.maxFailures) {
            root.notify("Widget disabled", `${id}: ${reason}`, "extension_off", Toast.Error);
            root.quarantinedChanged();
        }
    }

    function reportSuccess(id) {
        if (root.failures[id] === undefined)
            return;
        const next = Object.assign({}, root.failures);
        delete next[id];
        root.failures = next;
        persist.save({ safeMode: root.safeMode, reducedEffects: root.reducedEffects, failures: next });
    }

    function allows(id) {
        return !root.safeMode && (root.failures[id] ?? 0) < root.maxFailures;
    }

    function reset(id) {
        if (id === undefined) {
            root.failures = ({});
            persist.save({ safeMode: root.safeMode, reducedEffects: root.reducedEffects, failures: {} });
            return;
        }
        const next = Object.assign({}, root.failures);
        delete next[id];
        root.failures = next;
        persist.save({ safeMode: root.safeMode, reducedEffects: root.reducedEffects, failures: next });
    }

    function enforceBudget() {
        const budget = root.safeMode ? 0 : root.reducedEffects ? 12 : 64;
        return budget;
    }

    onStallCountChanged: {
        if (root.stallCount >= root.stallThreshold && !root.reducedEffects) {
            root.reducedEffects = true;
            persist.save({ safeMode: root.safeMode, reducedEffects: true, failures: root.failures });
            root.notify("Performance guard", "Heavy effects disabled after frame stalls", "speed", Toast.Warning);
        }
    }

    JsonStore {
        id: persist

        path: `${Paths.state}/guard.json`
        defaults: ({ safeMode: false, reducedEffects: false, failures: ({}) })

        onApplied: value => {
            if (root.bootstrapped)
                return;
            root.safeMode = value.safeMode === true;
            root.reducedEffects = value.reducedEffects === true;
            root.failures = value.failures ?? ({});
            root.bootstrapped = true;
        }
    }

    Timer {
        id: heartbeat

        interval: 250
        running: true
        repeat: true
        triggeredOnStart: true

        property double last: Date.now()

        onTriggered: {
            const now = Date.now();
            const drift = now - last - interval;
            last = now;

            if (drift > root.stallLimit) {
                root.stallCount += 1;
                return;
            }

            if (root.stallCount > 0 && drift < 50)
                root.stallCount = Math.max(0, root.stallCount - 1);
        }
    }
}
