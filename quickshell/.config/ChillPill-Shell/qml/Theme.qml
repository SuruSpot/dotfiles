pragma Singleton
import Quickshell
import QtQuick

Singleton {
    // more darker (descending)
    property string bg: "#1e2b23"
    property string bg1: "#223127"
    property string bg2: "#26372c"
    property string bg3: "#2a3d31"
    property string bg4: "#2e4336"
    property string bg5: "#374f40"
    property string bg6: "#3d5847"
    property string bg7: "#43614f"
    property string bg8: "#4c6d58"
    property string bg9: "#547962"

    property string bgD: "#19241e"
    property string bgD1: "#151e19"

    // more darker (ascending)
    property string fg: "#dde1df"
    property string fg1: "#eaeceb"
    property string fg2: "#cfd5d2"
    property string fg3: "#b4bdb8"
    property string fg4: "#99a59f"
    property string fg5: "#777777"
    property string fg6: "#6a6a6a"
    property string fg7: "#484848"
    property string fg8: "#313131"
    property string fgL: "#e9e9e9"

    // CC sliders
    property string sliderBg: "#a6b1ac"

    property string fg3D: "#a7a7a7"
    property string fg4D: "#c5c4c4" // d == darker

    property string borderBg: "#6a6a6a"
    property string borderBg1: "#484848"
    property string borderBg2: "#323232"
    property string borderBg3: "#282828"
    property string borderBg4: "#242424"
    property string borderBgFocus: "#555555"
    property string borderBgFocus1: "#4f4f4f"

    // focus bg
    property string focusBg: "#282828"
    property string focusBg1: "#2e2e2e"
    property string focusBgD: "#222222"
    property string focusBgL: "#353535" // L == lighter

    property string focusFg: "#d1d1d1"
    property string focusFg1: "#bcbcbc"
    property string focusFg2: "#a8a8a8"

    property string fontFamily: Config.textFontFamily
    property string nerdFontFamily: Config.nerdFontFamily

    property string warning: "#fac94a"
    property string deleting: "#e32626"

    property string accent: "#ACB3A3"
    property string coverArtGlowShadow: "#80aae6" // hardcored for now

    property int fontSizeBase: 13
    property int fontSize: Math.round(fontSizeBase * Config.pillScale)
}
