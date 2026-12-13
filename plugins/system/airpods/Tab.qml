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
    readonly property int adaptiveStepPercent: 5
    readonly property real cardSize: 320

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

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Tokens.padding.large
            Layout.rightMargin: Tokens.padding.large
            Layout.preferredHeight: root.cardSize
            spacing: Tokens.spacing.medium

            StyledRect {
                Layout.preferredWidth: root.cardSize
                Layout.fillHeight: true
                radius: Tokens.rounding.extraLarge
                color: Colours.layer(Colours.palette.m3surfaceContainer, 2)

                RowLayout {
                    anchors.centerIn: parent
                    spacing: Tokens.spacing.large

                    PodCard {
                        visible: root.pods.isHeadset && root.pods.headsetBattery.available
                        source: Qt.resolvedUrl(`assets/${root.podIcon}`)
                        level: root.pods.headsetBattery.level
                        charging: root.pods.headsetBattery.charging
                        iconSize: 84
                    }

                    PodCard {
                        visible: !root.pods.isHeadset && root.pods.leftPod.available
                        source: Qt.resolvedUrl(`assets/${root.podIcon}`)
                        level: root.pods.leftPod.level
                        charging: root.pods.leftPod.charging
                        inEar: root.pods.leftPod.inEar
                        indicator: "L"
                        iconSize: 84
                    }

                    PodCard {
                        visible: !root.pods.isHeadset && root.pods.rightPod.available
                        source: Qt.resolvedUrl(`assets/${root.podIcon}`)
                        level: root.pods.rightPod.level
                        charging: root.pods.rightPod.charging
                        inEar: root.pods.rightPod.inEar
                        indicator: "R"
                        mirrored: true
                        iconSize: 84
                    }

                    PodCard {
                        visible: !root.pods.isHeadset && root.pods.caseBattery.available
                        source: Qt.resolvedUrl(`assets/${root.caseIcon}`)
                        level: root.pods.caseBattery.level
                        charging: root.pods.caseBattery.charging
                        iconSize: 84
                    }
                }

                StyledText {
                    anchors.centerIn: parent
                    visible: root.batteryVisible && !root.anyBattery
                    horizontalAlignment: Text.AlignHCenter
                    text: Tr.tr("Waiting for battery info")
                    color: Colours.palette.m3outline
                    font: Tokens.font.body.small
                }
            }

            StyledRect {
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: root.modesVisible
                radius: Tokens.rounding.extraLarge
                color: Colours.layer(Colours.palette.m3surfaceContainer, 2)

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Tokens.padding.large
                    spacing: Tokens.spacing.extraSmall

                    StyledText {
                        Layout.bottomMargin: Tokens.spacing.extraSmall
                        text: Tr.tr("Noise control").toUpperCase()
                        color: Colours.palette.m3onSurfaceVariant
                        font: Tokens.font.label.builders.small.weight(Font.Medium).letterSpacing(1).build()
                    }

                    Repeater {
                        model: root.modes

                        delegate: ModeRow {
                            required property var modelData

                            Layout.fillWidth: true
                            mode: modelData
                        }
                    }

                    StyledText {
                        Layout.fillWidth: true
                        visible: !root.modesVisible
                        wrapMode: Text.WordWrap
                        text: Tr.tr("This model has no listening modes")
                        color: Colours.palette.m3outline
                        font: Tokens.font.body.small
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: Tokens.spacing.extraSmall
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

                    Item {
                        Layout.fillHeight: true
                    }

                    StyledRect {
                        Layout.fillWidth: true
                        implicitHeight: 1
                        visible: root.caVisible || root.oneBudVisible
                        color: Qt.alpha(Colours.palette.m3outlineVariant, 0.4)
                    }

                    ToggleRow {
                        Layout.fillWidth: true
                        visible: root.caVisible
                        label: Tr.tr("Conversation Awareness")
                        checked: root.pods.conversationalAwareness
                        onToggled: root.pods.setConversationalAwareness(!root.pods.conversationalAwareness)
                    }

                    ToggleRow {
                        Layout.fillWidth: true
                        visible: root.oneBudVisible
                        label: Tr.tr("One-Bud ANC")
                        checked: root.pods.oneBudANC
                        onToggled: root.pods.setOneBudANC(!root.pods.oneBudANC)
                    }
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

    component ModeRow: StyledRect {
        id: modeRow

        property int mode: 0

        readonly property bool selected: root.pods.noiseMode === mode

        implicitHeight: modeLabel.implicitHeight + Tokens.padding.small
        radius: Tokens.rounding.large
        color: selected ? Qt.alpha(Colours.palette.m3primary, 0.18) : "transparent"

        Behavior on color {
            CAnim {}
        }

        StateLayer {
            anchors.fill: parent
            color: Colours.palette.m3primary
            radius: modeRow.radius
            onClicked: root.pods.setNoiseMode(modeRow.mode)
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Tokens.padding.large
            anchors.rightMargin: Tokens.padding.large
            spacing: Tokens.spacing.small

            StyledText {
                id: modeLabel

                Layout.fillWidth: true
                text: Model.noiseModeName(modeRow.mode)
                color: modeRow.selected ? Colours.palette.m3primary : Colours.palette.m3onSurfaceVariant
                font: Tokens.font.body.builders.small.weight(modeRow.selected ? Font.Medium : Font.Normal).build()
                elide: Text.ElideRight
            }

            MaterialIcon {
                visible: modeRow.selected
                text: "check"
                color: Colours.palette.m3primary
                fontStyle: Tokens.font.icon.small
            }
        }
    }

    component ToggleRow: RowLayout {
        id: toggleRow

        property string label: ""
        property bool checked: false

        signal toggled()

        spacing: Tokens.spacing.medium

        StyledText {
            Layout.fillWidth: true
            text: toggleRow.label
            color: Colours.palette.m3onSurface
            font: Tokens.font.body.small
            elide: Text.ElideRight
        }

        StyledSwitch {
            checked: toggleRow.checked
            onToggled: toggleRow.toggled()
        }
    }
}
