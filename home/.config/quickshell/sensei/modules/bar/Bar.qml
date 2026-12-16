import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.components
import qs.config
import qs.services
import qs.modules.bar.items

// fh1m's main-panel flight strip: identity, ticker, centered clock, network.
Variants {
    model: ShellState.barScreens
    PanelWindow {
        id: bar
        required property ShellScreen modelData
        IpcHandler {target:"bar-controls-"+bar.modelData.name;function expand(value:string):void {bar.readoutsOpen=value==="on";}function state():string {return JSON.stringify({expanded:bar.readoutsOpen,clock:{x:clock.x,width:clock.width,visible:clock.visible,left:clock.leftLimit,right:clock.rightLimit},sound:{x:soundButton.mapToItem(bar.contentItem,soundButton.width/2,soundButton.height/2).x,y:soundButton.mapToItem(bar.contentItem,soundButton.width/2,soundButton.height/2).y}});}}
        screen: modelData
        color: "transparent"
        implicitHeight: Appearance.metrics.barHeight
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "sensei-bar"
        anchors { top: true; left: true; right: true }
        Component.onCompleted: {ShellState.barWindow = bar;ShellState.registerBar(modelData.name+":top",bar);}
        Component.onDestruction: {ShellState.registerBar(modelData.name+":top",null);ShellState.setBarHover(modelData.name+":top",modelData.name,false);}
        HoverHandler {onHoveredChanged:ShellState.setBarHover(bar.modelData.name+":top",bar.modelData.name,hovered)}
        property bool inhibitReady: false
        property bool readoutsOpen: false
        Timer { interval: 1000; running: true; onTriggered: bar.inhibitReady = true }
        IdleInhibitor { window: bar; enabled: Idle.hold && bar.inhibitReady }
        Rectangle { anchors.fill: parent; color: Theme.alpha(Theme.barBg, .94) }
        MouseArea {
            anchors.fill: parent
            property int stamp: 0
            onPressed: stamp = ShellState.dropdownStamp
            onClicked: if (stamp === ShellState.dropdownStamp) ShellState.dropdown = ""
        }
        RobotIdentity {
            id: identity
            anchors.left: parent.left
            anchors.leftMargin: 6
            anchors.top: parent.top
            width: implicitWidth
            height: bar.height
        }
        BarClock {
            id: clock
            readonly property real leftLimit: identity.x + identity.width + 16
            readonly property real rightLimit: controls.x - 12
            visible: rightLimit - leftLimit >= width
            x: Math.max(leftLimit, Math.min((bar.width - width) / 2, rightLimit - width))
            anchors.verticalCenter: parent.verticalCenter
        }
        SpotifyButton {
            anchors.left: identity.right
            anchors.leftMargin: 8
            height: bar.height
            width: Math.max(0, Math.min(implicitWidth, (clock.visible ? clock.x : controls.x) - x - 16))
            anchors.verticalCenter: parent.verticalCenter
        }

        Row {
            id: controls
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3
            RailFold { opensRight:false; expanded: bar.readoutsOpen; onToggled: bar.readoutsOpen = !bar.readoutsOpen; anchors.verticalCenter: parent.verticalCenter }
            RadioButton {anchors.verticalCenter:parent.verticalCenter}
            ControllerButton {anchors.verticalCenter:parent.verticalCenter}
            Item {
                id: wifiButton
                visible: Wifi.connected
                width: visible ? 44 : 0
                height: 34
                anchors.verticalCenter: parent.verticalCenter
                Accessible.name: "Wi-Fi"
                BarSurface {
                    anchors.fill: parent
                    grouped: true
                    selected: ShellState.dropdown === "wifi"
                    hovered: wifiHover.hovered
                    pressed: wifiTap.pressed
                }
                BarIcon { anchors.centerIn: parent; glyph: "\uf1eb"; ink: Theme.signalRed }
                HoverHandler { id: wifiHover; cursorShape: Qt.PointingHandCursor }
                TapHandler {
                    id: wifiTap
                    onTapped: ShellState.toggleDropdownAt("wifi", wifiButton, wifiButton.QsWindow.window)
                }
            }
            EthernetButton {condensed:!bar.readoutsOpen;anchors.verticalCenter:parent.verticalCenter}
            ArchiveButton {
                visible: MachineProfile.desktop
                anchors.verticalCenter: parent.verticalCenter
                condensed: true
                target: "zondo"
                label: "Zondo"
                detail: "Local conversation"
                glyph: "󰚩"
            }
            BtReadout { condensed: !bar.readoutsOpen; anchors.verticalCenter: parent.verticalCenter }
            DisplayBadge { output: bar.modelData.name===MachineProfile.primaryOutput?"main":bar.modelData.name; condensed: !bar.readoutsOpen; anchors.verticalCenter: parent.verticalCenter }
            SoundButton { id:soundButton; condensed: !bar.readoutsOpen; anchors.verticalCenter: parent.verticalCenter }
            NotificationsButton { condensed: !bar.readoutsOpen; anchors.verticalCenter: parent.verticalCenter }
            BatteryButton { visible:!MachineProfile.desktop; condensed: !bar.readoutsOpen; anchors.verticalCenter: parent.verticalCenter }
            SystemButton { condensed: !bar.readoutsOpen; anchors.verticalCenter: parent.verticalCenter }
        }
    }
}
