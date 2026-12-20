import QtQuick
import qs.components
import QtQuick.Controls
import qs.config
import qs.services
Column {
 id:root
 property bool follow:true
 property bool immersive:false
 property bool focusWindow:false
 readonly property var lyricLines: SpotifyDesk.lyricsData.lines || []
 readonly property int focusIndex: Math.max(0, SpotifyDesk.lyricIndex)
 property bool controlsVisible:true
 readonly property bool licensedNotice:SpotifyDesk.lyricsData.provider==='Musixmatch'
 onControlsVisibleChanged:Qt.callLater(root.followLine)
 spacing:10
 onVisibleChanged:if(visible)Qt.callLater(root.followLine)
 onWidthChanged:Qt.callLater(root.followLine)
 onHeightChanged:Qt.callLater(root.followLine)
 function followLine(){if(!focusWindow&&visible&&follow&&SpotifyDesk.lyricIndex>=0)lines.positionViewAtIndex(SpotifyDesk.lyricIndex,ListView.Center);}
 Row {visible:root.controlsVisible;width:parent.width;spacing:8
 Text { textFormat: Text.PlainText;width:parent.width-286;anchors.verticalCenter:parent.verticalCenter;text:SpotifyDesk.lyricsLoading?'Loading lyrics…':SpotifyDesk.lyricsData.synced?'Live lyrics · '+(SpotifyDesk.lyricsData.provider||''):'Lyrics · '+(SpotifyDesk.lyricsData.provider||'');font.family:Appearance.font.forText(text);font.pixelSize:Appearance.textSize.body;color:Theme.widgetMuted;elide:Text.ElideRight}
 MusicButton {accentColor:Theme.widgetAccent;implicitWidth:92;implicitHeight:30;label:'Follow';selected:root.follow;onActivated:{root.follow=true;root.followLine();}}
 MusicButton {accentColor:Theme.widgetAccent;implicitWidth:82;implicitHeight:30;label:'− 0.25s';onActivated:SpotifyDesk.adjustLyrics(-250)}
 MusicButton {accentColor:Theme.widgetAccent;implicitWidth:88;implicitHeight:30;label:'+ 0.25s';onActivated:SpotifyDesk.adjustLyrics(250)}
 }
 Text {visible:root.controlsVisible||root.licensedNotice; textFormat: Text.PlainText;width:parent.width;height:18;text:SpotifyDesk.lyricsError||SpotifyDesk.lyricsData.notice||(SpotifyDesk.lyricsData.synced?'Click a line to seek · timing offset '+(SpotifyDesk.lyricOffset>=0?'+':'')+SpotifyDesk.lyricOffset+' ms':SpotifyDesk.lyricsLoading?'Sensei, finding this song…':'Timing is unavailable for this song.');font.family:Appearance.font.forText(text);font.pixelSize:Appearance.textSize.secondary;color:SpotifyDesk.lyricsError?Theme.widgetAccent:Theme.widgetMuted;elide:Text.ElideRight}
 Row {visible:root.controlsVisible;width:parent.width;spacing:8
 MusicButton {implicitWidth:82;implicitHeight:30;glyph:'\uf021';label:'Retry';enabled:!SpotifyDesk.lyricsLoading;onActivated:SpotifyDesk.loadLyrics(true)}
 MusicButton {implicitWidth:128;implicitHeight:30;glyph:'\uf07c';label:'Local file';onActivated:SpotifyDesk.action('lyrics-folder',[JSON.stringify(SpotifyDesk.lyricTrack())])}
 Text {anchors.verticalCenter:parent.verticalCenter;width:parent.width-226;text:SpotifyDesk.lyricsData.instrumental?'INSTRUMENTAL':SpotifyDesk.lyricsData.synced?'TIMED':SpotifyDesk.lyricsData.plain?'PLAIN TEXT':'NO MATCH';font.family:Appearance.font.forText(text);font.pixelSize:Appearance.textSize.caption;color:Theme.widgetMuted;elide:Text.ElideRight}
 }
 ChamferPanel {width:parent.width;height:Math.max(140,root.height-(root.controlsVisible?106:root.licensedNotice?28:0));fillColor:root.immersive?"transparent":Theme.widgetSurface;borderColor:root.immersive?"transparent":Theme.widgetBorder;chamfer:6;scanlines:false
 ListView {
   id:lines
   anchors.centerIn:parent
   width:Math.max(0,parent.width-24)
   height:Math.max(0,parent.height-24)
   boundsBehavior:Flickable.StopAtBounds
   clip:true
   spacing:root.focusWindow?Math.max(8,Math.min(22,height*.026)):8
   visible:SpotifyDesk.lyricsData.synced
   interactive:!root.focusWindow
   model:root.lyricLines
   currentIndex:root.focusWindow&&count>0?root.focusIndex:-1
   preferredHighlightBegin:root.focusWindow?height*.40:0
   preferredHighlightEnd:preferredHighlightBegin
   highlightRangeMode:root.focusWindow?ListView.ApplyRange:ListView.NoHighlightRange
   highlight:Item {}
   highlightMoveVelocity:-1
   highlightMoveDuration:Theme.reducedMotion?0:420
   topMargin:height*(root.focusWindow ? .40 : .35)
   bottomMargin:height*(root.focusWindow ? .60 : .35)
   Behavior on contentY {enabled:root.follow&&!root.focusWindow;NumberAnimation {duration:240;easing.type:Easing.OutCubic}}
   onDraggingChanged:if(dragging)root.follow=false
   WheelHandler {enabled:!root.focusWindow;onWheel:event=>{root.follow=false;event.accepted=false;}}
   ScrollBar.vertical:ScrollBar {policy:root.focusWindow?ScrollBar.AlwaysOff:ScrollBar.AsNeeded;onPressedChanged:if(pressed)root.follow=false}
   delegate:Rectangle {
     id:line
     required property var modelData
     required property int index
     readonly property int lyricIndex:index
     readonly property var lyric:modelData
     readonly property bool current:lyricIndex===SpotifyDesk.lyricIndex
     readonly property real start:Number(lyric?.time)||0
     readonly property real finish:Number(lyric?.end)||Number(root.lyricLines[lyricIndex+1]?.time)||Number(SpotifyDesk.playback.track?.duration)||start+4000
     readonly property real progress:current?Math.max(0,Math.min(1,(SpotifyDesk.lyricPosition+SpotifyDesk.lyricOffset-start)/Math.max(1,finish-start))):0
     width:lines.width
     height:root.focusWindow?words.implicitHeight+8:Math.max(root.immersive?72:48,words.implicitHeight+22)
     opacity: {
       if (!root.focusWindow) return 1;
       const center = y + height / 2 - lines.contentY;
       const fade = Math.max(24, lines.height * .14);
       return Math.max(0, Math.min(1, center / fade, (lines.height - center) / fade));
     }
     radius:6
     color:!root.immersive&&current?Theme.alpha(Theme.widgetAccent,.12):'transparent'
     Rectangle {visible:!root.immersive&&line.current;width:3;height:parent.height;color:Theme.widgetAccent;radius:1}
     Text {
       id:words
       x:root.focusWindow?0:16
       anchors.verticalCenter:parent.verticalCenter
       width:Math.max(0,parent.width-(root.focusWindow?0:30))
       text:line.lyric?(line.lyric.text||'♪'):''
       textFormat:Text.PlainText
       horizontalAlignment:root.focusWindow?Text.AlignRight:Text.AlignLeft
       wrapMode:Text.Wrap
       lineHeight:root.focusWindow?1.12:1
       font.family:Appearance.font.forText(text)
       font.pixelSize:root.focusWindow
         ? Math.round(Math.max(18,Math.min(48,root.width*.068,lines.height*.105)))
         : root.immersive?Math.round(Math.max(24,Math.min(36,root.width*.045))):Appearance.textSize.lyric
       font.weight:root.focusWindow?Font.Bold:Font.DemiBold
       color:Theme.alpha(Theme.paper, line.current ? (root.focusWindow ? .87 : .65) : root.focusWindow
         ? Math.max(.10, .50 - Math.abs(line.index - root.focusIndex) * .085 - (line.index < root.focusIndex ? .08 : 0))
         : line.lyricIndex < SpotifyDesk.lyricIndex ? .28 : .42)
       Behavior on color {enabled:root.focusWindow&&!Theme.reducedMotion;ColorAnimation {duration:240}}
       renderType:Text.QtRendering
     }
     Item {
       readonly property real offset:root.focusWindow?Math.max(0,words.width-words.contentWidth):0
       x:words.x+offset
       y:words.y
       width:(words.width-offset)*line.progress
       height:words.height
       clip:true
       visible:line.current&&!!line.lyric&&(!root.focusWindow||words.lineCount===1)
       Behavior on width {enabled:root.visible&&SpotifyDesk.playing&&!Theme.reducedMotion;NumberAnimation {duration:120;easing.type:Easing.Linear}}
       Text {x:-parent.offset;width:words.width;text:words.text;textFormat:Text.PlainText;horizontalAlignment:words.horizontalAlignment;wrapMode:words.wrapMode;maximumLineCount:words.maximumLineCount;elide:words.elide;font:words.font;color:Theme.paper;renderType:Text.QtRendering}
     }
     MouseArea {anchors.fill:parent;enabled:!!line.lyric;cursorShape:Qt.PointingHandCursor;onClicked:{root.follow=true;SpotifyDesk.action('seek-to',[String(Math.max(0,line.start-SpotifyDesk.lyricOffset))]);}}
   }
 }
 ScrollView {anchors.fill:parent;anchors.margins:14;visible:!SpotifyDesk.lyricsData.synced
 Text { textFormat: Text.PlainText;width:parent.width;horizontalAlignment:root.focusWindow?Text.AlignRight:Text.AlignLeft;text:SpotifyDesk.lyricsData.plain||SpotifyDesk.lyricsError||SpotifyDesk.lyricsData.notice||(SpotifyDesk.lyricsLoading?'Finding lyrics…':'No lyrics available for this track.');wrapMode:Text.Wrap;font.family:Appearance.font.forText(text);font.pixelSize:root.immersive?Math.max(20,Math.min(32,root.width*.045)):18;font.weight:root.immersive?Font.Medium:Font.Normal;lineHeight:1.5;color:root.immersive?Theme.paper:Theme.widgetText}
 }
 }
 Connections {target:SpotifyDesk;function onLyricIndexChanged(){Qt.callLater(root.followLine);}function onLyricsDataChanged(){root.follow=true;Qt.callLater(root.followLine);}}
}
