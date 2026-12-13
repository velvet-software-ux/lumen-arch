import QtQuick
import Lumen.Components
import Lumen.Config
import Lumen.I18n
import qs.components
import qs.components.controls
import qs.components.widgets
import qs.services

Item {
    id: root

    property var config: ({})
    property string surface: ""

    readonly property bool showControls: config.showControls ?? true
    readonly property bool showAlbum: config.showAlbum ?? true
    readonly property var player: Players.active
    readonly property real progress: {
        const active = root.player;
        return active?.length ? (active.position % active.length) / active.length : 0;
    }

    Behavior on progress {
        Anim {
            type: Anim.StandardLarge
        }
    }

    Timer {
        running: root.player?.isPlaying ?? false
        interval: 1000
        triggeredOnStart: true
        repeat: true
        onTriggered: root.player?.positionChanged()
    }

    ServiceRef {
        service: Audio.beatTracker
    }

    CircularProgress {
        id: prog

        anchors.centerIn: cover
        implicitSize: cover.width + Tokens.spacing.extraSmall + thickness * 2
        fgColour: Colours.palette.m3primary
        strokeWidth: Math.max(2, cover.width * 0.02)
        startAngle: -90 - sweepAngle / 2
        sweepAngle: 300
        value: root.progress
        wavy: true
        waveFrequency: 8
        waveDuration: 2000
        wavePaused: !(root.player?.isPlaying ?? false)
    }

    CoverArt {
        id: cover

        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(parent.width, parent.height * 0.55)
        implicitHeight: width
    }

    Column {
        id: details

        anchors.top: cover.bottom
        anchors.topMargin: Tokens.spacing.medium
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: Tokens.spacing.extraSmall

        StyledText {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: (root.player?.trackTitle ?? Tr.tr("No media")) || Tr.tr("Unknown title")
            color: Colours.palette.m3primary
            font: Tokens.font.title.small
            elide: Text.ElideRight
        }

        StyledText {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            visible: root.showAlbum
            text: (root.player?.trackAlbum ?? Tr.tr("No media")) || Tr.tr("Unknown album")
            color: Colours.palette.m3outline
            font: Tokens.font.body.small
            elide: Text.ElideRight
        }

        StyledText {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: (root.player?.trackArtist ?? Tr.tr("No media")) || Tr.tr("Unknown artist")
            color: Colours.palette.m3secondary
            font: Tokens.font.body.small
            elide: Text.ElideRight
        }
    }

    ButtonRow {
        id: controls

        visible: root.showControls
        anchors.top: details.bottom
        anchors.topMargin: Tokens.spacing.medium
        anchors.left: parent.left
        anchors.right: parent.right

        spacing: Tokens.spacing.extraSmall

        IconButton {
            type: IconButton.Tonal
            icon: "skip_previous"
            isRound: true
            shapeMorph: true
            disabled: !(root.player?.canGoPrevious ?? false)
            onClicked: root.player?.previous()
        }

        IconButton {
            fillWidth: true
            icon: (root.player?.isPlaying ?? false) ? "pause" : "play_arrow"
            isRound: true
            shapeMorph: true
            checked: root.player?.isPlaying ?? false
            disabled: !(root.player?.canTogglePlaying ?? false)
            onClicked: root.player?.togglePlaying()
        }

        IconButton {
            type: IconButton.Tonal
            icon: "skip_next"
            isRound: true
            shapeMorph: true
            disabled: !(root.player?.canGoNext ?? false)
            onClicked: root.player?.next()
        }
    }
}
