import QtQuick
import QtQuick.Layouts
import Lumen.Config
import Lumen.Services
import qs.components
import qs.components.controls
import qs.services

Item {
    id: root

    property var config: ({})
    property string surface: ""

    readonly property bool showCpu: config.showCpu ?? true
    readonly property bool showMemory: config.showMemory ?? true
    readonly property bool showStorage: config.showStorage ?? true

    ServiceRef {
        service: Cpu
    }

    ServiceRef {
        service: Memory
    }

    ServiceRef {
        service: Storage
    }

    RowLayout {
        anchors.centerIn: parent
        spacing: Tokens.spacing.medium

        Resource {
            visible: root.showCpu
            icon: "memory"
            value: Cpu.percentage
        }

        Resource {
            visible: root.showMemory
            icon: "memory_alt"
            value: Memory.percentage
            fgColour: Colours.palette.m3tertiary
        }

        Resource {
            visible: root.showStorage
            icon: "hard_disk"
            value: Storage.percentage
            fgColour: Colours.palette.m3secondary
        }
    }

    component Resource: CircularProgress {
        id: res

        required property string icon

        implicitSize: Math.min(root.width / 3, root.height) - Tokens.padding.small
        strokeWidth: Math.max(2, implicitSize * 0.08)

        Behavior on clampedVal {
            Anim {}
        }

        MaterialIcon {
            anchors.centerIn: parent
            text: res.icon
            font: Tokens.font.icon.size(Math.max(10, res.implicitSize * 0.32)).build()
            color: res.fgColour
        }
    }
}
