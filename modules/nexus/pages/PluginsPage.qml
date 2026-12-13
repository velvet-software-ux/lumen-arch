import QtQuick
import QtQuick.Layouts
import Quickshell
import Lumen.Config
import Lumen.I18n
import qs.components
import qs.components.controls
import qs.core
import qs.services
import qs.modules.nexus.common

PageBase {
    id: root

    readonly property var plugins: PluginRegistry.plugins

    title: Tr.tr("Plugins")

    function runSetup(id) {
        const terminal = GlobalConfig.general.apps.terminal;
        const command = ["lumen-plugin-setup", id];
        const args = terminal.length > 0 ? [...terminal, "-e", ...command] : command;
        Quickshell.execDetached(args);
    }

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        SectionHeader {
            first: true
            text: Tr.tr("Installed")
        }

        Repeater {
            model: ScriptModel {
                values: root.plugins
            }

            ConnectedRect {
                required property var modelData
                required property int index

                Layout.fillWidth: true
                first: index === 0
                last: index === root.plugins.length - 1
                implicitHeight: row.implicitHeight + Tokens.padding.largeIncreased * 2

                RowLayout {
                    id: row

                    anchors.fill: parent
                    anchors.margins: Tokens.padding.largeIncreased
                    spacing: Tokens.spacing.large

                    StyledRect {
                        Layout.alignment: Qt.AlignTop
                        implicitWidth: Tokens.padding.extraLarge * 1.5
                        implicitHeight: implicitWidth
                        radius: Tokens.rounding.full
                        color: Colours.layer(Colours.palette.m3surfaceContainerHighest, 2)

                        MaterialIcon {
                            anchors.centerIn: parent
                            text: modelData.tabIcon || "extension"
                            color: Colours.palette.m3onSurfaceVariant
                            fontStyle: Tokens.font.icon.medium
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Tokens.spacing.extraSmall

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Tokens.spacing.small

                            StyledText {
                                Layout.fillWidth: true
                                text: modelData.name
                                font: Tokens.font.body.builders.large.weight(Font.Medium).build()
                                color: Colours.palette.m3onSurface
                                elide: Text.ElideRight
                            }

                            StyledText {
                                text: `v${modelData.version}`
                                font: Tokens.font.label.small
                                color: Colours.palette.m3outline
                            }

                            StyledText {
                                visible: PluginRegistry.needsSetup(modelData)
                                text: Tr.tr("Needs setup")
                                font: Tokens.font.label.small
                                color: Colours.palette.m3error
                            }

                            StyledSwitch {
                                checked: PluginRegistry.isEnabled(modelData.id)
                                disabled: PluginRegistry.needsSetup(modelData)
                                onToggled: PluginRegistry.setEnabled(modelData.id, checked)
                            }
                        }

                        StyledText {
                            Layout.fillWidth: true
                            visible: modelData.description !== ""
                            text: modelData.description
                            font: Tokens.font.body.small
                            color: Colours.palette.m3onSurfaceVariant
                            wrapMode: Text.WordWrap
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Tokens.spacing.small

                            StyledText {
                                visible: modelData.author !== ""
                                text: modelData.author
                                font: Tokens.font.label.small
                                color: Colours.palette.m3outline
                            }

                            StyledText {
                                visible: modelData.license !== ""
                                text: modelData.license
                                font: Tokens.font.label.small
                                color: Colours.palette.m3outline
                            }

                            Item {
                                Layout.fillWidth: true
                            }

                            TextButton {
                                visible: PluginRegistry.needsSetup(modelData)
                                text: Tr.tr("Set up")
                                onClicked: root.runSetup(modelData.id)
                            }

                            TextButton {
                                visible: modelData.repository !== ""
                                text: Tr.tr("Repository")
                                onClicked: Quickshell.execDetached(["xdg-open", modelData.repository])
                            }
                        }

                        StyledText {
                            Layout.fillWidth: true
                            visible: modelData.credits !== null
                            text: Tr.tr("Based on %1 by %2").arg(modelData.credits?.basedOn ?? "").arg(modelData.credits?.author ?? "")
                            font: Tokens.font.label.small
                            color: Colours.palette.m3outline
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }

        SectionHeader {
            text: Tr.tr("Quarantined")
            visible: Guard.quarantined.length > 0
        }

        Repeater {
            model: ScriptModel {
                values: Guard.quarantined
            }

            ConnectedRect {
                required property string modelData

                Layout.fillWidth: true
                first: true
                last: true
                implicitHeight: quarantinedRow.implicitHeight + Tokens.padding.largeIncreased * 2

                RowLayout {
                    id: quarantinedRow

                    anchors.fill: parent
                    anchors.margins: Tokens.padding.largeIncreased
                    spacing: Tokens.spacing.large

                    StyledText {
                        Layout.fillWidth: true
                        text: modelData
                        font: Tokens.font.body.small
                        color: Colours.palette.m3error
                        elide: Text.ElideRight
                    }

                    TextButton {
                        text: Tr.tr("Re-enable")
                        onClicked: Guard.reset(modelData)
                    }
                }
            }
        }

        StyledText {
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spacing.large
            visible: root.plugins.length === 0
            horizontalAlignment: Text.AlignHCenter
            text: Tr.tr("No plugins installed")
            font: Tokens.font.body.small
            color: Colours.palette.m3outline
        }
    }
}
