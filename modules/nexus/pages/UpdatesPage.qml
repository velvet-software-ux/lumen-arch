import QtQuick
import QtQuick.Layouts
import Lumen.Config
import Lumen.I18n
import qs.components
import qs.components.controls
import qs.core
import qs.services
import qs.modules.nexus.common

PageBase {
    id: root

    title: Tr.tr("Updates")

    Component.onCompleted: Updater.check()

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        SectionHeader {
            first: true
            text: Tr.tr("Shell")
        }

        ConnectedRect {
            Layout.fillWidth: true
            first: true
            last: true
            implicitHeight: statusRow.implicitHeight + Tokens.padding.largeIncreased * 2

            RowLayout {
                id: statusRow

                anchors.fill: parent
                anchors.margins: Tokens.padding.largeIncreased
                spacing: Tokens.spacing.large

                StyledRect {
                    Layout.alignment: Qt.AlignTop
                    implicitWidth: Tokens.padding.extraLarge * 1.5
                    implicitHeight: implicitWidth
                    radius: Tokens.rounding.full
                    color: Updater.available
                        ? Qt.alpha(Colours.palette.m3primary, 0.2)
                        : Colours.layer(Colours.palette.m3surfaceContainerHighest, 2)

                    MaterialIcon {
                        anchors.centerIn: parent
                        text: Updater.available ? "arrow_circle_up" : "check_circle"
                        color: Updater.available ? Colours.palette.m3primary : Colours.palette.m3onSurfaceVariant
                        fontStyle: Tokens.font.icon.medium
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.extraSmall

                    StyledText {
                        Layout.fillWidth: true
                        text: Updater.available
                            ? Tr.tr("Доступно обновление")
                            : (Updater.checked ? Tr.tr("Версия актуальна") : Tr.tr("Проверка не выполнялась"))
                        color: Updater.available ? Colours.palette.m3primary : Colours.palette.m3onSurface
                        font: Tokens.font.body.builders.large.weight(Font.Medium).build()
                        elide: Text.ElideRight
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: root.versionsText()
                        color: Colours.palette.m3onSurfaceVariant
                        font: Tokens.font.body.small
                        elide: Text.ElideRight
                    }

                    StyledText {
                        Layout.fillWidth: true
                        visible: Updater.message !== "" && !Updater.available
                        text: Updater.message
                        color: Colours.palette.m3outline
                        font: Tokens.font.label.small
                        elide: Text.ElideRight
                    }
                }

                CircularIndicator {
                    Layout.alignment: Qt.AlignVCenter
                    visible: Updater.checking || Updater.updating
                    running: visible
                    implicitSize: Tokens.padding.extraLarge
                }

                TextButton {
                    Layout.alignment: Qt.AlignVCenter
                    visible: !Updater.checking && !Updater.updating
                    text: Tr.tr("Проверить")
                    onClicked: Updater.check()
                }

                TextButton {
                    Layout.alignment: Qt.AlignVCenter
                    visible: Updater.available && !Updater.checking && !Updater.updating
                    text: Tr.tr("Обновить")
                    onClicked: Updater.applyFromTerminal()
                }
            }
        }

        StyledText {
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spacing.large
            Layout.leftMargin: Tokens.padding.small
            visible: Updater.available
            wrapMode: Text.WordWrap
            text: Tr.tr("Обновление скачает новые файлы, соберёт оболочку и перезапустит её. Пароль может понадобиться, если обновляются плагины с пакетами.")
            color: Colours.palette.m3onSurfaceVariant
            font: Tokens.font.body.small
        }
    }

    function versionsText() {
        if (Updater.installed === "")
            return Tr.tr("Версия неизвестна");

        if (Updater.available && Updater.latest !== "")
            return `${Updater.installed} → ${Updater.latest}`;

        return Updater.date !== "" ? `${Updater.installed}, ${Updater.date}` : Updater.installed;
    }
}
