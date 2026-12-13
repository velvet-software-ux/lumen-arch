pragma Singleton

import QtQuick
import Quickshell
import Lumen
import qs.core
import qs.utils

Singleton {
    id: root

    property bool safeMode: false
    property bool reducedEffects: false
    property bool bootstrapped: false
    property bool bootHealthy: false

    property int bootAttempts: 0
    property int bootAttemptLimit: 3

    property int stallCount: 0
    property int stallThreshold: 3
    property int stallLimit: 1500

    property var failures: ({})
    property int maxFailures: 3

    readonly property var quarantined: Object.keys(root.failures).filter(id => root.failures[id] >= root.maxFailures)
    readonly property bool degraded: root.safeMode || root.reducedEffects

    signal quarantineChanged()

    function persistState() {
        store.save({
            safeMode: root.safeMode,
            reducedEffects: root.reducedEffects,
            failures: root.failures,
            bootAttempts: root.bootAttempts
        });
    }

    function notify(title, message, icon, type) {
        Toaster.toast(title, message, icon ?? "shield", type ?? Toast.Warning);
    }

    function setSafeMode(enabled) {
        root.safeMode = enabled;
        if (enabled)
            root.reducedEffects = true;
        root.persistState();
    }

    function reportFailure(id, reason) {
        if (id.length === 0)
            return;

        const next = Object.assign({}, root.failures);
        const count = (next[id] ?? 0) + 1;
        next[id] = count;
        root.failures = next;
        root.persistState();

        if (count === root.maxFailures) {
            root.notify("Widget disabled", `${id}: ${reason}`, "extension_off", Toast.Error);
            root.quarantineChanged();
        }
    }

    function reportSuccess(id) {
        if (root.failures[id] === undefined)
            return;

        const next = Object.assign({}, root.failures);
        delete next[id];
        root.failures = next;
        root.persistState();
        root.quarantineChanged();
    }

    function allows(id) {
        return !root.safeMode && (root.failures[id] ?? 0) < root.maxFailures;
    }

    function reset(id) {
        const next = Object.assign({}, root.failures);
        if (id === undefined)
            root.failures = ({});
        else
            delete next[id], root.failures = next;

        root.persistState();
        root.quarantineChanged();
    }

    function budget() {
        if (root.safeMode)
            return 0;
        if (root.reducedEffects)
            return 12;
        return 64;
    }

    onStallCountChanged: {
        if (root.stallCount < root.stallThreshold || root.reducedEffects)
            return;

        root.reducedEffects = true;
        root.persistState();
        root.notify("Performance guard", "Heavy effects disabled after frame stalls", "speed", Toast.Warning);
    }

    JsonStore {
        id: store

        path: `${Paths.state}/guard.json`
        defaults: ({ safeMode: false, reducedEffects: false, failures: ({}), bootAttempts: 0 })

        onApplied: value => {
            if (root.bootstrapped)
                return;

            root.failures = value.failures ?? ({});
            root.bootAttempts = Number(value.bootAttempts ?? 0) + 1;
            root.safeMode = value.safeMode === true || root.bootAttempts >= root.bootAttemptLimit;
            root.reducedEffects = value.reducedEffects === true || root.safeMode;
            root.bootstrapped = true;

            if (root.bootAttempts >= root.bootAttemptLimit)
                root.notify("Safe mode", "Shell restarted too often — plugins disabled", "shield", Toast.Error);

            root.persistState();
        }
    }

    Timer {
        interval: 10000
        running: root.bootstrapped && !root.bootHealthy
        onTriggered: {
            root.bootHealthy = true;
            if (root.bootAttempts === 0)
                return;
            root.bootAttempts = 0;
            root.persistState();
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
