import QtQuick
import QtQuick.Layouts
import Lumen.Config
import qs.components
import qs.components.containers
import qs.components.controls
import qs.core
import qs.services

Item {
    id: root

    property string surface: "desktop"
    property string screenName: "*"

    readonly property var available: WidgetRegistry.forSurface(root.surface)

    anchors.fill: parent

    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(Colours.palette.m3scrim, 0.35)
    }

    StyledRect {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.margins: Tokens.padding.large
        width: Math.min(360, parent.width * 0.32)
        radius: Tokens.rounding.extraLarge
        color: Colours.layer(Colours.palette.m3surfaceContainer, 2)

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Tokens.padding.large
            spacing: Tokens.spacing.medium

            RowLayout {
                Layout.fillWidth: true

                StyledText {
                    Layout.fillWidth: true
                    text: "Widgets"
                    color: Colours.palette.m3onSurface
                    font: Tokens.font.title.small
                }

                IconButton {
                    isRound: true
                    type: IconButton.Text
                    icon: "close"
                    onClicked: WidgetEditor.end()
                }
            }

            StyledText {
                Layout.fillWidth: true
                text: `${root.available.length} available`
                color: Colours.palette.m3onSurfaceVariant
                font: Tokens.font.label.small
            }

            StyledFlickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentHeight: list.implicitHeight

                ColumnLayout {
                    id: list

                    width: parent.width
                    spacing: Tokens.spacing.small

                    Repeater {
                        model: root.available

                        delegate: StyledRect {
                            required property var modelData

                            Layout.fillWidth: true
                            implicitHeight: row.implicitHeight + Tokens.padding.medium * 2
                            radius: Tokens.rounding.large
                            color: hover.hovered ? Colours.layer(Colours.palette.m3surfaceContainerHighest, 2) : Colours.layer(Colours.palette.m3surfaceContainerHigh, 2)

                            HoverHandler {
                                id: hover
                            }

                            RowLayout {
                                id: row

                                anchors.fill: parent
                                anchors.margins: Tokens.padding.medium
                                spacing: Tokens.spacing.medium

                                StyledText {
                                    Layout.fillWidth: true
                                    text: modelData.name
                                    color: Colours.palette.m3onSurface
                                    font: Tokens.font.body.medium
                                    elide: Text.ElideRight
                                }

                                IconButton {
                                    isRound: true
                                    type: IconButton.Tonal
                                    icon: "add"
                                    onClicked: WidgetEditor.add(modelData.id)
                                }
                            }
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Tokens.spacing.small

                TextButton {
                    Layout.fillWidth: true
                    text: "Duplicate"
                    enabled: WidgetEditor.selected !== ""
                    onClicked: WidgetEditor.duplicate()
                }

                TextButton {
                    Layout.fillWidth: true
                    text: "Remove"
                    enabled: WidgetEditor.selected !== ""
                    onClicked: WidgetEditor.remove()
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        z: -1
        onClicked: WidgetEditor.end()
    }
}
