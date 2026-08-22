import QtQuick
import "root:/Config"
import "root:/Services"
import "root:/Widgets"
import "root:/lib/Icons.js" as Icons

StatItem {
    icon: Icons.memory
    value: SysStat.memoryText
    tint: SysStat.memoryCritical ? Theme.error : SysStat.memoryWarning ? Theme.warning : Theme.secondaryFixedDim
}
