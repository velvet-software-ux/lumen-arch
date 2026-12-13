import QtQuick
import QtQuick.Layouts
import Lumen.Config
import Lumen.I18n
import qs.components
import qs.services

Item {
    id: root

    property var config: ({})
    property string surface: ""

    readonly property bool showSeconds: config.showSeconds ?? false
    readonly property bool showDate: config.showDate ?? true
    readonly property bool use24Hour: config.use24Hour ?? true
    readonly property bool vertical: config.vertical ?? false
    readonly property real scale: Math.min(width / 220, height / 110)

    ColumnLayout {
        anchors.centerIn: parent
        spacing: 0

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: Tokens.spacing.extraSmall

            StyledText {
                text: Time.format(root.use24Hour ? "HH" : "hh")
                color: Colours.palette.m3primary
                font: Tokens.font.clock.size(Math.max(14, 44 * root.scale)).weight(Font.Bold).build()
            }

            StyledText {
                Layout.alignment: Qt.AlignVCenter
                text: ":"
                color: Colours.palette.m3tertiary
                opacity: 0.8
                font: Tokens.font.clock.size(Math.max(14, 44 * root.scale)).build()
            }

            StyledText {
                text: Time.format("mm")
                color: Colours.palette.m3secondary
                font: Tokens.font.clock.size(Math.max(14, 44 * root.scale)).weight(Font.Bold).build()
            }

            Loader {
                Layout.alignment: Qt.AlignBottom
                active: root.showSeconds
                visible: active

                sourceComponent: StyledText {
                    Layout.bottomMargin: 6 * root.scale
                    text: Time.format("ss")
                    color: Colours.palette.m3secondary
                    opacity: 0.8
                    font: Tokens.font.clock.size(Math.max(8, 20 * root.scale)).build()
                }
            }

            Loader {
                Layout.alignment: Qt.AlignBottom
                active: !root.use24Hour
                visible: active

                sourceComponent: StyledText {
                    Layout.bottomMargin: 6 * root.scale
                    text: Time.amPmStr
                    color: Colours.palette.m3tertiary
                    font: Tokens.font.clock.size(Math.max(8, 18 * root.scale)).weight(Font.Medium).build()
                }
            }
        }

        Loader {
            Layout.alignment: Qt.AlignHCenter
            active: root.showDate
            visible: active

            sourceComponent: StyledText {
                text: Time.format("dddd, d MMMM")
                color: Colours.palette.m3onSurfaceVariant
                font: Tokens.font.label.builders.small.size(Math.max(8, 12 * root.scale)).build()
            }
        }
    }
}
