import QtQuick
import qs.core

Item {
    id: root

    property var plugin: null

    readonly property var service: PluginServices.service(root.plugin?.id ?? "")
    readonly property bool ready: loader.status === Loader.Ready

    implicitWidth: root.ready ? loader.item.implicitWidth : 840
    implicitHeight: root.ready ? loader.item.implicitHeight : 420

    Loader {
        id: loader

        anchors.fill: parent
        source: root.plugin?.tab ?? ""

        onLoaded: {
            if (!item)
                return;
            if ("service" in item)
                item.service = Qt.binding(() => root.service);
        }
    }
}
