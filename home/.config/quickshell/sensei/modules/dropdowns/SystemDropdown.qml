import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Networking
import Quickshell.Services.UPower
import Quickshell.Bluetooth
import qs.components
import qs.config
import qs.services

DropdownFrame {
    id: root
    title: "\uf1de System"
    katakana: "УПРАВЛЕНИЕ"
    implicitWidth: 596
    function action(name, value = ""): void {
        Quickshell.execDetached(value === "" ? [(Quickshell.env("HOME")+"/.local/bin/"+(MachineProfile.desktop?"sensei-desktop-control":"zenbook-controls")), name] : [(Quickshell.env("HOME")+"/.local/bin/"+(MachineProfile.desktop?"sensei-desktop-control":"zenbook-controls")), name, value]);
        refresh.restart();
    }
    function launch(args): void { ShellState.dropdown = ""; Quickshell.execDetached(args); }
    ScrollView {
        id: systemScroll
        width: parent.width
        height: Math.min(systemContent.implicitHeight, 700)
        contentWidth: availableWidth
        clip: true
        ScrollBar.vertical: DeskScrollBar {}
    Column {
        id: systemContent
        width: systemScroll.availableWidth
        spacing: 10
        Flow {
            width: parent.width
            spacing: 10
            ControlTile { implicitWidth:(parent.width-20)/3; implicitHeight:40; glyph:"\uf0e7"; label:"Quick"; navigation:true; selected:ShellState.systemPage===0; onActivated:ShellState.systemPage=0 }
            ControlTile { implicitWidth:(parent.width-20)/3; implicitHeight:40; glyph:"\uf2db"; label:"Hardware"; navigation:true; selected:ShellState.systemPage===1; onActivated:ShellState.systemPage=1 }
            ControlTile { implicitWidth:(parent.width-20)/3; implicitHeight:40; glyph:"\uf085"; label:"Robotics"; navigation:true; selected:ShellState.systemPage===2; onActivated:ShellState.systemPage=2 }
            ControlTile { visible:Ethernet.connected; implicitWidth:(parent.width-20)/3; implicitHeight:40; glyph:"\uf1eb"; label:"Network"; navigation:true; selected:ShellState.systemPage===3; onActivated:ShellState.systemPage=3 }
            ControlTile { implicitWidth:(parent.width-20)/3; implicitHeight:40; glyph:"\uf1c6"; label:"Packages"; navigation:true; selected:ShellState.systemPage===4; onActivated:ShellState.systemPage=4 }
            ControlTile { implicitWidth:(parent.width-20)/3; implicitHeight:40; glyph:"\uf015"; label:"Den"; navigation:true; selected:ShellState.systemPage===5; onActivated:ShellState.systemPage=5 }
            ControlTile { implicitWidth:(parent.width-20)/3; implicitHeight:40; glyph:"\uf040"; label:"Pen"; navigation:true; selected:ShellState.systemPage===6; onActivated:ShellState.systemPage=6 }
        }
        Loader {width:parent.width;active:ShellState.systemPage===6;visible:active;height:active?(item?.implicitHeight??0):0;sourceComponent:Component {DrawingControls {width:parent.width}}}
        Loader {width:parent.width;active:ShellState.systemPage===5;visible:active;height:active?(item?.implicitHeight??0):0;sourceComponent:Component {DenControls {width:parent.width}}}
        Rectangle { width: parent.width; height: 1; color: Theme.widgetBorder }
        Loader {width:parent.width;active:Ethernet.connected&&ShellState.systemPage===3;visible:active;height:active?(item?.implicitHeight??0):0;sourceComponent:Component {NetworkSection {width:parent.width}}}
        Loader {width:parent.width;active:ShellState.systemPage===4;visible:active;height:active?(item?.implicitHeight??0):0;sourceComponent:Component {PackagesSection {width:parent.width}}}
        Column { id: systemPageEnter0Container
            width: parent.width; spacing: 10; visible: ShellState.systemPage === 0
            WidgetSection { width: parent.width; title: "Connections"; subtitle: MachineProfile.facts.hasWireless ? (Networking.wifiEnabled ? "Wi-Fi on" : "Wi-Fi off") : "Wired network"; glyph: "\uf1eb"
                Grid { columns: 3; spacing: 8
                    ControlTile {
                        readonly property bool wireless: MachineProfile.facts.hasWireless || Machine.wifiInterface !== ""
                        visible: wireless || Ethernet.connected
                        implicitWidth: 176
                        label: wireless ? "Wi-Fi networks" : "Ethernet"
                        glyph: wireless ? "\uf1eb" : "\uf796"
                        selected: wireless ? Wifi.connected : Ethernet.connected
                        onActivated: {
                            if (wireless)
                                ShellState.dropdown = "wifi";
                            else
                                AppLaunch.run(["nm-connection-editor"]);
                        }
                    }
                    ControlTile { implicitWidth: 176; label: "Bluetooth"; glyph: "\uf293"; enabled: Bluetooth.defaultAdapter !== null; selected: Bluetooth.defaultAdapter?.enabled ?? false; onActivated: Bluetooth.defaultAdapter.enabled = !Bluetooth.defaultAdapter.enabled }
                    ControlTile { visible: MachineProfile.facts.hasWireless; implicitWidth: 176; label: "Airplane"; glyph: "\uf072"; selected: RobotBench.data.airplaneMode ?? false; onActivated: root.action("airplane") }
                    ControlTile { implicitWidth: 176; label: Audio.muted ? "Unmute" : "Mute"; glyph: Audio.muted ? "\uf026" : "\uf028"; selected: !Audio.muted; onActivated: Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]) }
                    ControlTile { implicitWidth: 176; label: Audio.micMuted ? "Mic on" : "Mic off"; glyph: "\uf130"; selected: !Audio.micMuted; onActivated: { if (Audio.source?.audio) Audio.source.audio.muted = !Audio.micMuted; } }
                    ControlTile { implicitWidth: 176; label: "Keep awake"; glyph: "\uf186"; selected: Idle.hold; onActivated: Idle.toggle() }
                }
            }
            WidgetSection { width: parent.width; title: "Levels"; subtitle: ""; glyph: "\uf1de"
                Column { width: parent.width; spacing: 3
                    ControlSlider { title: "Speaker volume"; glyph: "\uf028"; level: Audio.volume * 100; onEdited: percent => { if (Audio.sink?.audio) Audio.sink.audio.volume = Math.min(1, percent / 100); } }
                    ControlSlider { title: "Microphone gain"; maximum: 200; glyph: "\uf130"; level: Audio.micVolume * 100; onEdited: percent => { if (Audio.source?.audio) Audio.source.audio.volume = Math.min(2, percent / 100); } }
                    ControlSlider { visible:!MachineProfile.desktop; title: "Main display"; glyph: "\uf108"; level: Brightness.ready ? Brightness.value * 100 : (RobotBench.data.mainBrightness ?? 0); onEdited: percent => DisplayControls.setLevel("main", percent) }
                    ControlSlider { visible:!MachineProfile.desktop; title: "ScreenPad"; glyph: "\uf26c"; level: RobotBench.data.brightness ?? 0; onEdited: percent => DisplayControls.setLevel("screenpad", percent) }
                    Repeater {model:ExternalDisplays.displays
                        Column {required property var modelData;width:parent.width
                            ControlSlider {visible:modelData.ready;height:visible?implicitHeight:0;title:(modelData.output===MachineProfile.primaryOutput?"Display":modelData.barEdge==="top"?"Upper":"Lower")+" · "+modelData.label;glyph:"\uf26c";level:modelData.level??0;onEdited:percent=>ExternalDisplays.setLevel(modelData.output,percent)}
                            Text { textFormat: Text.PlainText;visible:!modelData.ready;width:parent.width;wrapMode:Text.Wrap;text:(modelData.output===MachineProfile.primaryOutput?"Display":modelData.barEdge==="top"?"Upper":"Lower")+" · monitor brightness controls unavailable";color:Theme.widgetMuted;font.family:Appearance.font.reading;font.pixelSize:Appearance.textSize.body}
                        }
                    }
                }
            }
            WidgetSection { width: parent.width; title: "Power"; subtitle: MachineProfile.desktop ? (MachineProfile.facts.hasPowerProfiles?"Desktop · AC":"Desktop · firmware CPU policy") : (`Battery ${Math.round(Power.charge)}% · ${Power.onBattery ? "battery" : "AC"}`); glyph: "\uf240"
                Row { spacing: 8
                    ControlTile { implicitWidth: 176; label: "Eco"; enabled:!MachineProfile.desktop||MachineProfile.facts.hasPowerProfiles===true; glyph: "\uf06c"; selected: Power.profile === PowerProfile.PowerSaver; onActivated: Power.setProfile("power-saver") }
                    ControlTile { implicitWidth: 176; label: "Balanced"; enabled:!MachineProfile.desktop||MachineProfile.facts.hasPowerProfiles===true; glyph: "\uf24e"; selected: Power.profile === PowerProfile.Balanced; onActivated: Power.setProfile("balanced") }
                    ControlTile { implicitWidth: 176; label: "Performance"; glyph: "\uf135"; enabled: Power.hasPerformance; selected: Power.profile === PowerProfile.Performance; onActivated: Power.setProfile("performance") }
                }
            }

            WidgetSection { width: parent.width; title: "Tools"; glyph: "\uf0b1"
                Grid { columns: 2; spacing: 8
                    ActionRow { implicitWidth: 268; label: "Bluetooth devices"; detail: "Pair and connect"; glyph: "\uf293"; onActivated: { ShellState.dropdownAnchorX = ShellState.anchorFor("bluetooth"); ShellState.dropdown = "bluetooth"; } }
                    ActionRow { implicitWidth: 268; label: "Audio mixer"; detail: "Per-app levels"; glyph: "\uf1de"; onActivated: root.launch(["pavucontrol"]) }
                    ActionRow { implicitWidth: 268; label: "Shortcuts"; detail: "Search every binding"; glyph: "\uf11c"; onActivated: ShellState.openExclusive("shortcuts") }
                    ActionRow { implicitWidth: 268; label: "Processes"; detail: "Open btop"; glyph: "\uf201"; onActivated: root.launch(["@HOME@/.local/bin/sensei-terminal", "--title", "System-Monitor", "btop"]) }
                    ActionRow { implicitWidth: 268; label: "Lock"; detail: "Secure this session"; glyph: "\uf023"; onActivated: { ShellState.dropdown = ""; ShellState.locked = true; } }
                    ActionRow { implicitWidth: 268; label: "Power menu"; detail: "Suspend or shut down"; glyph: "\uf011"; onActivated: { ShellState.dropdown = ""; ShellState.openExclusive("power"); } }
                }
            }
            ActionRow { visible:!MachineProfile.desktop; implicitWidth: parent.width; label: ServicesControl.remoteActive ? "Stop remote access" : "Start remote access"; glyph: "\uf108"; detail: "NoMachine · on demand"; onActivated: ServicesControl.toggleRemote() }
            Text { textFormat: Text.PlainText; width: parent.width; visible: (Power.error + ServicesControl.error).length > 0; text: Power.error || ServicesControl.error; color: Theme.widgetAccent; wrapMode: Text.WordWrap; font.family:Appearance.font.reading; font.pixelSize: Appearance.textSize.body }
        }
        Column {id:systemPageEnter1Container;
            width: parent.width; spacing: 12; visible: ShellState.systemPage === 1
            
            Column { width: parent.width; spacing: 12; visible: !MachineProfile.desktop
            NrLabel { pixelSize: 12; color: Theme.widgetAccent; text: "\uf11c KEYBOARD BACKLIGHT" }
            Row {
                spacing: 8
                Repeater {
                    model: ["Off", "Low", "Medium", "High"]
                    ControlTile { required property int index; required property string modelData; implicitWidth: 136; label: modelData; selected: RobotBench.data.keyboardBrightness === index; onActivated: root.action("keyboard", String(index)) }
                }
            }
            NrLabel { pixelSize: 12; color: Theme.widgetAccent; text: "\uf240 BATTERY CHARGE LIMIT" }
            Row {
                spacing: 8
                Repeater {
                    model: [60, 80, 100]
                    ControlTile { required property int modelData; label: `${modelData}%`; glyph: "\uf240"; selected: RobotBench.data.chargeLimit === modelData; onActivated: root.action("charge", String(modelData)) }
                }
            }
            Text { textFormat: Text.PlainText; width: parent.width; text: "60% desk use · 80% everyday · 100% travel"; font.family:Appearance.font.reading; font.pixelSize: Appearance.textSize.body; color: Theme.widgetMuted }
            }
            Row {
                spacing: 8
                ControlTile { label: "Auto fans"; glyph: "\udb80\ude10"; enabled: RobotBench.data.fanControlAvailable ?? false; selected: RobotBench.data.fanMode === 2; onActivated: root.action("fan", "auto") }
                ControlTile { label: "CPU boost"; glyph: "\udb80\ude10"; enabled: RobotBench.data.fanControlAvailable ?? false; selected: RobotBench.data.fanMode === 0; onActivated: root.action("fan", "boost") }
                ControlTile { label: "CPU mode"; glyph: "\uf135"; onActivated: root.action("profile") }
            }
            Text { textFormat: Text.PlainText; width: parent.width; text: `CPU ${RobotBench.data.cpuTemperature ?? "--"}°C  ·  CPU/GPU fans ${(RobotBench.data.fans ?? []).join(" / ")} RPM`; font.family:Appearance.font.reading; font.pixelSize: Appearance.textSize.body; color: (RobotBench.data.cpuTemperature ?? 0) >= 85 ? Theme.semanticAmber : Theme.widgetAccent }
            Grid {
                columns: 3; spacing: 8
                ControlTile { visible:!MachineProfile.desktop; label: "Touchpad"; glyph: "\uf245"; selected: RobotBench.data.touchpadEnabled ?? true; onActivated: root.action("touchpad") }
                ControlTile { visible:!MachineProfile.desktop; label: "Natural scroll"; glyph: "\uf07d"; selected: RobotBench.data.naturalScroll ?? true; onActivated: root.action("natural") }
                ControlTile { label: "Animations"; glyph: "\uf0d0"; selected: RobotBench.data.animationsEnabled ?? true; onActivated: root.action("animations") }
                ControlTile { visible:!MachineProfile.desktop; label: "ScreenPad on/off"; glyph: "\uf26c"; selected: RobotBench.data.screenpadOn ?? true; onActivated: root.action("screenpad") }
                ControlTile { visible:!MachineProfile.desktop; label: "Swap screens"; glyph: "\uf074"; onActivated: root.action("swap") }
                ControlTile { label: RobotBench.data.cameraEnabled ? "Camera on" : "Camera off"; glyph: "\uf030"; enabled: RobotBench.data.cameraControlAvailable ?? false; selected: RobotBench.data.cameraEnabled ?? false; onActivated: root.action("camera") }
            }
            Rectangle { width: parent.width; height: 1; color: Theme.widgetBorder }
            Text { textFormat: Text.PlainText; width: parent.width; wrapMode: Text.WordWrap; text: MachineProfile.cpuName+" · "+MachineProfile.gpuName+"\nStorage free: "+(RobotBench.data.diskFreeGiB??"--")+" GiB · "+(RobotBench.data.diskUsedPercent??"--")+"% used"; font.family:Appearance.font.reading; font.pixelSize: Appearance.textSize.body; color: Theme.widgetMuted; lineHeight: 1.5 }
        }
        Column {id:systemPageEnter2Container;
            width: parent.width; spacing: 12; visible: ShellState.systemPage === 2
            
            Row {spacing:8
                ControlTile {label:"Containers";glyph:"\uf308";detail:"Docker / Distrobox";implicitWidth:278;implicitHeight:48;onActivated:ShellState.dropdown="docker"}
                ControlTile {label:"Projects";glyph:"\uf07b";detail:"Search / resume";implicitWidth:278;implicitHeight:48;onActivated:root.launch(["@HOME@/.local/bin/sensei-terminal","--title","Project navigator","-e","@HOME@/.local/bin/sensei-project-picker"])}
            }
            Row {
                spacing: 8
                ControlTile { label: "Training mode"; enabled:!MachineProfile.desktop||MachineProfile.facts.hasPowerProfiles===true; glyph: "\uf135"; selected: RobotBench.data.trainingMode ?? false; onActivated: root.action("training", (RobotBench.data.trainingMode ?? false) ? "off" : "on") }
                ControlTile { label: "NVIDIA terminal"; glyph: "\uf120"; onActivated: root.launch(["@HOME@/.local/bin/sim-console"]) }
                ControlTile { label: "GPU monitor"; glyph: "\uf201"; onActivated: root.launch(["@HOME@/.local/bin/sensei-terminal", "--title", "GPU-Monitor", "@HOME@/.local/bin/nvitop"]) }
            }
            Text { textFormat: Text.PlainText; width: parent.width; wrapMode: Text.WordWrap; text: "Training mode enables the desktop performance policy and keeps the session awake. Display and compute share the GTX GPU; VRAM is not pooled with the laptop."; font.family:Appearance.font.reading; font.pixelSize: Appearance.textSize.body; color: Theme.widgetMuted }
            NrLabel { pixelSize: 13; color: Theme.widgetAccent; text: MachineProfile.gpuName+" · "+(RobotBench.data.gpu.state==="active"?`${Math.round(RobotBench.data.gpu.usage)}% · ${Math.round(RobotBench.data.gpu.temperature)}°C`:"Telemetry unavailable") }
            Text { textFormat: Text.PlainText; width: parent.width; text: RobotBench.data.gpu.state === "active" ? `VRAM ${Math.round(RobotBench.data.gpu.memoryUsedMiB ?? 0)} / ${Math.round(RobotBench.data.gpu.memoryTotalMiB ?? 0)} MiB` : "No GPU workload while sleeping"; font.family:Appearance.font.reading; font.pixelSize: Appearance.textSize.body; color: Theme.widgetText }
            SegmentMeter { width: parent.width; segments: 40; segmentWidth: 11; segmentHeight: 8; value: (RobotBench.data.gpu.memory ?? 0) / 100; litColor: Theme.widgetAccent; hotThreshold: 0.85 }
            Column {
                width: parent.width; spacing: 6
                Repeater {
                    model: (RobotBench.data.gpu.processes ?? []).slice(0, 6)
                    Text { required property var modelData; width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; text: `${modelData.type.includes("C") ? "COMPUTE" : "GRAPHICS"}  ${modelData.name}  · PID ${modelData.pid} · ${modelData.memoryMiB ?? "--"} MiB`; font.family:Appearance.font.reading; font.pixelSize: Appearance.textSize.body; color: modelData.type.includes("C") ? Theme.widgetAccent : Theme.widgetAccent }
                }
                Text { textFormat: Text.PlainText; visible: (RobotBench.data.gpu.processes ?? []).length === 0; text: RobotBench.data.gpu.processesKnown ? "No dedicated GPU processes" : "GPU process list unavailable"; font.family:Appearance.font.reading; font.pixelSize: Appearance.textSize.body; color: Theme.widgetMuted }
            }
            Rectangle { width: parent.width; height: 1; color: Theme.widgetBorder }
            Text { textFormat: Text.PlainText; width: parent.width; wrapMode: Text.WordWrap; text: `USB serial devices: ${RobotBench.data.boardCount} · Simulators: ${RobotBench.data.simCount}\nCPU ${RobotBench.data.cpuTemperature ?? "--"}°C · Fans ${(RobotBench.data.fans ?? []).join("/")} RPM · Free disk ${RobotBench.data.diskFreeGiB ?? "--"} GiB`; font.family:Appearance.font.reading; font.pixelSize: Appearance.textSize.body; color: Theme.widgetText; lineHeight: 1.5 }
            Repeater {
                model: (RobotBench.data.boards ?? []).slice(0, 3)
                Text { required property string modelData; width: parent.width; elide: Text.ElideMiddle; textFormat: Text.PlainText; text: "\uf287 " + modelData; font.family:Appearance.font.reading; font.pixelSize: Appearance.textSize.body; color: Theme.widgetAccent }
            }
            Grid {
                columns: 3; spacing: 8
                ControlTile { label: "USB / serial"; glyph: "\uf287"; onActivated: root.launch(["@HOME@/.local/bin/sensei-terminal", "--title", "USB-Devices", "@HOME@/.local/bin/robot-bench-data", "--watch"]) }
                ControlTile { label: "Screenshot"; glyph: "\uf030"; onActivated: root.launch(["@HOME@/.local/bin/desktop-capture", "screenshot", "area"]) }
                ControlTile { label: RobotBench.data.recording ? "Stop recording" : "Record screen"; glyph: RobotBench.data.recording ? "\uf04d" : "\uf03d"; selected: RobotBench.data.recording ?? false; onActivated: root.launch(["@HOME@/.local/bin/desktop-capture", "record", "output"]) }
                ControlTile { label: "Screenshots"; glyph: "\uf07b"; onActivated: root.launch(["nautilus", "@HOME@/Pictures/Screenshots"]) }
                ControlTile { label: "Screencasts"; glyph: "\uf07b"; onActivated: root.launch(["nautilus", "@HOME@/Videos/Screencasts"]) }
                ControlTile {label:"Scratchpad";glyph:"\uf044";onActivated:DesktopTools.scratch()}
                ControlTile {label:"Lab capture";glyph:"\uf030";onActivated:DesktopTools.capture()}
                ControlTile {label:DesktopTools.quiet?"Resume UI":"Quiet mode";glyph:"\uf186";selected:DesktopTools.quiet;onActivated:DesktopTools.toggleQuiet()}
                ControlTile { label: "Shortcuts"; detail:"Key bindings"; glyph: "\uf11c"; onActivated: ShellState.openExclusive("shortcuts") }
            }
        }
    }
    }
    Timer { id: refresh; interval: 500; onTriggered: RobotBench.refresh() }
}
