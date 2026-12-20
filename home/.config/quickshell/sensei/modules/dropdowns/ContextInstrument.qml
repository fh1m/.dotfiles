import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import qs.components
import qs.config
import qs.services
Item {
 id: root
 implicitWidth: 752
 implicitHeight: maximumBodyHeight + 78
 Rectangle {
     anchors.fill: parent
     gradient: Gradient {
         orientation: Gradient.Horizontal
         GradientStop { position: 0; color: Theme.alpha(Theme.signalRed, 0.08) }
         GradientStop { position: 0.55; color: Theme.ink }
         GradientStop { position: 1; color: Theme.alpha(Theme.signalRed, 0.045) }
     }
 }
 component ConsoleKey: AbstractButton {
     id: key
     property string glyph: ""
     property bool selected: false
     signal activated()
     implicitHeight: 58
     hoverEnabled: true
     onClicked: activated()
     background: Rectangle {
         color: key.down || key.selected || key.hovered || key.visualFocus ? Theme.surfaceTwo : "transparent"
         radius: 9
         Behavior on color { ColorAnimation { duration: Theme.reducedMotion ? 0 : 110 } }
         Rectangle {
             anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter
             width: key.selected ? parent.width * 0.60 : 0
             height: 2; radius: 1
             color: Theme.signalRed
             Behavior on width { NumberAnimation { duration: Theme.reducedMotion ? 0 : 160; easing.type: Easing.OutCubic } }
         }
     }
     contentItem: Row {
         spacing: 12
         Text { id: keyIcon; anchors.verticalCenter: parent.verticalCenter; text:key.glyph; color:Theme.signalRed; font.family:Appearance.font.icons; font.pixelSize:21 }
         Text {
             width: Math.max(0, parent.width - keyIcon.width - parent.spacing)
             anchors.verticalCenter: parent.verticalCenter
             elide: Text.ElideRight
             text: key.text
             color: Theme.text
             font.family: Appearance.font.barUi
             font.pixelSize: 16
         }
     }
     leftPadding: 14
 }
 property real maximumBodyHeight:380
 property bool pendingRefresh:false
 readonly property string contextKey: JSON.stringify([ShellState.instrumentMode,ShellState.instrumentProject])
 IpcHandler {
     target: "screenpad-console"
     function state(): string {
         return JSON.stringify({
             mode: ShellState.instrumentMode,
             presentedMode: root.currentContent ? root.snapshot.mode : null,
             cards: root.currentContent ? root.snapshot.cards.length : 0,
             loading: worker.running
         });
     }
 }
 property string requestKey: ""
 property string contentKey: ""
 readonly property bool currentContent: contentKey === contextKey
 property var snapshot:({cards:[],projects:[]});property string error:"";property string operation:"snapshot"
 function refresh(){if(worker.running){pendingRefresh=true;return;}operation="snapshot";requestKey=contextKey;worker.command=[Quickshell.env("HOME")+"/.local/bin/sensei-instrument",ShellState.instrumentMode].concat(ShellState.instrumentProject?["--project",ShellState.instrumentProject]:[]);worker.running=true;}
 function openProject() {
     const picker = Quickshell.env("HOME") + "/.local/bin/sensei-project-picker";
     if (root.currentContent && root.snapshot.checkout)
         Quickshell.execDetached([picker, "--resume", root.snapshot.checkout]);
     else
         Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/sensei-terminal",
                                  "--title", "Project navigator", "-e", picker]);
 }
 function activateReadout(card) {
     if (card.action === "job-log" && ["arete", "homie"].includes(card.host)
             && /^[A-Za-z0-9-]{1,60}$/.test(card.job)) {
         ShellState.engineeringSelectedHost = card.host;
         ShellState.engineeringSelectedJob = card.job;
         ShellState.openDropdownOn("engineering", MachineProfile.primaryOutput);
     } else if (card.action === "project") {
         openProject();
     } else {
         act(card.action);
     }
 }
 function act(name){if(name==="preflight"&&ShellState.instrumentProject){if(worker.running)return;operation="preflight";requestKey=contextKey;worker.command=[Quickshell.env("HOME")+"/.local/bin/sensei-actions","run","project.preflight","--params",JSON.stringify({project:ShellState.instrumentProject})];worker.running=true;return;}if(name==="den"){ShellState.systemPage=5;ShellState.openDropdown("system");}else if(name==="calendar")ShellState.openDropdown("calendar");else if(name==="terminal")Quickshell.execDetached([Quickshell.env("HOME")+"/.local/bin/sensei-terminal"]);else {ShellState.engineeringSelectedAction=name==="preflight"?"project.preflight":name==="capture"?"evidence.capture":"";ShellState.openDropdown("engineering");}}
 Row {
     id: heading
     anchors { top: parent.top; left: parent.left; right: parent.right; margins: 20 }
     height: 52
     Column {
         width: Math.max(0, parent.width - hideKey.width - statusLine.width - 24)
         Text { text: "ARETE  /  SCREENPAD"; color: Theme.signalRed; font.family: Appearance.font.accent; font.pixelSize: 13 }
         Text { text: "Command center"; color: Theme.text; font.family: Appearance.font.heading; font.pixelSize: 25 }
     }
     Text {
         id: statusLine
         width: Math.min(implicitWidth + 24, heading.width * 0.40)
         anchors.verticalCenter: parent.verticalCenter
         elide: Text.ElideRight
         readonly property string touchLabel: root.snapshot.screenpadTouch === "detached" ? "TOUCH OFF"
             : root.snapshot.screenpadTouch === "detected" ? "TOUCH DETECTED" : ""
         readonly property string powerLabel: (Power.onBattery ? "BATTERY" : "AC") + " / " + Power.profileName.toUpperCase()
         text: (heading.width < 1100
             ? [touchLabel, powerLabel]
             : [touchLabel, powerLabel, "HOMIE " + (Den.online ? "ONLINE" : "UNAVAILABLE")])
             .filter(label => label !== "").join("    ·    ")
         color: root.snapshot.screenpadTouch === "detached" ? Theme.semanticAmber : Theme.paperMuted
         font.family: Appearance.font.telemetry
         font.pixelSize: 13
     }
     ConsoleKey { id: hideKey; width: 116; text: "Hide"; glyph: "\uf00d"; onActivated: ShellState.releaseInstrument() }
 }
 Component.onCompleted:refresh()
 onContextKeyChanged: {
     error = "";
     if (worker) Qt.callLater(refresh);
 }
 ScrollView {
     anchors { top: heading.bottom; bottom: parent.bottom; left: parent.left; right: parent.right; leftMargin:20; rightMargin:20; bottomMargin:12 }
     contentWidth: availableWidth
     contentHeight: contextBody.implicitHeight
     clip: true
 Column {id:contextBody;width:parent.width;spacing:12
 Row {width:parent.width;spacing:8
  Repeater {model:["normal","simulation","coding","hardware","drawing"]
   ConsoleKey {
       required property string modelData
       implicitWidth:(parent.width-32)/5
       implicitHeight:56
       text:({normal:"System",coding:"Dev",simulation:"Simulation",hardware:"Hardware",drawing:"Focus"})[modelData]
       glyph:({normal:"\uf013",coding:"\uf120",simulation:"\uf135",hardware:"\uf287",drawing:"\uf044"})[modelData]
       selected: ShellState.instrumentMode === modelData
       onActivated: ShellState.instrumentMode = modelData
   }
  }
 }
 Grid {
     id: actionGrid
     width: parent.width
     spacing: 8
     columns: Math.min(Math.max(1, modeActions.count), Math.max(1, Math.floor((width + spacing) / 176)))
     Repeater {
         id: modeActions
         model: ShellState.instrumentMode === "normal"
             ? [{name:"Sound",target:"sound",glyph:"\uf028"},{name:"Displays",target:"displays",glyph:"\uf108"},{name:Audio.micMuted?"Unmute mic":"Mute mic",target:"microphone",glyph:"\uf130"},{name:"Den",target:"system",glyph:"\uf0c1"},{name:"Volume −",target:"volume-down",glyph:"\uf027"},{name:"Volume +",target:"volume-up",glyph:"\uf028"},{name:"ScreenPad −",target:"pad-down",glyph:"\uf185"},{name:"ScreenPad +",target:"pad-up",glyph:"\uf185"}]
             : ShellState.instrumentMode === "coding"
             ? [{name:root.currentContent&&root.snapshot.checkout?"Resume project":"Projects",target:"projects",glyph:"\uf07b"},{name:"Jobs",target:"engineering",glyph:"\uf135"},{name:"Terminal",target:"terminal",glyph:"\uf120"}]
             : ShellState.instrumentMode === "simulation"
             ? [{name:"Preflight",target:"preflight",glyph:"\uf135"},{name:"Jobs & experiments",target:"engineering",glyph:"\uf0ae"},{name:"Containers",target:"docker",glyph:"\uf308"}]
             : ShellState.instrumentMode === "hardware"
             ? [{name:"Attached devices",target:"usb",glyph:"\uf287"},{name:"Hardware passports",target:"engineering",glyph:"\uf2bb"},{name:"Display layout",target:"displays",glyph:"\uf108"}]
             : [{name:"Noesis",target:"oasis",glyph:"\uf02d"},{name:"Agenda",target:"calendar",glyph:"\uf073"},{name:"Media",target:"spotify",glyph:"\uf001"}]
         ConsoleKey {
             required property var modelData
             implicitWidth: (actionGrid.width - (actionGrid.columns - 1) * actionGrid.spacing) / actionGrid.columns
             implicitHeight: 56
             text: modelData.name
             enabled: modelData.target === "microphone" ? !!Audio.source?.audio
                 : modelData.target.startsWith("volume-") ? !!Audio.sink?.audio
                 : modelData.target === "preflight" ? root.currentContent && !!root.snapshot.checkout && !worker.running : true
             glyph: modelData.glyph
             onActivated: {
                 const target = modelData.target;
                 if (target === "projects")
                     root.openProject();
                 else if (target === "terminal")
                     root.act("terminal");
                 else if (target === "oasis")
                     NoesisBridge.resume();
                 else if (target === "preflight")
                     root.act(target);
                 else if (target.startsWith("volume-") && Audio.sink?.audio) {
                     const delta = target === "volume-up" ? 0.05 : -0.05;
                     Audio.sink.audio.volume = Math.max(0, Math.min(Math.max(1, Audio.volume), Audio.volume + delta));
                 }
                 else if (target === "pad-up" || target === "pad-down")
                     DisplayControls.adjustLevel("screenpad", target === "pad-up" ? 5 : -5);
                 else if (target === "microphone" && Audio.source?.audio)
                     Audio.source.audio.muted = !Audio.micMuted;
                 else {
                     if (target === "system") ShellState.systemPage = 5;
                     ShellState.openDropdownOn(target, MachineProfile.primaryOutput);
                 }
             }
         }
     }
 }
 Row {
     id: telemetry
     width: parent.width
     spacing: 22
     visible: ShellState.instrumentMode === "normal"
     readonly property real instrumentWidth: (width - (Power.present ? 4 : 3) * spacing) / (Power.present ? 5 : 4)

     Repeater {
         // Keep the delegates alive when a measurement changes.
         model: Power.present ? ["CPU", "RAM", "OUTPUT", "BATTERY"] : ["CPU", "RAM", "OUTPUT"]
         Column {
             id: gauge
             required property string modelData
             readonly property real value: ({
                 CPU: SysInfo.cpuPercent,
                 RAM: SysInfo.memPercent,
                 OUTPUT: Audio.volume * 100,
                 BATTERY: Power.charge
             })[modelData]
             readonly property string caption: ({
                 CPU: SysInfo.cpuThreads.length + " logical CPUs",
                 RAM: SysInfo.memUsedGib.toFixed(1) + " / " + SysInfo.memTotalGib.toFixed(1) + " GiB",
                 OUTPUT: Audio.muted ? "Muted" : Audio.deviceName,
                 BATTERY: Power.onBattery ? "On battery" : "AC connected"
             })[modelData]
             width: telemetry.instrumentWidth
             spacing: 4
             Row {
                 width: parent.width
                 spacing: 8
                 Canvas {
                     width: 46
                     height: 46
                     property real fraction: Math.max(0, Math.min(1, gauge.value / 100))
                     property color track: Theme.rule
                     property color accent: Theme.signalRed
                     onFractionChanged: requestPaint()
                     onTrackChanged: requestPaint()
                     onAccentChanged: requestPaint()
                     onPaint: {
                         const ctx = getContext("2d");
                         ctx.clearRect(0, 0, width, height);
                         const start = Math.PI * 0.75;
                         const sweep = Math.PI * 1.5;
                         ctx.lineWidth = 4;
                         ctx.lineCap = "round";
                         ctx.strokeStyle = track;
                         ctx.beginPath();
                         ctx.arc(23, 23, 18, start, start + sweep);
                         ctx.stroke();
                         if (fraction > 0) {
                             ctx.strokeStyle = accent;
                             ctx.beginPath();
                             ctx.arc(23, 23, 18, start, start + sweep * fraction);
                             ctx.stroke();
                         }
                     }
                 }
                 Column {
                     width: Math.max(0, parent.width - 54)
                     Text {
                         width: parent.width
                         elide: Text.ElideRight
                         text: gauge.modelData
                         color: Theme.paperMuted
                         font.family: Appearance.font.accent
                         font.pixelSize: 12
                     }
                     Text {
                         width: parent.width
                         elide: Text.ElideRight
                         text: Math.round(gauge.value) + "%"
                         color: Theme.text
                         font.family: Appearance.font.telemetry
                         font.pixelSize: 26
                     }
                 }
             }
             Text { width:parent.width; elide:Text.ElideRight; textFormat:Text.PlainText; text:gauge.caption; color:Theme.paperMuted; font.family:Appearance.font.reading; font.pixelSize:12 }
         }
     }
     Column {
         width: telemetry.instrumentWidth
         spacing: 4
         readonly property var samples: SysInfo.netRxHistory
         readonly property var uploads: SysInfo.netTxHistory
         Text { text:"NETWORK  /  RX + TX";color:Theme.paperMuted;font.family:Appearance.font.accent;font.pixelSize:12 }
         Text { text:(SysInfo.netRxRate/1024).toFixed(1)+" ↓   "+(SysInfo.netTxRate/1024).toFixed(1)+" ↑ KiB/s";color:Theme.text;font.family:Appearance.font.telemetry;font.pixelSize:21 }
         Canvas {
             width: parent.width; height: 32
             property var rx: parent.samples
             property var tx: parent.uploads
             property color rxColor: Theme.signalRed
             property color txColor: Theme.paperMuted
             onRxChanged: requestPaint()
             onTxChanged: requestPaint()
             onWidthChanged: requestPaint()
             onRxColorChanged: requestPaint()
             onTxColorChanged: requestPaint()
             onPaint: {
                 const ctx = getContext("2d");
                 ctx.clearRect(0, 0, width, height);
                 const peak = Math.max(1, ...rx, ...tx);
                 function draw(samples, color) {
                     if (samples.length < 2) return;
                     ctx.beginPath();
                     ctx.strokeStyle = color;
                     ctx.lineWidth = 2;
                     for (let i = 0; i < samples.length; ++i) {
                         const x = 1 + i * (width - 2) / (samples.length - 1);
                         const y = height - 1 - (height - 2) * samples[i] / peak;
                         if (i === 0) ctx.moveTo(x, y);
                         else ctx.lineTo(x, y);
                     }
                     ctx.stroke();
                 }
                 draw(tx, txColor);
                 draw(rx, rxColor);
             }
         }
     }
 }
 DeskComboBox {visible:ShellState.instrumentMode!=="drawing";width:parent.width;model:[{id:"",title:"Choose a registered project"}]
     .concat(ShellState.instrumentProject && !root.snapshot.projects.some(p=>p.id===ShellState.instrumentProject)
             ? [{id:ShellState.instrumentProject,title:"Unavailable saved project"}] : [])
     .concat(root.snapshot.projects);textRole:"title";currentIndex:Math.max(0,model.findIndex(p=>p.id===ShellState.instrumentProject));onActivated:ShellState.instrumentProject=model[currentIndex].id}
 Loader {width:parent.width;active:ShellState.instrumentMode==="drawing";visible:active;sourceComponent:Component {DrawingControls {width:parent.width}}}
 Grid {visible:ShellState.instrumentMode!=="drawing";width:parent.width;columns:2;spacing:8
  Repeater {model:root.currentContent ? root.snapshot.cards : []
   Rectangle {required property var modelData;width:(parent.width-8)/2;height:82;color:cardHover.hovered||activeFocus?Theme.surfaceOne:"transparent"
    Rectangle {anchors.bottom:parent.bottom;width:parent.width;height:1;color:Theme.rule}
    Column {anchors.fill:parent;anchors.margins:12;spacing:6
     Text {text:modelData.title;font.family:Appearance.font.reading;font.pixelSize:Appearance.textSize.body;font.letterSpacing:1;color:Theme.widgetAccent}
     Text {width:parent.width;text:modelData.value;elide:Text.ElideRight;font.family:Appearance.font.reading;font.pixelSize:Appearance.textSize.section;color:Theme.widgetText}
     Text {width:parent.width;text:modelData.detail;elide:Text.ElideRight;font.family:Appearance.font.reading;font.pixelSize:Appearance.textSize.body;color:Theme.widgetMuted}
    }
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: modelData.title
    Accessible.onPressAction: root.activateReadout(modelData)
    Keys.onReturnPressed: root.activateReadout(modelData)
    Keys.onSpacePressed: root.activateReadout(modelData)
    HoverHandler {id:cardHover;cursorShape:Qt.PointingHandCursor}
    TapHandler {gesturePolicy:TapHandler.DragThreshold;onTapped:root.activateReadout(parent.modelData)}
   }
  }
 }
 Row {spacing:8;ConsoleKey {implicitWidth:120;text:"Refresh";enabled:!worker.running;onActivated:root.refresh()}}
 Text {width:parent.width;text:root.error||(ShellState.instrumentMode==="normal"?DisplayControls.error:"")||(root.currentContent?root.snapshot.note:"Loading this context…")||"";wrapMode:Text.Wrap;font.family:Appearance.font.reading;font.pixelSize:Appearance.textSize.body;color:Theme.widgetMuted}
 }
 }
 Process {
     id: worker
     onExited: {
         if (root.pendingRefresh) {
             root.pendingRefresh = false;
             Qt.callLater(root.refresh);
         }
     }
     stdout: StdioCollector {
         onStreamFinished: {
             if (root.requestKey !== root.contextKey) {
                 root.pendingRefresh = true;
                 return;
             }
             try {
                 const result = JSON.parse(text);
                 if (result.error) {
                     root.error = result.error;
                 } else if (root.operation === "preflight") {
                     root.error = (result.ok ? "Preflight passed: " : "Preflight needs attention: ")
                         + (result.checks || []).map(check => check.name + " · " + check.detail).join("; ");
                 } else {
                     if (JSON.stringify(result) !== JSON.stringify(root.snapshot))
                         root.snapshot = result;
                     root.contentKey = root.requestKey;
                     root.error = "";
                 }
             } catch (error) {
                 root.error = "Context unavailable; your project is unchanged.";
             }
         }
     }
 }
 Timer {interval:15000;repeat:true;running:root.visible&&ShellState.instrumentPinned;onTriggered:root.refresh()}
}
