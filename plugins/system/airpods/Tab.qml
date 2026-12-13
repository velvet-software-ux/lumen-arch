import QtQuick
import QtQuick.Layouts
import "."
import Lumen.Config
import Lumen.I18n
import "Model.js" as Model
import qs.components
import qs.components.controls
import qs.services

Item {
    id: root

    property var service

    readonly property bool ready: root.service !== null && root.service !== undefined
    readonly property var pods: root.ready ? root.service : Model.emptyService()
    readonly property var modes: root.ready ? root.pods.availableModes() : []
    readonly property bool adaptiveVisible: root.ready && root.pods.hasAirPods && root.pods.supportsAdaptive && root.pods.noiseMode === Model.NOISE_ADAPTIVE
    readonly property bool modesVisible: root.ready && root.pods.hasAirPods && root.modes.length > 0
    readonly property bool caVisible: root.ready && root.pods.hasAirPods && root.pods.supportsConversationalAwareness
    readonly property bool oneBudVisible: root.ready && root.pods.hasAirPods && root.pods.supportsOneBudANC
    readonly property bool batteryVisible: root.ready && root.pods.hasBattery
    readonly property bool anyBattery: root.ready && (root.pods.leftPod.available || root.pods.rightPod.available || root.pods.caseBattery.available || root.pods.headsetBattery.available)
    readonly property bool guidanceVisible: root.ready && !root.pods.hasAirPods && !root.pods.hasBattery && !root.pods.schemaUnsupported
    readonly property string podIcon: root.pods.podIcon.length > 0 ? root.pods.podIcon : "pod3.png"
    readonly property string caseIcon: root.pods.caseIcon.length > 0 ? root.pods.caseIcon : "pod4_case.png"
    readonly property int lowBatteryPercent: 20
    readonly property int adaptiveStepPercent: 5

    implicitWidth: 840
    implicitHeight: layout.implicitHeight

    onServiceChanged: if (root.ready) root.pods.refresh()
    Component.onCompleted: if (root.ready) root.pods.refresh()

    ColumnLayout {
        id: layout

        anchors.fill: parent
        spacing: Tokens.spacing.medium

        StyledText {
            Layout.fillWidth: true
            Layout.topMargin: Tokens.padding.medium
            horizontalAlignment: Text.AlignHCenter
            text: root.title()
            color: Colours.palette.m3onSurface
            font: Tokens.font.headline.builders.medium.build()
            elide: Text.ElideRight
        }

        StyledText {
            Layout.fillWidth: true
            Layout.topMargin: -Tokens.spacing.small
            horizontalAlignment: Text.AlignHCenter
            visible: root.errorText() !== ""
            text: root.errorText()
            color: Colours.palette.m3error
            font: Tokens.font.body.small
            wrapMode: Text.WordWrap
        }

        StyledRect {
            Layout.fillWidth: true
            Layout.leftMargin: Tokens.padding.large
            Layout.rightMargin: Tokens.padding.large
            visible: root.anyBattery
            implicitHeight: podsRow.implicitHeight + Tokens.padding.extraLarge * 2
            radius: Tokens.rounding.extraLarge
            color: Colours.layer(Colours.palette.m3surfaceContainer, 2)

            RowLayout {
                id: podsRow

                anchors.centerIn: parent
                spacing: Tokens.spacing.extraLargeIncreased

                PodCard {
                    visible: root.pods.isHeadset && root.pods.headsetBattery.available
                    source: Qt.resolvedUrl(`assets/${root.podIcon}`)
                    level: root.pods.headsetBattery.level
                    charging: root.pods.headsetBattery.charging
                }

                PodCard {
                    visible: !root.pods.isHeadset && root.pods.leftPod.available
                    source: Qt.resolvedUrl(`assets/${root.podIcon}`)
                    level: root.pods.leftPod.level
                    charging: root.pods.leftPod.charging
                    inEar: root.pods.leftPod.inEar
                    indicator: "L"
                }

                PodCard {
                    visible: !root.pods.isHeadset && root.pods.rightPod.available
                    source: Qt.resolvedUrl(`assets/${root.podIcon}`)
                    level: root.pods.rightPod.level
                    charging: root.pods.rightPod.charging
                    inEar: root.pods.rightPod.inEar
                    indicator: "R"
                    mirrored: true
                }

                PodCard {
                    visible: !root.pods.isHeadset && root.pods.caseBattery.available
                    source: Qt.resolvedUrl(`assets/${root.caseIcon}`)
                    level: root.pods.caseBattery.level
                    charging: root.pods.caseBattery.charging
                }
            }
        }

        StyledText {
            Layout.fillWidth: true
            Layout.leftMargin: Tokens.padding.large
            Layout.rightMargin: Tokens.padding.large
            visible: root.batteryVisible && !root.anyBattery
            horizontalAlignment: Text.AlignHCenter
            text: Tr.tr("Waiting for battery info")
            color: Colours.palette.m3outline
            font: Tokens.font.body.small
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Tokens.padding.large
            Layout.rightMargin: Tokens.padding.large
            visible: root.modesVisible
            spacing: Tokens.spacing.small

            StyledText {
                text: Tr.tr("Noise control").toUpperCase()
                color: Colours.palette.m3onSurfaceVariant
                font: Tokens.font.label.builders.small.weight(Font.Medium).letterSpacing(1).build()
            }

            StyledRect {
                Layout.fillWidth: true
                implicitHeight: modeRow.implicitHeight + Tokens.padding.extraSmall * 2
                radius: Tokens.rounding.full
                color: Colours.layer(Colours.palette.m3surfaceContainer, 2)

                RowLayout {
                    id: modeRow

                    anchors.fill: parent
                    anchors.margins: Tokens.padding.extraSmall
                    spacing: Tokens.spacing.extraSmall

                    Repeater {
                        model: root.modes

                        delegate: ModeButton {
                            required property var modelData

                            Layout.fillWidth: true
                            mode: modelData
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: Tokens.spacing.small
                visible: root.adaptiveVisible
                spacing: Tokens.spacing.medium

                StyledText {
                    text: Tr.tr("Noise level")
                    color: Colours.palette.m3onSurfaceVariant
                    font: Tokens.font.body.small
                }

                StyledSlider {
                    Layout.fillWidth: true
                    from: 0
                    to: 100
                    stepSize: root.adaptiveStepPercent
                    value: root.pods.adaptiveNoiseLevel
                    onMoved: root.pods.setAdaptiveNoiseLevel(value)
                }

                StyledText {
                    Layout.preferredWidth: Tokens.padding.extraLargeIncreased
                    horizontalAlignment: Text.AlignRight
                    text: `${root.pods.adaptiveNoiseLevel}%`
                    color: Colours.palette.m3onSurface
                    font: Tokens.font.label.small
                }
            }
        }

        StyledRect {
            Layout.fillWidth: true
            Layout.leftMargin: Tokens.padding.large
            Layout.rightMargin: Tokens.padding.large
            Layout.bottomMargin: Tokens.padding.large
            visible: root.caVisible || root.oneBudVisible
            implicitHeight: optionColumn.implicitHeight + Tokens.padding.large * 2
            radius: Tokens.rounding.extraLarge
            color: Colours.layer(Colours.palette.m3surfaceContainer, 2)

            ColumnLayout {
                id: optionColumn

                anchors.fill: parent
                anchors.margins: Tokens.padding.large
                spacing: Tokens.spacing.medium

                ToggleRow {
                    Layout.fillWidth: true
                    visible: root.caVisible
                    label: Tr.tr("Conversation Awareness")
                    caption: Tr.tr("Lower the volume when you start talking")
                    checked: root.pods.conversationalAwareness
                    onToggled: root.pods.setConversationalAwareness(!root.pods.conversationalAwareness)
                }

                ToggleRow {
                    Layout.fillWidth: true
                    visible: root.oneBudVisible
                    label: Tr.tr("One-Bud ANC")
                    caption: Tr.tr("Keep noise cancellation on with one pod in")
                    checked: root.pods.oneBudANC
                    onToggled: root.pods.setOneBudANC(!root.pods.oneBudANC)
                }

            }
        }

        StyledText {
            Layout.fillWidth: true
            Layout.leftMargin: Tokens.padding.large
            Layout.rightMargin: Tokens.padding.large
            Layout.bottomMargin: Tokens.padding.large
            visible: root.guidanceVisible
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: root.pods.daemonReachable
                ? Tr.tr("Open the case or connect your AirPods to see battery and listening controls.")
                : Tr.tr("Start the AirPods daemon to see battery and listening controls.")
            color: Colours.palette.m3outline
            font: Tokens.font.body.small
        }
    }

    function title() {
        if (root.pods.modelName !== "")
            return root.pods.modelName;
        if (root.pods.deviceName !== "")
            return root.pods.deviceName;
        return "AirPods";
    }

    function errorText() {
        if (!root.ready)
            return "";
        if (root.pods.actionStatus !== "")
            return root.pods.actionStatus;
        if (root.pods.lastError !== "" && root.pods.daemonReachable)
            return root.pods.lastError;
        return "";
    }

    component ModeButton: StyledRect {
        id: modeButton

        property int mode: 0

        readonly property bool selected: root.pods.noiseMode === mode

        implicitHeight: modeLabel.implicitHeight + Tokens.padding.small * 2
        radius: Tokens.rounding.full
        color: selected ? Colours.palette.m3primary : "transparent"

        Behavior on color {
            CAnim {}
        }

        StateLayer {
            anchors.fill: parent
            color: modeButton.selected ? "transparent" : Colours.palette.m3onSurface
            radius: modeButton.radius
            onClicked: root.pods.setNoiseMode(modeButton.mode)
        }

        StyledText {
            id: modeLabel

            anchors.centerIn: parent
            width: parent.width - Tokens.padding.small * 2
            horizontalAlignment: Text.AlignHCenter
            text: Model.noiseModeName(modeButton.mode)
            color: modeButton.selected ? Colours.palette.m3onPrimary : Colours.palette.m3onSurfaceVariant
            font: Tokens.font.label.builders.medium.weight(modeButton.selected ? Font.Medium : Font.Normal).build()
            elide: Text.ElideRight
        }
    }

    component ToggleRow: RowLayout {
        id: toggleRow

        property string label: ""
        property string caption: ""
        property bool checked: false

        signal toggled()

        spacing: Tokens.spacing.medium

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            StyledText {
                Layout.fillWidth: true
                text: toggleRow.label
                color: Colours.palette.m3onSurface
                font: Tokens.font.body.medium
                elide: Text.ElideRight
            }

            StyledText {
                Layout.fillWidth: true
                text: toggleRow.caption
                color: Colours.palette.m3onSurfaceVariant
                font: Tokens.font.body.small
                elide: Text.ElideRight
            }
        }

        StyledSwitch {
            checked: toggleRow.checked
            onToggled: toggleRow.toggled()
        }
    }
}
