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

    title: Tr.tr("Updates")

    Component.onCompleted: Updater.check()

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        // Шапка: что за оболочка и где живёт
        ConnectedRect {
            Layout.fillWidth: true
            first: true
            last: true
            implicitHeight: hero.implicitHeight + Tokens.padding.extraLarge * 2

            RowLayout {
                id: hero

                anchors.fill: parent
                anchors.margins: Tokens.padding.extraLarge
                spacing: Tokens.spacing.large

                StyledRect {
                    Layout.alignment: Qt.AlignTop
                    implicitWidth: Tokens.padding.extraLarge * 2
                    implicitHeight: implicitWidth
                    radius: Tokens.rounding.full
                    color: Qt.alpha(Colours.palette.m3primary, 0.18)

                    MaterialIcon {
                        anchors.centerIn: parent
                        text: "terminal"
                        color: Colours.palette.m3primary
                        fontStyle: Tokens.font.icon.large
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.extraSmall

                    StyledText {
                        Layout.fillWidth: true
                        text: "Lumen"
                        color: Colours.palette.m3onSurface
                        font: Tokens.font.headline.builders.small.build()
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: Tr.tr("Графическая оболочка для Linux")
                        color: Colours.palette.m3onSurfaceVariant
                        font: Tokens.font.body.small
                        elide: Text.ElideRight
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: Tokens.spacing.extraSmall
                        spacing: Tokens.spacing.large

                        Row {
                            spacing: Tokens.spacing.extraSmall

                            MaterialIcon {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "person"
                                color: Colours.palette.m3outline
                                fontStyle: Tokens.font.icon.small
                            }

                            StyledText {
                                anchors.verticalCenter: parent.verticalCenter
                                text: Updater.author
                                color: Colours.palette.m3onSurfaceVariant
                                font: Tokens.font.label.small
                            }
                        }

                        Row {
                            spacing: Tokens.spacing.extraSmall

                            MaterialIcon {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "link"
                                color: Colours.palette.m3outline
                                fontStyle: Tokens.font.icon.small
                            }

                            StyledText {
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.repoLabel()
                                color: Colours.palette.m3primary
                                font: Tokens.font.label.small

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Quickshell.execDetached(["xdg-open", Updater.repository])
                                }
                            }
                        }
                    }
                }
            }
        }

        // Состояние обновления
        SectionHeader {
            text: Tr.tr("Состояние")
        }

        ConnectedRect {
            Layout.fillWidth: true
            first: true
            last: true
            implicitHeight: stateRow.implicitHeight + Tokens.padding.largeIncreased * 2

            RowLayout {
                id: stateRow

                anchors.fill: parent
                anchors.margins: Tokens.padding.largeIncreased
                spacing: Tokens.spacing.large

                StyledRect {
                    Layout.alignment: Qt.AlignTop
                    implicitWidth: Tokens.padding.extraLarge * 1.6
                    implicitHeight: implicitWidth
                    radius: Tokens.rounding.full
                    color: Updater.available
                        ? Qt.alpha(Colours.palette.m3primary, 0.2)
                        : Qt.alpha(Colours.palette.m3outlineVariant, 0.25)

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
                        text: root.stateTitle()
                        color: Updater.available ? Colours.palette.m3primary : Colours.palette.m3onSurface
                        font: Tokens.font.body.builders.large.weight(Font.Medium).build()
                        elide: Text.ElideRight
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: root.stateDetail()
                        color: Colours.palette.m3onSurfaceVariant
                        font: Tokens.font.body.small
                        wrapMode: Text.WordWrap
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

        // Версии
        SectionHeader {
            text: Tr.tr("Версии")
        }

        InfoRow {
            first: true
            icon: "deployed_code"
            label: Tr.tr("Установлено")
            value: Updater.installed || "—"
        }

        InfoRow {
            icon: "cloud_download"
            label: Tr.tr("На GitHub")
            value: Updater.latest || "—"
            iconColour: Updater.available ? Colours.palette.m3primary : Colours.palette.m3onSurfaceVariant
        }

        InfoRow {
            last: true
            icon: "schedule"
            label: Tr.tr("Последняя проверка")
            value: root.checkedText()
        }

        // Последние изменения
        SectionHeader {
            text: Tr.tr("Последние коммиты")
            visible: Updater.commits.length > 0
        }

        Repeater {
            model: ScriptModel {
                values: Updater.commits
            }

            ConnectedRect {
                required property var modelData
                required property int index

                Layout.fillWidth: true
                first: index === 0
                last: index === Updater.commits.length - 1
                implicitHeight: commitRow.implicitHeight + Tokens.padding.medium * 2

                RowLayout {
                    id: commitRow

                    anchors.fill: parent
                    anchors.leftMargin: Tokens.padding.largeIncreased
                    anchors.rightMargin: Tokens.padding.largeIncreased
                    anchors.topMargin: Tokens.padding.medium
                    anchors.bottomMargin: Tokens.padding.medium
                    spacing: Tokens.spacing.medium

                    MaterialIcon {
                        Layout.alignment: Qt.AlignTop
                        text: "commit"
                        color: Colours.palette.m3outline
                        fontStyle: Tokens.font.icon.small
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        StyledText {
                            Layout.fillWidth: true
                            text: modelData.subject
                            color: Colours.palette.m3onSurface
                            font: Tokens.font.body.small
                            elide: Text.ElideRight
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: `${modelData.hash} · ${modelData.date}`
                            color: Colours.palette.m3outline
                            font: Tokens.font.label.small
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }

        StyledText {
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spacing.large
            Layout.leftMargin: Tokens.padding.small
            Layout.bottomMargin: Tokens.padding.extraLarge
            visible: Updater.available
            wrapMode: Text.WordWrap
            text: Tr.tr("Обновление скачает новые файлы, соберёт оболочку и перезапустит её. Пароль может понадобиться, если обновляются плагины с пакетами.")
            color: Colours.palette.m3onSurfaceVariant
            font: Tokens.font.body.small
        }
    }

    function repoLabel() {
        const url = Updater.repository;
        return url.replace(/^https?:\/\/(www\.)?github\.com\//, "").replace(/\.git$/, "");
    }

    function stateTitle() {
        if (Updater.updating)
            return Tr.tr("Обновление…");
        if (Updater.checking)
            return Tr.tr("Проверяю версию…");
        if (Updater.available)
            return Tr.tr("Доступно обновление");
        if (!Updater.checked)
            return Tr.tr("Проверка не выполнялась");
        return Tr.tr("Версия актуальна");
    }

    function stateDetail() {
        if (Updater.available && Updater.latest !== "")
            return Tr.tr("Вышла версия %1, установлена %2").arg(Updater.latest).arg(Updater.installed);
        if (Updater.message !== "")
            return Updater.message;
        return "";
    }

    function checkedText() {
        if (!Updater.checked || Updater.checkedAt === 0)
            return Tr.tr("никогда");

        const diff = Math.floor(Date.now() / 1000) - Updater.checkedAt;
        if (diff < 60)
            return Tr.tr("только что");
        if (diff < 3600)
            return Tr.tr("%1 мин назад").arg(Math.floor(diff / 60));
        if (diff < 86400)
            return Tr.tr("%1 ч назад").arg(Math.floor(diff / 3600));
        return Tr.tr("%1 дн назад").arg(Math.floor(diff / 86400));
    }
}
