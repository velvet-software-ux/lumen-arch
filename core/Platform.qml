pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Lumen.Config

Singleton {
    id: root

    readonly property bool isArch: probe.arch
    readonly property bool isOmarchy: probe.omarchy
    readonly property string distro: probe.distro
    readonly property string session: probe.session
    readonly property bool isHyprland: probe.session.toLowerCase().includes("hyprland")

    readonly property bool hasNmcli: probe.nmcli
    readonly property bool hasWpctl: probe.wpctl
    readonly property bool hasBrightnessctl: probe.brightnessctl
    readonly property bool hasDdcutil: probe.ddcutil
    readonly property bool hasPolkitAgent: probe.polkitAgent
    readonly property bool hasHypridle: probe.hypridle
    readonly property bool hasHyprpaper: probe.hyprpaper
    readonly property bool hasSwww: probe.swww
    readonly property bool hasLumenCli: probe.lumenCli
    readonly property bool hasCaelestiaCli: probe.caelestiaCli

    readonly property bool ready: probe.done
    readonly property bool supportsWallpaper: hasSwww || hasHyprpaper
    readonly property bool supportsIdle: hasHypridle

    function refresh(): void {
        probe.done = false;
        probe.running = true;
    }

    Process {
        id: probe

        property bool done: false
        property bool arch: false
        property bool omarchy: false
        property string distro: "Linux"
        property string session: Quickshell.env("XDG_CURRENT_DESKTOP") || Quickshell.env("XDG_SESSION_DESKTOP") || ""
        property bool nmcli: false
        property bool wpctl: false
        property bool brightnessctl: false
        property bool ddcutil: false
        property bool polkitAgent: false
        property bool hypridle: false
        property bool hyprpaper: false
        property bool swww: false
        property bool lumenCli: false
        property bool caelestiaCli: false

        command: [
            "sh", "-c",
            [
                'echo "ARCH=$([[ -f /etc/arch-release ]] && echo 1 || echo 0)"',
                'echo "OMARCHY=$([[ -d /usr/share/omarchy || -x \"$(command -v omarchy 2>/dev/null)\" ]] && echo 1 || echo 0)"',
                'echo "DISTRO=$(sed -n \'s/^PRETTY_NAME="\\{0,1\\}\\(.*\\)"/\\1/p\' /etc/os-release 2>/dev/null | head -1)"',
                'echo "NMCLI=$([[ -x \"$(command -v nmcli 2>/dev/null)\" ]] && echo 1 || echo 0)"',
                'echo "WPCTL=$([[ -x \"$(command -v wpctl 2>/dev/null)\" ]] && echo 1 || echo 0)"',
                'echo "BRIGHTNESSCTL=$([[ -x \"$(command -v brightnessctl 2>/dev/null)\" ]] && echo 1 || echo 0)"',
                'echo "DDCUTIL=$([[ -x \"$(command -v ddcutil 2>/dev/null)\" ]] && echo 1 || echo 0)"',
                'echo "POLKIT=$([[ -n \"$(pgrep -f \'hyprpolkitagent|polkit-gnome|polkit-kde\' 2>/dev/null)\" ]] && echo 1 || echo 0)"',
                'echo "HYPRIDLE=$([[ -x \"$(command -v hypridle 2>/dev/null)\" ]] && echo 1 || echo 0)"',
                'echo "HYPRPAPER=$([[ -x \"$(command -v hyprpaper 2>/dev/null)\" ]] && echo 1 || echo 0)"',
                'echo "SWWW=$([[ -x \"$(command -v swww 2>/dev/null)\" ]] && echo 1 || echo 0)"',
                'echo "LUMENCLI=$([[ -x \"$(command -v lumen 2>/dev/null)\" ]] && echo 1 || echo 0)"',
                'echo "CAELESTIACLI=$([[ -x \"$(command -v caelestia 2>/dev/null)\" ]] && echo 1 || echo 0)"'
            ].join("\n")
        ]
        running: true

        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                const values = new Map();
                for (const line of lines) {
                    const idx = line.indexOf("=");
                    if (idx > 0)
                        values.set(line.slice(0, idx), line.slice(idx + 1));
                }

                const flag = key => values.get(key) === "1";

                probe.arch = flag("ARCH");
                probe.omarchy = flag("OMARCHY");
                probe.distro = values.get("DISTRO") || "Linux";
                probe.nmcli = flag("NMCLI");
                probe.wpctl = flag("WPCTL");
                probe.brightnessctl = flag("BRIGHTNESSCTL");
                probe.ddcutil = flag("DDCUTIL");
                probe.polkitAgent = flag("POLKIT");
                probe.hypridle = flag("HYPRIDLE");
                probe.hyprpaper = flag("HYPRPAPER");
                probe.swww = flag("SWWW");
                probe.lumenCli = flag("LUMENCLI");
                probe.caelestiaCli = flag("CAELESTIACLI");
                probe.done = true;
            }
        }

        onExited: probe.done = true
    }
}
