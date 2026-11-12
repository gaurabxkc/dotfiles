import QtQuick
import "root:/Widgets"
import "root:/Config"

// Kit text: the kit's face at a kit size.
Txt {
    required property var kit
    property real size: kit.body
    property int w: kit.weight
    family: kit.font
    px: size
    weight: w
    styleName: w === 600 ? (kit.font === "Geist" ? "SemiBold" : "Semibold") : w === 500 ? (kit.font === "Geist" ? "Medium" : "Regular") : w >= 700 ? "Bold" : "Regular"
    color: Theme.onSurface
}
