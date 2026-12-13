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
    readonly property bool guidanceVisible: root.ready && !root.pods.hasAirPods && !root.pods.hasBattery && !root.pods.schemaUnsupported
    readonly property string podsVariant: root.ready ? (root.pods.isHeadset ? "max" : root.pods.isProSeries ? "pro" : "buds") : "buds"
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

        RowLayout {
            Layout.leftMargin: Tokens.padding.large
            Layout.rightMargin: Tokens.padding.large
            Layout.fillWidth: true
            spacing: Tokens.spacing.large

            AirPodsIcon {
                Layout.alignment: Qt.AlignVCenter
                iconSize: Tokens.font.headline.large.pointSize * 2.2
                color: pods.hasAirPods ? Colours.palette.m3primary : Colours.palette.m3outline
                variant: root.podsVariant
            }

            Column {
                Layout.fillWidth: true
                spacing: Tokens.spacing.extraSmall

                StyledText {
                    text: root.heroTitle()
                    font: Tokens.font.body.builders.large.size(28).weight(Font.DemiBold).build()
                    color: Colours.palette.m3onSurface
                    elide: Text.ElideRight
                }

                StyledText {
                    text: root.heroMeta()
                    font: Tokens.font.body.small
                    color: Colours.palette.m3onSurfaceVariant
                    elide: Text.ElideRight
                }
            }

            StyledText {
                Layout.alignment: Qt.AlignVCenter
                visible: root.modesVisible
                text: Model.noiseModeName(root.pods.noiseMode)
                font: Tokens.font.label.builders.medium.weight(Font.Medium).build()
                color: Colours.palette.m3primary
            }
        }

        StyledText {
            Layout.leftMargin: Tokens.padding.large
            Layout.rightMargin: Tokens.padding.large
            Layout.fillWidth: true
            visible: root.pods.actionStatus !== "" || (root.pods.lastError !== "" && root.pods.daemonReachable)
            text: root.pods.actionStatus !== "" ? root.pods.actionStatus : root.pods.lastError
            color: Colours.palette.m3error
            font: Tokens.font.body.small
            wrapMode: Text.WordWrap
        }

        StyledRect {
            Layout.leftMargin: Tokens.padding.large
            Layout.rightMargin: Tokens.padding.large
            Layout.fillWidth: true
            visible: root.pods.hasBattery
            implicitHeight: batteryColumn.implicitHeight + Tokens.padding.large * 2
            radius: Tokens.rounding.extraLarge
            color: Colours.layer(Colours.palette.m3surfaceContainer, 2)

            ColumnLayout {
                id: batteryColumn

                anchors.fill: parent
                anchors.margins: Tokens.padding.large
                spacing: Tokens.spacing.medium

                StyledText {
                    text: Tr.tr("Battery").toUpperCase()
                    font: Tokens.font.label.builders.small.weight(Font.Medium).letterSpacing(1).build()
                    color: Colours.palette.m3onSurfaceVariant
                }

                BatteryRow {
                    Layout.fillWidth: true
                    visible: root.pods.isHeadset
                    label: Tr.tr("Headphones")
                    level: root.pods.headsetBattery.level
                    charging: root.pods.headsetBattery.charging
                }

                BatteryRow {
                    Layout.fillWidth: true
                    visible: !root.pods.isHeadset
                    label: Tr.tr("Left")
                    level: root.pods.leftPod.level
                    charging: root.pods.leftPod.charging
                    inEar: root.pods.leftPod.inEar
                }

                BatteryRow {
                    Layout.fillWidth: true
                    visible: !root.pods.isHeadset
                    label: Tr.tr("Right")
                    level: root.pods.rightPod.level
                    charging: root.pods.rightPod.charging
                    inEar: root.pods.rightPod.inEar
                }

                BatteryRow {
                    Layout.fillWidth: true
                    visible: !root.pods.isHeadset
                    label: Tr.tr("Case")
                    level: root.pods.caseBattery.level
                    charging: root.pods.caseBattery.charging
                    meta: Model.lidText(root.pods.lidState)
                }
            }
        }

        StyledRect {
            Layout.leftMargin: Tokens.padding.large
            Layout.rightMargin: Tokens.padding.large
            Layout.fillWidth: true
            visible: root.modesVisible
            implicitHeight: modeColumn.implicitHeight + Tokens.padding.large * 2
            radius: Tokens.rounding.extraLarge
            color: Colours.layer(Colours.palette.m3surfaceContainer, 2)

            ColumnLayout {
                id: modeColumn

                anchors.fill: parent
                anchors.margins: Tokens.padding.large
                spacing: Tokens.spacing.small

                StyledText {
                    text: Tr.tr("Listening mode").toUpperCase()
                    font: Tokens.font.label.builders.small.weight(Font.Medium).letterSpacing(1).build()
                    color: Colours.palette.m3onSurfaceVariant
                }

                Repeater {
                    model: root.modes

                    ModeRow {
                        required property var modelData

                        Layout.fillWidth: true
                        mode: modelData
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: Tokens.spacing.small
                    visible: root.adaptiveVisible
                    spacing: Tokens.spacing.medium

                    StyledText {
                        text: Tr.tr("Noise level")
                        font: Tokens.font.body.small
                        color: Colours.palette.m3onSurfaceVariant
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
                        font: Tokens.font.label.small
                        color: Colours.palette.m3onSurface
                    }
                }
            }
        }

        StyledRect {
            Layout.leftMargin: Tokens.padding.large
            Layout.rightMargin: Tokens.padding.large
            Layout.fillWidth: true
            visible: root.caVisible || root.oneBudVisible || root.pods.hasAirPods
            implicitHeight: optionColumn.implicitHeight + Tokens.padding.large * 2
            radius: Tokens.rounding.extraLarge
            color: Colours.layer(Colours.palette.m3surfaceContainer, 2)

            ColumnLayout {
                id: optionColumn

                anchors.fill: parent
                anchors.margins: Tokens.padding.large
                spacing: Tokens.spacing.medium

                StyledText {
                    text: Tr.tr("Options").toUpperCase()
                    font: Tokens.font.label.builders.small.weight(Font.Medium).letterSpacing(1).build()
                    color: Colours.palette.m3onSurfaceVariant
                }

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

                RowLayout {
                    Layout.fillWidth: true
                    visible: root.pods.hasAirPods
                    spacing: Tokens.spacing.medium

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        StyledText {
                            text: Tr.tr("Ear detection")
                            font: Tokens.font.body.medium
                            color: Colours.palette.m3onSurface
                        }

                        StyledText {
                            text: Model.earDetectionName(root.pods.earDetectionBehavior)
                            font: Tokens.font.body.small
                            color: Colours.palette.m3onSurfaceVariant
                        }
                    }

                    IconButton {
                        isRound: true
                        type: IconButton.Tonal
                        icon: "swap_horiz"
                        onClicked: root.pods.cycleEarDetection()
                    }
                }
            }
        }

        StyledText {
            Layout.leftMargin: Tokens.padding.large
            Layout.rightMargin: Tokens.padding.large
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spacing.small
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

    function heroTitle() {
        if (root.pods.modelName !== "")
            return root.pods.modelName;
        if (root.pods.deviceName !== "")
            return root.pods.deviceName;
        return "AirPods";
    }

    function heroMeta() {
        if (root.pods.hasAirPods)
            return root.pods.connected ? Tr.tr("Connected") : Tr.tr("Not connected");
        if (root.pods.schemaUnsupported)
            return Tr.tr("Unsupported status schema");
        if (root.pods.daemonReachable)
            return Tr.tr("Not connected");
        return Tr.tr("The AirPods daemon is not running");
    }

    component BatteryRow: RowLayout {
        id: batteryRow

        property string label: ""
        property int level: Model.LEVEL_UNKNOWN
        property bool charging: false
        property bool inEar: false
        property string meta: ""

        readonly property string metaText: meta !== "" ? meta : Model.podMeta({ charging: batteryRow.charging, inEar: batteryRow.inEar })
        readonly property bool low: level !== Model.LEVEL_UNKNOWN && level <= root.lowBatteryPercent && !charging

        spacing: Tokens.spacing.medium

        StyledText {
            Layout.preferredWidth: Tokens.sizes.dashboard.dateTimeWidth * 0.9
            text: batteryRow.label
            font: Tokens.font.body.small
            color: Colours.palette.m3onSurfaceVariant
            elide: Text.ElideRight
        }

        StyledRect {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            implicitHeight: Tokens.padding.extraSmall + 2
            radius: Tokens.rounding.full
            color: Colours.layer(Colours.palette.m3surfaceContainerHighest, 2)

            StyledRect {
                width: parent.width * Model.levelFraction(batteryRow.level)
                height: parent.height
                radius: parent.radius
                color: batteryRow.low ? Colours.palette.m3error : Colours.palette.m3primary

                Behavior on width {
                    Anim {}
                }
            }
        }

        StyledText {
            Layout.preferredWidth: Tokens.padding.extraLargeIncreased
            horizontalAlignment: Text.AlignRight
            text: Model.levelText(batteryRow.level)
            font: Tokens.font.label.builders.small.weight(Font.Medium).build()
            color: batteryRow.low ? Colours.palette.m3error : Colours.palette.m3onSurface
        }

        StyledText {
            Layout.preferredWidth: Tokens.sizes.dashboard.dateTimeWidth * 0.9
            text: batteryRow.metaText
            font: Tokens.font.label.small
            color: Colours.palette.m3outline
            elide: Text.ElideRight
        }
    }

    component ModeRow: StyledRect {
        id: modeRow

        property int mode: 0

        readonly property bool selected: root.pods.noiseMode === mode

        implicitHeight: modeLabel.implicitHeight + Tokens.padding.small * 2
        radius: Tokens.rounding.large
        color: selected ? Qt.alpha(Colours.palette.m3primary, 0.16) : "transparent"

        StateLayer {
            anchors.fill: parent
            color: Colours.palette.m3primary
            radius: modeRow.radius
            onClicked: root.pods.setNoiseMode(modeRow.mode)
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Tokens.padding.medium
            anchors.rightMargin: Tokens.padding.medium
            spacing: Tokens.spacing.small

            StyledText {
                id: modeLabel

                Layout.fillWidth: true
                text: Model.noiseModeName(modeRow.mode)
                font: Tokens.font.body.medium
                color: modeRow.selected ? Colours.palette.m3primary : Colours.palette.m3onSurface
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
                font: Tokens.font.body.medium
                color: Colours.palette.m3onSurface
                elide: Text.ElideRight
            }

            StyledText {
                Layout.fillWidth: true
                text: toggleRow.caption
                font: Tokens.font.body.small
                color: Colours.palette.m3onSurfaceVariant
                elide: Text.ElideRight
            }
        }

        StyledSwitch {
            checked: toggleRow.checked
            onToggled: toggleRow.toggled()
        }
    }
}
