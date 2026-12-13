import QtQuick
import Quickshell

Scope {
    FontLoader {
        source: Quickshell.shellPath("assets/google-sans-flex/GoogleSansFlex-VariableFont_GRAD,ROND,opsz,slnt,wdth,wght.ttf")
    }

    FontLoader {
        source: Quickshell.shellPath("assets/fonts/Rubik-Variable.ttf")
    }

    FontLoader {
        source: Quickshell.shellPath("assets/fonts/MaterialSymbolsRounded-Variable.ttf")
    }

    FontLoader {
        source: Quickshell.shellPath("assets/fonts/CaskaydiaCoveNF-Regular.ttf")
    }
}
