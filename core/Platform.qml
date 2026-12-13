pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.utils

Singleton {
    id: root

    readonly property bool isArch: probe.arch
    readonly property bool isOmarchy: probe.omarchy
    readonly property bool isFedora: probe.fedora
    readonly property string distro: probe.distro
    readonly property string session: probe.session
    readonly property bool isHyprland: probe.session.toLowerCase().includes("hyprland")
    readonly property bool isNiri: probe.session.toLowerCase().includes("niri")
    readonly property bool isSway: probe.session.toLowerCase().includes("sway")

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

    readonly property var missing: {
        const out = [];
        if (!hasNmcli)
            out.push("networkmanager");
        if (!hasWpctl)
            out.push("wireplumber");
        if (!hasBrightnessctl)
            out.push("brightnessctl");
        if (!hasPolkitAgent)
            out.push("polkit agent");
        if (!supportsWallpaper)
            out.push("wallpaper daemon");
        return out;
    }

    function refresh(): void {
        probe.done = false;
        probe.running = true;
    }

    readonly property string script: [
        "arch=0; [ -f /etc/arch-release ] && arch=1",
        "omarchy=0; [ -d /usr/share/omarchy ] && omarchy=1",
        "fedora=0; [ -f /etc/fedora-release ] && fedora=1",
        "distro=Linux; [ -r /etc/os-release ] && . /etc/os-release && distro=${PRETTY_NAME:-$NAME}",
        "session=${XDG_CURRENT_DESKTOP:-$XDG_SESSION_DESKTOP}",
        "nmcli=0; command -v nmcli >/dev/null 2>&1 && nmcli=1",
        "wpctl=0; command -v wpctl >/dev/null 2>&1 && wpctl=1",
        "brightnessctl=0; command -v brightnessctl >/dev/null 2>&1 && brightnessctl=1",
        "ddcutil=0; command -v ddcutil >/dev/null 2>&1 && ddcutil=1",
        "polkit=0; pgrep -f hyprpolkitagent >/dev/null 2>&1 && polkit=1; pgrep -f polkit-gnome >/dev/null 2>&1 && polkit=1; pgrep -f polkit-kde >/dev/null 2>&1 && polkit=1",
        "hypridle=0; command -v hypridle >/dev/null 2>&1 && hypridle=1",
        "hyprpaper=0; command -v hyprpaper >/dev/null 2>&1 && hyprpaper=1",
        "swww=0; command -v swww >/dev/null 2>&1 && swww=1",
        "lumencli=0; command -v lumen >/dev/null 2>&1 && lumencli=1",
        "caelestiacli=0; command -v caelestia >/dev/null 2>&1 && caelestiacli=1",
        "printf 'ARCH=%s\\nOMARCHY=%s\\nFEDORA=%s\\nDISTRO=%s\\nSESSION=%s\\n' \"$arch\" \"$omarchy\" \"$fedora\" \"$distro\" \"$session\"",
        "printf 'NMCLI=%s\\nWPCTL=%s\\nBRIGHTNESSCTL=%s\\nDDCUTIL=%s\\nPOLKIT=%s\\n' \"$nmcli\" \"$wpctl\" \"$brightnessctl\" \"$ddcutil\" \"$polkit\"",
        "printf 'HYPRIDLE=%s\\nHYPRPAPER=%s\\nSWWW=%s\\nLUMENCLI=%s\\nCAELESTIACLI=%s\\n' \"$hypridle\" \"$hyprpaper\" \"$swww\" \"$lumencli\" \"$caelestiacli\""
    ].join("\n")

    Process {
        id: probe

        property bool done: false
        property bool arch: false
        property bool omarchy: false
        property bool fedora: false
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

        command: ["sh", "-c", root.script]
        running: true

        stdout: StdioCollector {
            onStreamFinished: {
                const values = new Map();
                for (const line of text.trim().split("\n")) {
                    const idx = line.indexOf("=");
                    if (idx > 0)
                        values.set(line.slice(0, idx), line.slice(idx + 1));
                }

                const flag = key => values.get(key) === "1";
                const has = key => {
                    const value = values.get(key) ?? "";
                    return value.length > 0 && value !== "0";
                };

                probe.arch = flag("ARCH");
                probe.omarchy = flag("OMARCHY");
                probe.fedora = flag("FEDORA");
                probe.distro = values.get("DISTRO") || "Linux";
                probe.session = values.get("SESSION") || probe.session;
                probe.nmcli = flag("NMCLI");
                probe.wpctl = flag("WPCTL");
                probe.brightnessctl = flag("BRIGHTNESSCTL");
                probe.ddcutil = flag("DDCUTIL");
                probe.polkitAgent = has("POLKIT");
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
