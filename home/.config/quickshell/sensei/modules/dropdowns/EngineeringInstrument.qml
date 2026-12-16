import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
Variants {
 model:ShellState.instrumentPinned&&!ShellState.locked?ShellState.screens.filter(s=>MachineProfile.role(s.name)==="screenpad"&&!Spaces.hasFullscreenOn(s.name)):[]
 PanelWindow {
  id:window;required property ShellScreen modelData;screen:modelData
  function reserveConsole(shown):void {
      if (!modelData) return;
      ShellState.reserveCompanion("screenpad-console", modelData.name, 0, 0,
                                  modelData.width, modelData.height, shown);
  }
  Component.onCompleted: if (fullConsole) reserveConsole(true)
  Component.onDestruction: reserveConsole(false)
  onFullConsoleChanged: reserveConsole(fullConsole)
  readonly property bool fullConsole: ShellState.instrumentKind === "context"
  anchors {left:true;right:true;bottom:true;top:window.fullConsole}
  margins {left:window.fullConsole?0:12;right:window.fullConsole?0:12;bottom:window.fullConsole?0:Appearance.metrics.barHeight+8}
  implicitWidth:modelData.width-(window.fullConsole?0:24)
  implicitHeight:window.fullConsole?modelData.height:Math.min(modelData.height-Appearance.metrics.barHeight-24,(content.item?.implicitHeight??460)+12)
  color:window.fullConsole?Theme.ink:"transparent"
  exclusionMode:ExclusionMode.Ignore
  WlrLayershell.layer:window.fullConsole?WlrLayer.Overlay:WlrLayer.Top
  WlrLayershell.namespace:"sensei-engineering-instrument"
  WlrLayershell.keyboardFocus:WlrKeyboardFocus.OnDemand
  Loader {id:content;anchors.fill:parent;focus:true;asynchronous:true;
   Keys.onEscapePressed:ShellState.releaseInstrument()
   opacity:status===Loader.Ready?1:0
   Behavior on opacity {NumberAnimation {duration:Theme.reducedMotion?0:150;easing.type:Easing.OutCubic}}
   sourceComponent:ShellState.instrumentKind==="camera"?camera:ShellState.instrumentKind==="context"?context:engineering}
  Component {id:context;ContextInstrument {width:window.width;maximumBodyHeight:Math.max(160,window.height-90)}}
 Component {id:camera;CameraDropdown {width:window.width;outputName:window.modelData.name;instrument:true}}
  Component {id:engineering;EngineeringDropdown {width:window.width;outputName:window.modelData.name;instrument:true}}
 }
}
