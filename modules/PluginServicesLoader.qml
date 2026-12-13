import QtQuick
import Quickshell
import qs.core

Item {
    id: root

    visible: false
    width: 0
    height: 0

    Repeater {
        model: PluginServices.enabled

        Loader {
            id: serviceLoader

            required property var modelData

            readonly property string pluginId: modelData.id
            readonly property string visibleWhen: modelData.visibleWhen ?? ""

            readonly property bool visibleFlag: {
                if (serviceLoader.visibleWhen.length === 0 || !serviceLoader.item)
                    return true;
                const value = serviceLoader.item[serviceLoader.visibleWhen];
                return value === undefined ? true : value === true;
            }

            asynchronous: true
            source: modelData.service

            onVisibleFlagChanged: PluginServices.bump()

            onLoaded: {
                if (!item)
                    return;

                item.settings = Qt.binding(() => {
                    const values = {};
                    const settings = serviceLoader.modelData.settings ?? [];
                    for (const setting of settings)
                        values[setting.key] = PluginRegistry.setting(serviceLoader.pluginId, setting.key, setting.default);
                    return values;
                });

                PluginServices.register(serviceLoader.pluginId, item);
            }

            onStatusChanged: {
                if (status === Loader.Error)
                    PluginServices.reportFailure(serviceLoader.pluginId, "service failed to load");
            }

            Component.onDestruction: PluginServices.unregister(serviceLoader.pluginId, item)
        }
    }
}
