import QtQuick
import "root:/Config"
import "root:/Services"
import "root:/Widgets"
import "root:/lib/Icons.js" as Icons
import "root:/lib/Fmt.js" as Fmt

Drawer {
    id: root

    handle: Icon {
        text: Fmt.ramp(Icons.brightness, Brightness.value)
    }

    content: Slider {
        value: Brightness.value
        minimum: Brightness.minimum
        onMoved: v => Brightness.setValue(v)
    }
}
