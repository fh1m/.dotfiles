import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.components
import qs.config
import qs.services
import "../../services" as LearningBridge
import qs.modules.bar.items
import qs.modules.dropdowns

// ScreenPad's bottom strip: machine meters, centered workspaces, robot bench.
Variants {
    model: ShellState.bottomBarScreens
    PanelWindow {
        id: bar
        property string outputName: ""
        readonly property bool topEdge: external && ShellState.externalBarEdge(outputName)==="top"
        property string registration: ""
        function registerEdge():void {if(registration)ShellState.registerBar(registration,null);registration=outputName+(topEdge?":top":":bottom");ShellState.registerBar(registration,bar);}
        onTopEdgeChanged: if(outputName)registerEdge()
        Component.onCompleted: {outputName=modelData.name;if(utilityRail||outputName==="DP-2"||MachineProfile.desktop)ShellState.bottomBarWindow = bar;registerEdge();}
        Component.onDestruction: {if(ShellState.bottomBarWindow===bar)ShellState.bottomBarWindow=null;ShellState.registerBar(registration,null);ShellState.setBarHover(outputName+":rail",outputName,false);}
        required property ShellScreen modelData
        IpcHandler {target:"bar-controls-bottom-"+bar.outputName;function expand(side:string,value:string):void {if(side==="left")bar.archiveOpen=value==="on";else if(side==="right")bar.machineOpen=value==="on";}function state():string {return JSON.stringify({left:bar.archiveOpen,right:bar.machineOpen,top:bar.topEdge,navigation:{x:navigation.x,width:navigation.width,visible:navigation.fits,left:navigation.leftLimit,right:navigation.rightLimit,compact:workspaces.compact},display:{x:displayButton.mapToItem(bar.contentItem,displayButton.width/2,displayButton.height/2).x,y:displayButton.mapToItem(bar.contentItem,displayButton.width/2,displayButton.height/2).y}});}}
        readonly property bool utilityRail:ShellState.dockedRails&&MachineProfile.role(outputName)==='lower'
        readonly property bool external: !utilityRail&&ShellState.externalScreens.some(s=>s.name===outputName)
        HoverHandler {onHoveredChanged:ShellState.setBarHover(bar.outputName+":rail",bar.outputName,hovered)}
        property bool archiveOpen: false
        property bool machineOpen: false
        screen: modelData
        color: "transparent"
        implicitHeight: Appearance.metrics.barHeight
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
        WlrLayershell.namespace: "sensei-bar"
        anchors { top: bar.topEdge; bottom: !bar.topEdge; left: true; right: true }
        Rectangle { anchors.fill: parent; color: Theme.barBg }
        Item {
            id:outputLabel
            visible:bar.external
            anchors.left:parent.left;anchors.leftMargin:20;anchors.verticalCenter:parent.verticalCenter
            width:34;height:30
            InstrumentIcon {anchors.centerIn:parent;kind:MachineProfile.desktop?"system":"monitor";ink:Theme.widgetMuted}
            Accessible.role:Accessible.Button
            Accessible.name:MachineProfile.host+" display arrangement"
            activeFocusOnTab:true
            function openDisplay(){ShellState.toggleDropdownAt("displays",outputLabel,bar);}
            Accessible.onPressAction:openDisplay()
            Keys.onReturnPressed:openDisplay()
            Keys.onSpacePressed:openDisplay()
            MouseArea {anchors.fill:parent;cursorShape:Qt.PointingHandCursor;onClicked:outputLabel.openDisplay()}
        }
        Row {
            id: meters
            visible: !bar.external || (!bar.topEdge && !MachineProfile.desktop)
            anchors.left: bar.external ? outputLabel.right : parent.left
            anchors.leftMargin: bar.external ? 6 : 16
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3
            TrayGroup { visible:!bar.external;anchors.verticalCenter: parent.verticalCenter }
            ArchiveButton { visible:!bar.external; condensed: !bar.archiveOpen; anchors.verticalCenter: parent.verticalCenter }
            ArchiveButton { visible:!bar.external; condensed: !bar.archiveOpen; target: "clipboard"; label: "Clipboard"; detail:"History"; glyph: "\uf0ea"; anchors.verticalCenter: parent.verticalCenter }
            ArchiveButton { visible:!bar.external; condensed: !bar.archiveOpen; target: "phone"; label: "Phone"; detail:PhoneBridge.phoneNearby?"Nearby":PhoneBridge.ready?"Online":"Offline"; glyph: "\uf10b"; anchors.verticalCenter: parent.verticalCenter }
            RailFold { visible:!bar.external; expanded: bar.archiveOpen; onToggled: bar.archiveOpen = !bar.archiveOpen; anchors.verticalCenter: parent.verticalCenter }
            ArchiveButton { visible: bar.external && !bar.topEdge && !MachineProfile.desktop; condensed: true; target: "zondo"; label: "Zondo"; detail: "Local conversation"; glyph: "󰚩"; anchors.verticalCenter: parent.verticalCenter }
        }
        Row {
            id: navigation
            readonly property real leftLimit: (meters.visible ? meters.x + meters.width
                : outputLabel.visible ? outputLabel.x + outputLabel.width : 0) + 10
            readonly property real rightLimit: machineControls.x - 10
            readonly property real availableWidth: rightLimit - leftLimit
            readonly property real slotCount: workspaces.monitorSlots.length
            readonly property real fullWorkspaceWidth: slotCount * Appearance.metrics.workspaceWidth
                + Math.max(0, slotCount - 1) * workspaces.itemSpacing + 6
            readonly property bool fits: availableWidth >= width
            opacity: fits ? 1 : 0
            enabled: fits
            x: Math.max(leftLimit, Math.min((bar.width - width) / 2, rightLimit - width))
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10
            PageMarker { id: pageMarker; output:bar.outputName;anchors.verticalCenter: parent.verticalCenter }
            Workspaces {
                id: workspaces
                railOutput: bar.outputName
                output: bar.external ? bar.outputName : Spaces.mainMonitor?.name ?? bar.outputName
                compact: (bar.external && bar.width < 1500)
                    || navigation.availableWidth < navigation.fullWorkspaceWidth + pageMarker.implicitWidth + navigation.spacing
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        Row {
            id:machineControls
            spacing: 3
            RailFold { visible:!bar.external; expanded: bar.machineOpen; opensRight: false; onToggled: bar.machineOpen = !bar.machineOpen; anchors.verticalCenter: parent.verticalCenter }
            ArchiveButton { visible:!bar.external; condensed: !bar.machineOpen; target: "oasis"; label: "Noesis"; detail:LearningBridge.NoesisBridge.activeVault?"Build · understand":"Choose a vault"; glyph: "\uf02d"; anchors.verticalCenter: parent.verticalCenter }
            Item {
                id: consoleButton
                visible: !bar.external && MachineProfile.role(bar.outputName) === "screenpad"
                width: 48
                height: 38
                anchors.verticalCenter: parent.verticalCenter
                Accessible.role: Accessible.Button
                Accessible.name: "ScreenPad console"
                activeFocusOnTab: true
                Accessible.onPressAction: ShellState.toggleScreenpadConsole()
                Keys.onReturnPressed: ShellState.toggleScreenpadConsole()
                Keys.onSpacePressed: ShellState.toggleScreenpadConsole()
                BarSurface {
                    anchors.fill: parent
                    grouped: true
                    selected: ShellState.instrumentPinned
                    hovered: consoleHover.hovered
                    pressed: consoleTap.pressed
                }
                BarIcon { anchors.centerIn: parent; glyph: "\uf120"; ink: Theme.signalRed }
                HoverHandler { id: consoleHover; cursorShape: Qt.PointingHandCursor }
                TapHandler { id: consoleTap; onTapped: ShellState.toggleScreenpadConsole() }
            }
            CameraButton {visible:!bar.external&&Cameras.available;anchors.verticalCenter:parent.verticalCenter}
            UsbBadge { visible:!bar.external; condensed: !bar.machineOpen; anchors.verticalCenter: parent.verticalCenter }
            SimLaunchpad { visible:!bar.external; condensed: !bar.machineOpen; anchors.verticalCenter: parent.verticalCenter }
            DisplayBadge { id:displayButton; output: MachineProfile.desktop ? bar.outputName : bar.external?bar.outputName:MachineProfile.role(bar.outputName)==="screenpad"?"screenpad":bar.outputName===MachineProfile.primaryOutput?"main":bar.outputName; condensed: !bar.external && !bar.machineOpen; anchors.verticalCenter: parent.verticalCenter }
            anchors.right: parent.right
            anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
