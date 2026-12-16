import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import qs.components
import qs.config
import qs.services
DropdownFrame {
 id:root;title:"Arete / ScreenPad";katakana:"";implicitWidth:752
 property real maximumBodyHeight:380
 property bool pendingRefresh:false
 property var snapshot:({cards:[],projects:[]});property string error:"";property string operation:"snapshot"
 function refresh(){if(worker.running){pendingRefresh=true;return;}operation="snapshot";worker.command=[Quickshell.env("HOME")+"/.local/bin/sensei-instrument",ShellState.instrumentMode].concat(ShellState.instrumentProject?["--project",ShellState.instrumentProject]:[]);worker.running=true;}
 function act(name){if(name==="preflight"&&ShellState.instrumentProject){if(worker.running)return;operation="preflight";worker.command=[Quickshell.env("HOME")+"/.local/bin/sensei-actions","run","project.preflight","--params",JSON.stringify({project:ShellState.instrumentProject})];worker.running=true;return;}if(name==="den"){ShellState.systemPage=5;ShellState.openDropdown("system");}else if(name==="calendar")ShellState.openDropdown("calendar");else if(name==="terminal")Quickshell.execDetached([Quickshell.env("HOME")+"/.local/bin/sensei-terminal"]);else {ShellState.engineeringSelectedAction=name==="preflight"?"project.preflight":name==="capture"?"evidence.capture":"";ShellState.openDropdown("engineering");}}
 headerRight: ControlTile {
     directTouch: true;
     implicitWidth: 112
     implicitHeight: 48
     label: "Hide"
     glyph: "\uf00d"
     onActivated: ShellState.releaseInstrument()
 }
 Component.onCompleted:refresh()
 Connections {target:ShellState;function onInstrumentModeChanged(){root.refresh();}function onInstrumentProjectChanged(){root.refresh();}}
 ScrollView {width:parent.width;height:Math.min(contextBody.implicitHeight,root.maximumBodyHeight);contentWidth:availableWidth;clip:true
 Column {id:contextBody;width:parent.width;spacing:12
 Row {width:parent.width;spacing:8
  Repeater {model:["normal","simulation","coding","hardware","drawing"]
   ControlTile {
     directTouch: true;
       required property string modelData
       implicitWidth:(parent.width-32)/5
       implicitHeight:48
       label:({normal:"System",coding:"Dev",simulation:"Simulation",hardware:"Hardware",drawing:"Focus"})[modelData]
       glyph:({normal:"\uf013",coding:"\uf120",simulation:"\uf135",hardware:"\uf287",drawing:"\uf044"})[modelData]
       selected: ShellState.instrumentMode === modelData
       onActivated: ShellState.instrumentMode = modelData
   }
  }
 }
 Row {
     width: parent.width
     spacing: 8
     visible: ["normal", "coding", "drawing"].includes(ShellState.instrumentMode)
     Repeater {
         id: modeActions
         model: ShellState.instrumentMode === "normal"
             ? [{name:"Sound",target:"sound",glyph:"\uf028"},{name:"Displays",target:"displays",glyph:"\uf108"},{name:Audio.micMuted?"Unmute mic":"Mute mic",target:"microphone",glyph:"\uf130"},{name:"Den",target:"system",glyph:"\uf0c1"}]
             : ShellState.instrumentMode === "coding"
             ? [{name:"Projects",target:"projects",glyph:"\uf07b"},{name:"Jobs",target:"engineering",glyph:"\uf135"},{name:"Terminal",target:"terminal",glyph:"\uf120"}]
             : [{name:"Noesis",target:"oasis",glyph:"\uf02d"},{name:"Agenda",target:"calendar",glyph:"\uf073"},{name:"Media",target:"spotify",glyph:"\uf001"}]
         ControlTile {
     directTouch: true;
             required property var modelData
             implicitWidth: (parent.width - (modeActions.count - 1) * 8) / modeActions.count
             implicitHeight: 48
             label: modelData.name
             enabled: modelData.target !== "microphone" || !!Audio.source?.audio
             glyph: modelData.glyph
             onActivated: {
                 const target = modelData.target;
                 if (target === "projects")
                     Quickshell.execDetached([Quickshell.env("HOME")+"/.local/bin/sensei-terminal", "--title", "Project navigator", "-e", Quickshell.env("HOME")+"/.local/bin/sensei-project-picker"]);
                 else if (target === "terminal")
                     root.act("terminal");
                 else if (target === "oasis")
                     NoesisBridge.resume();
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
     width: parent.width
     spacing: 30
     visible: ShellState.instrumentMode === "normal"
     Repeater {
         model: [
             {label:"CPU",value:SysInfo.cpuPercent,detail:"Processor load"},
             {label:"RAM",value:SysInfo.memPercent,detail:SysInfo.memUsedGib.toFixed(1)+" GiB in use"},
             {label:"OUTPUT",value:Audio.volume*100,detail:Audio.muted?"Muted":Audio.deviceName}
         ]
         Column {
             required property var modelData
             width: (parent.width - 90) / 4
             spacing: 4
             Text { text:modelData.label; color:Theme.paperMuted; font.family:Appearance.font.accent; font.pixelSize:12 }
             Text { text:Math.round(modelData.value)+"%"; color:Theme.text; font.family:Appearance.font.telemetry; font.pixelSize:30 }
             Rectangle {
                 width: parent.width; height:4; radius:2; color:Theme.rule
                 Rectangle { width:parent.width*Math.max(0,Math.min(1,modelData.value/100));height:parent.height;radius:2;color:Theme.signalRed }
             }
             Text { width:parent.width; elide:Text.ElideRight; textFormat:Text.PlainText; text:modelData.detail; color:Theme.paperMuted; font.family:Appearance.font.reading; font.pixelSize:12 }
         }
     }
     Column {
         width: (parent.width - 90) / 4
         spacing: 4
         readonly property var samples: SysInfo.netRxHistory
         readonly property real peak: Math.max(1, ...samples)
         Text { text:"NETWORK RX";color:Theme.paperMuted;font.family:Appearance.font.accent;font.pixelSize:12 }
         Text { text:(SysInfo.netRxRate/1024).toFixed(1)+" KiB/s";color:Theme.text;font.family:Appearance.font.telemetry;font.pixelSize:23 }
         Row {
             width:parent.width;height:24;spacing:3
             Repeater {
                 model: parent.parent.samples
                 Rectangle {
                     required property real modelData
                     width:Math.max(1,(parent.width-45)/16)
                     height:Math.max(1,24*modelData/parent.parent.peak)
                     anchors.bottom:parent.bottom
                     color:Theme.signalRed
                 }
             }
         }
     }
 }
 DeskComboBox {visible:ShellState.instrumentMode!=="drawing";width:parent.width;model:[{id:"",title:"Choose a registered project"}].concat(root.snapshot.projects);textRole:"title";currentIndex:Math.max(0,model.findIndex(p=>p.id===ShellState.instrumentProject));onActivated:ShellState.instrumentProject=model[currentIndex].id}
 Loader {width:parent.width;active:ShellState.instrumentMode==="drawing";visible:active;sourceComponent:Component {DrawingControls {width:parent.width}}}
 Grid {visible:ShellState.instrumentMode!=="drawing";width:parent.width;columns:2;spacing:8
  Repeater {model:root.snapshot.cards
   Rectangle {required property var modelData;width:(parent.width-8)/2;height:94;color:Theme.surfaceOne;border.color:Theme.rule;radius:5
    Column {anchors.fill:parent;anchors.margins:12;spacing:6
     Text {text:modelData.title;font.family:Appearance.font.reading;font.pixelSize:Appearance.textSize.body;font.letterSpacing:1;color:Theme.widgetAccent}
     Text {width:parent.width;text:modelData.value;elide:Text.ElideRight;font.family:Appearance.font.reading;font.pixelSize:Appearance.textSize.section;color:Theme.widgetText}
     Text {width:parent.width;text:modelData.detail;elide:Text.ElideRight;font.family:Appearance.font.reading;font.pixelSize:Appearance.textSize.body;color:Theme.widgetMuted}
    }
    HoverHandler {cursorShape:Qt.PointingHandCursor}
    TapHandler {gesturePolicy:TapHandler.DragThreshold;onTapped:root.act(parent.modelData.action)}
   }
  }
 }
 Row {spacing:8;ControlTile {
     directTouch: true;implicitWidth:120;label:"Refresh";enabled:!worker.running;onActivated:root.refresh()}ControlTile {
     directTouch: true;implicitWidth:120;label:"Return";onActivated:ShellState.releaseInstrument()}}
 Text {width:parent.width;text:root.error||root.snapshot.note||"";wrapMode:Text.Wrap;font.family:Appearance.font.reading;font.pixelSize:Appearance.textSize.body;color:Theme.widgetMuted}
 }
 }
 Process {id:worker;onExited:{if(root.pendingRefresh){root.pendingRefresh=false;Qt.callLater(root.refresh);}}stdout:StdioCollector {onStreamFinished:{try{const d=JSON.parse(text);if(d.error)root.error=d.error;else if(root.operation==="preflight"){root.error=(d.ok?"Preflight passed: ":"Preflight needs attention: ")+(d.checks||[]).map(c=>c.name+" · "+c.detail).join("; ");}else if(d.mode===ShellState.instrumentMode){root.snapshot=d;root.error="";}else root.pendingRefresh=true;}catch(e){root.error="Context unavailable; your project is unchanged.";}}}}
 Timer {interval:15000;repeat:true;running:root.visible&&ShellState.instrumentPinned;onTriggered:root.refresh()}
}
