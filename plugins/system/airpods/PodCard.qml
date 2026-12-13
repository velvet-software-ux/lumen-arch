import QtQuick
import QtQuick.Layouts
import Lumen.Config
import qs.components
import qs.services

Item {
    id: root

    property url source
    property int level: -1
    property bool charging: false
    property bool inEar: true
    property string indicator: ""
    property bool mirrored: false
    property real iconSize: 96

    implicitWidth: Math.max(iconSize, meter.implicitWidth)
    implicitHeight: column.implicitHeight

    ColumnLayout {
        id: column

        anchors.horizontalCenter: parent.horizontalCenter
        spacing: Tokens.spacing.small

        Image {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: root.iconSize
            Layout.preferredHeight: root.iconSize
            source: root.source
            fillMode: Image.PreserveAspectFit
            mipmap: true
            mirror: root.mirrored
            opacity: root.inEar ? 1 : 0.45
            visible: status === Image.Ready

            Behavior on opacity {
                Anim {}
            }
        }

        StyledRect {
            id: meter

            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: root.iconSize * 0.72
            implicitHeight: Tokens.padding.extraSmall + 4
            radius: Tokens.rounding.full
            color: Colours.layer(Colours.palette.m3surfaceContainerHighest, 3)

            StyledRect {
                width: parent.width * (root.level < 0 ? 0 : Math.max(0, Math.min(100, root.level)) / 100)
                height: parent.height
                radius: parent.radius
                color: {
                    if (root.charging)
                        return Colours.palette.m3tertiary;
                    if (root.level >= 0 && root.level <= 20)
                        return Colours.palette.m3error;
                    return Colours.palette.m3primary;
                }

                Behavior on width {
                    Anim {}
                }
            }
        }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: Tokens.spacing.extraSmall

            StyledText {
                visible: root.indicator !== ""
                text: root.indicator
                color: Colours.palette.m3onSurfaceVariant
                font: Tokens.font.label.builders.small.weight(Font.Medium).build()
            }

            StyledText {
                text: root.level < 0 ? "--" : `${root.level}%`
                color: Colours.palette.m3onSurface
                font: Tokens.font.label.builders.medium.weight(Font.Medium).build()
            }

            MaterialIcon {
                visible: root.charging
                text: "bolt"
                color: Colours.palette.m3tertiary
                fontStyle: Tokens.font.icon.small
            }
        }
    }
}
