import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
Variants {
 model:ShellState.instrumentPinned?ShellState.screens.filter(s=>MachineProfile.role(s.name)==="screenpad"):[]
 PanelWindow {
  id:window;required property ShellScreen modelData;screen:modelData
  anchors {left:true;right:true;bottom:true}
  readonly property real sideMargin: ShellState.instrumentKind === "context"
      ? Math.max(12, Math.floor((modelData.width - 1050) / 2)) : 12
  margins {left:window.sideMargin;right:window.sideMargin;bottom:Appearance.metrics.barHeight+8}
  implicitWidth:modelData.width-2*sideMargin
  implicitHeight:Math.min(modelData.height-Appearance.metrics.barHeight-24,(content.item?.implicitHeight??460)+12)
  color:"transparent";exclusionMode:ExclusionMode.Ignore
  WlrLayershell.layer:WlrLayer.Top
  WlrLayershell.namespace:"sensei-engineering-instrument"
  WlrLayershell.keyboardFocus:WlrKeyboardFocus.OnDemand
  readonly property bool glass: ShellState.instrumentKind === "context"
      && Quickshell.env("SENSEI_LAUNCHER_BLUR") !== "0"
  property Region cardRegion: Region { item: backplate }
  BackgroundEffect.blurRegion: glass && content.status === Loader.Ready ? cardRegion : null
  Rectangle {
      id: backplate
      anchors.fill: parent
      color: "transparent"
      radius: Theme.radiusPanel
  }
  Loader {id:content;anchors.fill:parent;focus:true;asynchronous:true;
   Keys.onEscapePressed:ShellState.releaseInstrument()
   opacity:status===Loader.Ready?1:0
   Behavior on opacity {NumberAnimation {duration:Theme.reducedMotion?0:150;easing.type:Easing.OutCubic}}
   sourceComponent:ShellState.instrumentKind==="camera"?camera:ShellState.instrumentKind==="context"?context:engineering}
  Component {id:context;ContextInstrument {width:window.width;fillColor:window.glass?Theme.alpha(Theme.ink,0.86):Theme.ink;maximumBodyHeight:Math.max(160,window.modelData.height-Appearance.metrics.barHeight-134)}}
 Component {id:camera;CameraDropdown {width:window.width;outputName:window.modelData.name;instrument:true}}
  Component {id:engineering;EngineeringDropdown {width:window.width;outputName:window.modelData.name;instrument:true}}
 }
}
