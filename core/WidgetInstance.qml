import QtQuick
import Quickshell
import Lumen.Config
import qs.core
import qs.utils
import qs.components
import qs.services

Item {
    id: root

    property var placement: null
    property string surface: ""
    property int loadTimeout: 4000
    property bool interactive: true

    readonly property string widgetId: placement?.widget ?? ""
    readonly property var manifest: WidgetRegistry.byId(root.widgetId)
    readonly property bool available: root.manifest !== null
    readonly property bool enabled: (placement?.enabled ?? true) && root.available
    readonly property bool permitted: Guard.allows(root.widgetId)
    readonly property bool failed: loader.status === Loader.Error || timedOut
    readonly property bool active: root.enabled && root.permitted && !root.timedOut

    property bool timedOut: false
    property string failure: ""

    signal widgetFailed(string reason)

    clip: true

    function fail(reason) {
        if (root.failure === reason)
            return;
        root.failure = reason;
        Guard.reportFailure(root.widgetId, reason);
        root.widgetFailed(reason);
    }

    function reload() {
        root.timedOut = false;
        root.failure = "";
        loader.active = false;
        loader.active = Qt.binding(() => root.active);
        Guard.reportSuccess(root.widgetId);
    }

    Loader {
        id: loader

        anchors.fill: parent
        asynchronous: true
        active: root.active

        source: root.manifest?.source ?? ""

        onLoaded: {
            if (!item)
                return;
            root.failure = "";

            if ("config" in item)
                item.config = Qt.binding(() => root.placement?.config ?? ({}));
            if ("placement" in item)
                item.placement = Qt.binding(() => root.placement);
            if ("surface" in item)
                item.surface = Qt.binding(() => root.surface);
            if ("interactive" in item)
                item.interactive = Qt.binding(() => root.interactive);
        }

        onStatusChanged: {
            if (status === Loader.Error)
                root.fail("failed to load");
            else if (status === Loader.Ready)
                timeout.stop();
        }
    }

    Timer {
        id: timeout

        interval: root.loadTimeout
        running: loader.status === Loader.Loading
        onTriggered: {
            if (loader.status === Loader.Loading) {
                root.timedOut = true;
                root.fail("load timeout");
            }
        }
    }

    Loader {
        anchors.fill: parent
        active: root.failed || !root.available || !root.permitted

        sourceComponent: StyledRect {
            radius: Tokens.rounding.medium
            color: Qt.alpha(Colours.palette.m3error, 0.12)

            Column {
                anchors.centerIn: parent
                spacing: Tokens.spacing.small
                width: parent.width - Tokens.padding.large * 2

                StyledText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.available ? (root.permitted ? "Widget unavailable" : "Widget disabled") : "Widget missing"
                    color: Colours.palette.m3error
                    font: Tokens.font.body.small
                    elide: Text.ElideRight
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                }

                StyledText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.widgetId
                    color: Colours.palette.m3onSurfaceVariant
                    font: Tokens.font.label.small
                    elide: Text.ElideRight
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                }
            }
        }
    }
}
