import QtQuick
import "root:/Config"
import "root:/Services"
import "root:/Widgets"
import "root:/lib/Icons.js" as Icons
import "root:/lib/Fmt.js" as Fmt

Drawer {
    id: root

    Tip {
        item: root
        active: root.hovered
        text: "Brightness " + Math.round(Brightness.value * 100) + "%"
    }

    // on-scroll-up / on-scroll-down from the waybar backlight module.
    WheelHandler {
        onWheel: event => Brightness.setValue(Brightness.value + (event.angleDelta.y > 0 ? 0.05 : -0.05))
    }

    handle: Icon {
        text: Fmt.ramp(Icons.brightness, Brightness.value)
    }

    content: Slider {
        value: Brightness.value
        minimum: Brightness.minimum
        onMoved: v => Brightness.setValue(v)
    }
}
