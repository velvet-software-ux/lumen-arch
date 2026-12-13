pragma Singleton

import QtQuick
import Quickshell
import Lumen
import Lumen.Config

Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property string pictures: Quickshell.env("XDG_PICTURES_DIR") || `${home}/Pictures`
    readonly property string videos: Quickshell.env("XDG_VIDEOS_DIR") || `${home}/Videos`

    readonly property string data: `${Quickshell.env("XDG_DATA_HOME") || `${home}/.local/share`}/lumen`
    readonly property string state: `${Quickshell.env("XDG_STATE_HOME") || `${home}/.local/state`}/lumen`
    readonly property string cache: `${Quickshell.env("XDG_CACHE_HOME") || `${home}/.cache`}/lumen`
    readonly property string config: `${Quickshell.env("XDG_CONFIG_HOME") || `${home}/.config`}/lumen`

    readonly property string imagecache: `${cache}/imagecache`
    readonly property string notifimagecache: `${imagecache}/notifs`
    readonly property string wallsdir: Quickshell.env("LUMEN_WALLPAPERS_DIR") || absolutePath(GlobalConfig.paths.wallpaperDir)
    readonly property string recsdir: Quickshell.env("LUMEN_RECORDINGS_DIR") || `${videos}/Recordings`
    readonly property string libdir: Quickshell.env("LUMEN_LIB_DIR") || "/usr/lib/lumen"

    readonly property string plugins: `${config}/plugins`
    readonly property string widgets: `${config}/widgets`
    readonly property string builtinWidgets: `${Quickshell.shellDir}/plugins/widgets`
    readonly property string builtinPlugins: `${Quickshell.shellDir}/plugins/system`
    readonly property string systemPlugins: "/usr/share/lumen/plugins"
    readonly property string systemWidgets: "/usr/share/lumen/widgets"
    readonly property string logs: `${state}/logs`
    readonly property string backups: `${state}/backups`
    readonly property string cli: "lumen"

    function toLocalFile(path: url): string {
        path = Qt.resolvedUrl(path);
        return path.toString() ? CUtils.toLocalFile(path) : "";
    }

    function absolutePath(path: string): string {
        return toLocalFile(path.replace(/~|(\$({?)HOME(}?))+/, home));
    }

    function shortenHome(path: string): string {
        return path.replace(home, "~");
    }
}
