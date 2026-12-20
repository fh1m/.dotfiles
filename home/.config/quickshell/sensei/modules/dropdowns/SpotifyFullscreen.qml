import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.components
import qs.config
import qs.services

// Presentation only. Transport, catalogue, lyrics and request budgets stay in SpotifyDesk.
PanelWindow {
    id: window
    readonly property var destination: ShellState.screens.find(s=>s.name===SpotifyDesk.fullscreenOutput)
        || ShellState.screens.find(s=>s.name===MachineProfile.primaryOutput) || ShellState.screens[0]
    screen: destination
    visible: SpotifyDesk.fullscreen && !!destination
    function reserveCompanion():void {ShellState.reserveCompanion('listening-room',destination?.name||'',0,0,width,height,visible&&!SpotifyDesk.musicBackdrop);}
    onWidthChanged:reserveCompanion()
    onHeightChanged:reserveCompanion()
    onScreenChanged:reserveCompanion()
    anchors {top:true;bottom:true;left:true;right:true}
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: SpotifyDesk.musicBackdrop ? WlrLayer.Bottom : WlrLayer.Top
    WlrLayershell.namespace: "sensei-music-fullscreen"
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    color: Theme.ink
    MusicVideos {parent:window.contentItem;fullscreenHost:true}
    property color wash: "#402131"
    property color edge: "#171019"
    property color accent: "#291c35"
    property real atmosphere: 0
    Behavior on wash { ColorAnimation { duration: Theme.reducedMotion ? 0 : 1600 } }
    Behavior on edge { ColorAnimation { duration: Theme.reducedMotion ? 0 : 1600 } }
    Behavior on accent { ColorAnimation { duration: Theme.reducedMotion ? 0 : 1600 } }
    // Slow motion does not need a full-display redraw at monitor refresh rate.
    property real atmospherePhase: 0
    Timer {
        id: atmosphereTick
        interval: 100
        repeat: true
        running: window.visible && SpotifyDesk.playing && !Theme.reducedMotion
        onTriggered: {
            window.atmospherePhase=(window.atmospherePhase+Math.PI/180)% (2*Math.PI);
            window.atmosphere=(1-Math.cos(window.atmospherePhase))/2;
        }
    }
    property string sampledArt: ""
    property int collection: 0
    readonly property real topBarInset: ShellState.barInset(screen?.name||'','top')
    readonly property real bottomBarInset: ShellState.barInset(screen?.name||'','bottom')
    property bool collectionOpen:false
    property bool queuePinned:false
    Timer {interval:12000;running:window.visible&&window.collectionOpen&&!window.queuePinned&&!listHover.hovered;onTriggered:window.collectionOpen=false}
    property bool showTools:true
    property bool lyricsView:false
    property bool artworkOnly: false
    readonly property bool showLyrics: SpotifyDesk.hasLyrics && !artworkOnly
    readonly property bool toolbarShown: !SpotifyDesk.zen || showTools || stage.overToolbar || displayPicker.popup.visible
    readonly property bool transportShown: SpotifyDesk.zen && (showTools || stage.overTransport)
    readonly property bool controlsShown: toolbarShown || transportShown
    function revealControls() {
        showTools = true;
        toolsIdle.restart();
    }
    function toggleQueue() {
        collectionOpen = !collectionOpen;
        if (collectionOpen && collection === 0) SpotifyDesk.dispatch('queue');
        if (collectionOpen && collection === 1 && !SpotifyDesk.playlistRows.length)
            SpotifyDesk.dispatch('library', ['playlists']);
    }
    // The listening room is non-modal: a compositor focus grab blocks Den edge capture.
    TapHandler {onTapped:{stage.forceActiveFocus();window.revealControls();}}
    Timer {id:toolsIdle;interval:2200;onTriggered:window.showTools=false}
    SystemClock {id:roomClock;precision:SystemClock.Minutes;enabled:window.visible}
    readonly property var rows: collection===0 ? SpotifyDesk.queueRows : SpotifyDesk.contextItem.id ? SpotifyDesk.contextRows : SpotifyDesk.playlistRows
    function sample(){if(!visible||palette.running||!SpotifyDesk.albumArt)return;sampledArt=SpotifyDesk.albumArt;palette.command=[Quickshell.env('HOME')+'/.local/bin/sensei-music-palette',sampledArt];palette.running=true;}
    onVisibleChanged: {
        reserveCompanion();
        if (visible) {
            showTools = !SpotifyDesk.zen;
            stage.forceActiveFocus();
            sample();
        } else if (!queuePinned) {
            collectionOpen = false;
        }
    }
    Connections {target:SpotifyDesk;function onZenChanged(){window.showTools=false;}function onAlbumArtChanged(){if(!SpotifyDesk.albumArt){window.wash='#402131';window.edge='#171019';window.accent='#291c35';}window.sample();}}
    Process {id:palette;stdout:StdioCollector {onStreamFinished:{if(window.sampledArt!==SpotifyDesk.albumArt)return;try{const p=JSON.parse(text);window.wash=p.wash;window.edge=p.edge;window.accent=p.accent||p.wash;}catch(e){}}}onExited:if(window.sampledArt!==SpotifyDesk.albumArt)window.sample()}
    IpcHandler {target:"music-fullscreen";function state():string{return JSON.stringify({hasLyrics:window.showLyrics,backgroundAnimating:atmosphereTick.running,layout:{stacked:focusRoom.stacked,art:{x:focusAlbum.x,y:focusAlbum.y,width:focusAlbum.width,height:focusAlbum.height},lyrics:{x:focusLyrics.x,y:focusLyrics.y,width:focusLyrics.width,height:focusLyrics.height},gap:focusRoom.gap},visible:window.visible,output:window.screen?.name,width:window.width,height:window.height,rows:window.rows.length,collection:window.collection,collectionOpen:window.collectionOpen,zen:SpotifyDesk.zen,lyricsView:window.lyricsView,controlsShown:window.controlsShown,backdrop:SpotifyDesk.musicBackdrop,seek:seek.value,duration:SpotifyDesk.playback.track?.duration,position:SpotifyDesk.positionMs,lyrics:SpotifyDesk.lyricsData.lines?.length||0,wash:String(window.wash)});}function mode(name:string):void {window.artworkOnly=name==='artwork';SpotifyDesk.zen=name==='focus'||window.artworkOnly;}function lyrics(enabled:bool):void {window.lyricsView=enabled;if(enabled){window.artworkOnly=false;SpotifyDesk.zen=false;SpotifyDesk.loadLyrics(false);}}function backdrop(enabled:bool):void {SpotifyDesk.musicBackdrop=enabled;}function display(name:string):void {if(ShellState.screens.some(s=>s.name===name))SpotifyDesk.fullscreenOutput=name;}function collection(index:int):void{window.collectionOpen=true;window.collection=Math.max(0,Math.min(1,index));}}
    Rectangle {anchors.fill:parent;gradient:Gradient {orientation:Gradient.Horizontal;GradientStop {position:0;color:window.wash}GradientStop {position:.38+window.atmosphere*.2;color:window.accent}GradientStop {position:.82;color:window.edge}GradientStop {position:1;color:Theme.ink}}}
    FocusScope {
        id:stage
        anchors.fill:parent
        anchors.topMargin:window.topBarInset
        anchors.bottomMargin:window.bottomBarInset
        focus:true
        HoverHandler {id:stageHover;blocking:false}
        readonly property bool overToolbar:stageHover.hovered && stageHover.point.position.y<=78
            && stageHover.point.position.x>=toolbar.x-16
        readonly property bool overTransport:stageHover.hovered && stageHover.point.position.y>=height-80
            && stageHover.point.position.x>=focusTransport.x-12
            && stageHover.point.position.x<=focusTransport.x+focusTransport.width+12
        Keys.onEscapePressed: {
            if (window.collectionOpen) window.collectionOpen = false;
            else if (SpotifyDesk.zen) { window.artworkOnly = false; SpotifyDesk.zen = false; }
            else SpotifyDesk.collapse(true);
        }
        Keys.onLeftPressed: if (!SpotifyDesk.trackLoading) SpotifyDesk.action('previous')
        Keys.onRightPressed: if (!SpotifyDesk.trackLoading) SpotifyDesk.action('next')
        Keys.onPressed:event=>{if(event.key===Qt.Key_Q){window.toggleQueue();event.accepted=true;}else if(event.key===Qt.Key_A){window.artworkOnly=!window.artworkOnly;SpotifyDesk.zen=window.artworkOnly;event.accepted=true;}else if(event.key===Qt.Key_F){window.artworkOnly=false;SpotifyDesk.zen=!SpotifyDesk.zen;event.accepted=true;}else if(event.key===Qt.Key_F11){SpotifyDesk.collapse(true);event.accepted=true;}}
        // Only act on unhandled Space; text fields and buttons retain their own keys.
        Keys.onSpacePressed:event=>{SpotifyDesk.action('toggle');event.accepted=true;}
        Keys.onTabPressed:event=>{if(!window.controlsShown){window.revealControls();event.accepted=true;}else event.accepted=false;}
        readonly property int gutter: Math.max(18,Math.min(44,width*.025))
        readonly property real bodyTop: 88
        readonly property real bodyHeight:height-bodyTop-54
        readonly property bool compactToolbar: width < 1120
        readonly property real cardWidth:Math.min(390,width*.28)
        readonly property real listWidth:window.collectionOpen?Math.min(550,SpotifyDesk.zen?width-2*gutter:width*.44):0
        readonly property real columnGap:Math.max(40,Math.min(112,width*.055))
        readonly property real lyricWidth:width-2*gutter-cardWidth-listWidth-columnGap-(window.collectionOpen?20:0)
        Rectangle {visible:!SpotifyDesk.zen;x:stage.gutter;y:26;width:3;height:28;color:Theme.signalRed;radius:1}
        Text {visible:!SpotifyDesk.zen;x:stage.gutter+16;y:23;text:'LISTENING ROOM';font.family:Appearance.font.heading;font.pixelSize:20;font.weight:Font.DemiBold;color:Theme.paper}
        Row {
            x:stage.gutter+(SpotifyDesk.zen?0:16)
            y:SpotifyDesk.zen?26:52
            visible:SpotifyDesk.zen||stage.width>=760
            spacing:10
            Text {text:Qt.formatTime(roomClock.date,'HH:mm');font.family:Appearance.font.data;font.pixelSize:SpotifyDesk.zen?18:Appearance.textSize.body;color:Theme.paper}
            Text {anchors.verticalCenter:parent.verticalCenter;text:Qt.formatDate(roomClock.date,'ddd, d MMM');font.family:Appearance.font.forText(text);font.pixelSize:Appearance.textSize.body;color:Theme.paperMuted}
        }
        Row {id:toolbar;z:5;anchors.right:parent.right;anchors.rightMargin:stage.gutter;y:27;spacing:stage.compactToolbar?4:8
            opacity:window.toolbarShown?1:0
            enabled:window.toolbarShown
            Behavior on opacity {NumberAnimation {duration:Theme.reducedMotion?0:160}}
            DeskComboBox {id:displayPicker;font.family:Appearance.font.reading;width:stage.compactToolbar?108:180;height:38;model:ShellState.screens.map(s=>s.name+' · '+MachineProfile.role(s.name));currentIndex:ShellState.screens.findIndex(s=>s.name===window.screen?.name);onActivated:SpotifyDesk.fullscreenOutput=ShellState.screens[currentIndex].name;Accessible.name:'Move listening room to display'}
            MusicButton {implicitWidth:stage.compactToolbar?36:116;label:stage.compactToolbar?'':window.collectionOpen?'Hide queue':'Queue';Accessible.name:'Toggle queue and playlists';glyph:'\uf03a';selected:window.collectionOpen;onActivated:window.toggleQueue()}
            MusicButton {visible:window.collectionOpen;implicitWidth:38;glyph:'\uf08d';selected:window.queuePinned;Accessible.name:'Pin queue open';onActivated:window.queuePinned=!window.queuePinned}
            MusicButton {implicitWidth:36;glyph:'\uf16a';Accessible.name:'Find music videos';onActivated:SpotifyDesk.openVideos(false)}
            MusicButton {implicitWidth:36;glyph:'\uf080';Accessible.name:'Toggle audio spectrum';selected:SpotifyDesk.spectrumEnabled;onActivated:SpotifyDesk.spectrumEnabled=!SpotifyDesk.spectrumEnabled}
            MusicButton {implicitWidth:stage.compactToolbar?36:142;label:stage.compactToolbar?'':'Lyrics view';Accessible.name:'Lyrics view';glyph:'\uf130';selected:window.lyricsView;onActivated:{window.lyricsView=!window.lyricsView;if(window.lyricsView){window.artworkOnly=false;SpotifyDesk.zen=false;window.collectionOpen=false;}SpotifyDesk.loadLyrics(false);}}
            MusicButton {implicitWidth:stage.compactToolbar?36:116;label:stage.compactToolbar?'':'Focus';Accessible.name:'Focus';glyph:'\uf186';selected:SpotifyDesk.zen&&!window.artworkOnly;onActivated:{const focus=SpotifyDesk.zen&&!window.artworkOnly;window.artworkOnly=false;SpotifyDesk.zen=!focus}}
            MusicButton {implicitWidth:stage.compactToolbar?36:100;label:stage.compactToolbar?'':'Artwork';Accessible.name:'Artwork';glyph:'\uf03e';selected:window.artworkOnly;onActivated:{window.artworkOnly=!window.artworkOnly;SpotifyDesk.zen=window.artworkOnly}}
            MusicButton {implicitWidth:stage.compactToolbar?36:116;label:stage.compactToolbar?'':'Backdrop';Accessible.name:'Backdrop';glyph:'\uf24d';selected:SpotifyDesk.musicBackdrop;onActivated:SpotifyDesk.musicBackdrop=!SpotifyDesk.musicBackdrop}
            MusicButton {visible:!SpotifyDesk.playback.ready;implicitWidth:136;implicitHeight:34;label:'Open Spotify';glyph:'\uf1bc';onActivated:SpotifyDesk.openOfficial()}
            MusicButton {implicitWidth:36;implicitHeight:34;glyph:'\uf066';Accessible.name:'Restore music widget';onActivated:SpotifyDesk.collapse(true)}
            MusicButton {implicitWidth:36;implicitHeight:34;glyph:'\uf00d';Accessible.name:'Close listening room';onActivated:SpotifyDesk.collapse(false)}
        }
        // Short displays can scroll the player without hiding its controls.
        ScrollView {id:player;visible:!SpotifyDesk.zen&&(!window.lyricsView||!window.showLyrics);x:window.showLyrics?stage.gutter:stage.gutter+Math.max(0,(stage.width-2*stage.gutter-stage.listWidth-(window.collectionOpen?20:0)-width)/2);y:stage.bodyTop;width:stage.cardWidth;height:stage.bodyHeight;clip:true;contentWidth:availableWidth
            Column {width:player.availableWidth;spacing:16
                RoundedArtwork {width:parent.width;height:width;cornerRadius:14;source:SpotifyDesk.albumArt;sourceSize:Qt.size(800,800);fillMode:Image.PreserveAspectCrop;asynchronous:true
                    Rectangle {anchors.fill:parent;visible:SpotifyDesk.albumArt==='';color:Theme.surfaceOne;radius:14;Text {anchors.centerIn:parent;text:'\uf001';font.family:Appearance.font.icons;font.pixelSize:64;color:Theme.widgetMuted}}
                }
                Text {visible:!window.artworkOnly;width:parent.width;text:SpotifyDesk.title;textFormat:Text.PlainText;wrapMode:Text.Wrap;maximumLineCount:3;elide:Text.ElideRight;font.family:Appearance.font.forText(text);font.pixelSize:Appearance.textSize.mediaTitle;font.weight:Font.DemiBold;color:Theme.paper}
                Text {visible:!window.artworkOnly;width:parent.width;text:SpotifyDesk.artist;textFormat:Text.PlainText;wrapMode:Text.Wrap;font.family:Appearance.font.forText(text);font.pixelSize:Appearance.textSize.section;color:Theme.paperMuted}
                Text {visible:!window.artworkOnly;width:parent.width;text:SpotifyDesk.album;textFormat:Text.PlainText;elide:Text.ElideRight;font.family:Appearance.font.forText(text);font.pixelSize:Appearance.textSize.body;color:Theme.widgetMuted}
                MusicButton {width:parent.width;implicitHeight:32;glyph:'\uf025';label:SpotifyDesk.devices.find(d=>d.is_active)?.name||'Playback devices';Accessible.name:'Playback device: '+label;onActivated:{SpotifyDesk.collapse(true);SpotifyDesk.page=5;}}
                Slider {id:seek;width:parent.width;height:24;enabled:SpotifyDesk.playback.capabilities?.CanSeek??true;from:0;to:1;Binding {target:seek;property:'value';value:SpotifyDesk.positionMs/Math.max(1,SpotifyDesk.playback.track?.duration||0);when:!seek.pressed;restoreMode:Binding.RestoreNone}onMoved:SpotifyDesk.action('seek-to',[String(Math.round(value*(SpotifyDesk.playback.track?.duration||0)))]);background:Rectangle {x:seek.leftPadding;y:seek.topPadding+seek.availableHeight/2-2;width:seek.availableWidth;height:4;radius:2;color:Theme.rule;Rectangle {width:parent.width*seek.visualPosition;height:4;radius:2;color:Theme.signalRed}}handle:Rectangle {x:seek.leftPadding+seek.visualPosition*(seek.availableWidth-width);y:seek.topPadding+seek.availableHeight/2-5;width:10;height:10;radius:5;color:Theme.paper}}

                Row {width:parent.width
                    Text {width:parent.width/2;text:SpotifyDesk.fmt(SpotifyDesk.positionMs);color:Theme.paperMuted;font.family:Appearance.font.data;font.pixelSize:12}
                    Text {width:parent.width/2;text:SpotifyDesk.fmt(SpotifyDesk.playback.track?.duration||0);horizontalAlignment:Text.AlignRight;color:Theme.paperMuted;font.family:Appearance.font.data;font.pixelSize:12}
                }
                Row {spacing:10;anchors.horizontalCenter:parent.horizontalCenter
                    MusicButton {implicitWidth:62;implicitHeight:44;glyph:'\uf048';Accessible.name:'Previous track';enabled:!SpotifyDesk.trackLoading;onActivated:SpotifyDesk.action('previous')}
                    MusicButton {implicitWidth:84;implicitHeight:44;glyph:SpotifyDesk.playing?'\uf04c':'\uf04b';Accessible.name:SpotifyDesk.playing?'Pause':'Play';selected:SpotifyDesk.playing;onActivated:SpotifyDesk.action('toggle')}
                    MusicButton {implicitWidth:62;implicitHeight:44;glyph:'\uf051';Accessible.name:'Next track';enabled:!SpotifyDesk.trackLoading;onActivated:SpotifyDesk.action('next')}
                }
                Row {spacing:8;width:parent.width
                    MusicButton {implicitWidth:(parent.width-8)/2;implicitHeight:32;label:'Shuffle';glyph:'\uf074';selected:SpotifyDesk.playback.shuffle??false;onActivated:SpotifyDesk.action('shuffle')}
                    MusicButton {implicitWidth:(parent.width-8)/2;implicitHeight:32;label:'Repeat '+(SpotifyDesk.playback.repeat||'off');glyph:'\uf01e';onActivated:SpotifyDesk.action('repeat')}
                }
                MusicSpectrum {width:parent.width;height:44;visible:SpotifyDesk.spectrumEnabled}
                ControlSlider {width:parent.width;title:YouTubeDesk.ownsAudio?'YouTube volume':'Spotify volume';level:SpotifyDesk.volume;onEdited:v=>SpotifyDesk.action('volume',[String(Math.round(v))])}
            }
        }
        Rectangle {id:lyricCard;visible:!SpotifyDesk.zen&&window.showLyrics;x:window.lyricsView?stage.gutter+Math.max(0,(stage.width-2*stage.gutter-stage.listWidth-(window.collectionOpen?20:0)-1200)/2):player.x+player.width+stage.columnGap;y:stage.bodyTop;width:window.lyricsView?Math.min(1200,stage.width-2*stage.gutter-stage.listWidth-(window.collectionOpen?20:0)):stage.lyricWidth;height:stage.bodyHeight;radius:12;color:"transparent";border.color:"transparent"
            LyricsFollower {anchors.fill:parent;anchors.margins:16;immersive:true;controlsVisible:window.controlsShown}
        }
        Rectangle {id:listCard;z:3;visible:window.collectionOpen;x:stage.width-stage.gutter-width;y:stage.bodyTop;width:stage.listWidth;height:stage.bodyHeight;radius:12;color:Theme.alpha(Theme.ink,.9);border.color:Theme.rule
            HoverHandler {id:listHover}
            Row {id:tabs;x:14;y:14;spacing:8
                MusicButton {implicitWidth:106;implicitHeight:32;label:'Queue';glyph:'\uf03a';selected:window.collection===0;onActivated:{window.collection=0;SpotifyDesk.dispatch('queue');}}
                MusicButton {implicitWidth:130;implicitHeight:32;label:'Playlists';glyph:'\uf001';selected:window.collection===1;onActivated:{window.collection=1;if(!SpotifyDesk.playlistRows.length)SpotifyDesk.dispatch('library',['playlists']);}}
                MusicButton {implicitWidth:32;implicitHeight:32;glyph:'\uf021';Accessible.name:'Refresh collection';onActivated:{if(window.collection===0)SpotifyDesk.dispatch('queue');else if(SpotifyDesk.contextItem.id)SpotifyDesk.dispatch('context',[SpotifyDesk.contextItem.kind,SpotifyDesk.contextItem.id]);else SpotifyDesk.dispatch('library',['playlists','refresh']);}}
            }
            Item {id:collectionTitle;x:14;y:58;width:parent.width-28;height:38
                Text {width:parent.width-(back.visible?80:0);anchors.verticalCenter:parent.verticalCenter;text:window.collection===0?SpotifyDesk.queueTitle():SpotifyDesk.contextItem.title||'Your playlists · '+window.rows.length;textFormat:Text.PlainText;elide:Text.ElideRight;font.family:Appearance.font.forText(text);font.pixelSize:Appearance.textSize.section;color:Theme.paperMuted}
                MusicButton {id:back;anchors.right:parent.right;visible:window.collection===1&&!!SpotifyDesk.contextItem.id;implicitWidth:76;implicitHeight:30;label:'Back';glyph:'\uf060';onActivated:SpotifyDesk.contextItem={}}
            }
            ListView {id:tracks;x:14;y:104;width:parent.width-28;height:parent.height-y-48;clip:true;spacing:6;model:window.rows;ScrollBar.vertical:ScrollBar {}
                delegate:SpotifyRow {required property var modelData;width:tracks.width;entry:modelData;onBrowseRequested:{window.collection=1;SpotifyDesk.browse(entry);}onPlayRequested:{if(window.collection===0)SpotifyDesk.playQueued(entry);else SpotifyDesk.play(entry);}onQueueRequested:{if(['youtube','twitch'].includes(entry.kind))YouTubeDesk.enqueue(entry);else SpotifyDesk.action('queue-add',[entry.uri||entry.id]);}}
                Text {anchors.centerIn:parent;visible:tracks.count===0;width:parent.width-24;text:window.collection===0?SpotifyDesk.queueEmptyText():SpotifyDesk.loading?'Loading your music…':'No playlists loaded. Refresh to try again.';wrapMode:Text.Wrap;horizontalAlignment:Text.AlignHCenter;font.family:Appearance.font.forText(text);font.pixelSize:Appearance.textSize.body;color:Theme.widgetMuted}
            }
            MusicButton {anchors.bottom:parent.bottom;anchors.bottomMargin:10;anchors.horizontalCenter:parent.horizontalCenter;visible:window.collection===1&&!!SpotifyDesk.contextItem.id&&!!SpotifyDesk.nextPage;implicitWidth:140;implicitHeight:30;label:'Load more tracks';enabled:!SpotifyDesk.loading;onActivated:SpotifyDesk.more()}
        }
        Item {
            id:focusRoom
            visible:SpotifyDesk.zen
            anchors.fill:parent
            readonly property bool split: window.showLyrics && width >= 900 && height <= width
            readonly property bool stacked: window.showLyrics && !split
            readonly property real margin: Math.max(20, Math.min(96, width * .054))
            readonly property real half: width / 2
            readonly property real usableHeight: Math.max(1, height - 112)
            readonly property real artSize: Math.max(60, Math.min(window.artworkOnly ? 500 : 440,
                split ? half - 2 * margin : width - 2 * margin,
                usableHeight * (stacked ? .31 : .66)))
            readonly property real gap: split ? focusLyrics.x - focusAlbum.x - focusAlbum.width : 0
            Column {
                id:focusAlbum
                x: (focusRoom.split ? focusRoom.half : parent.width) / 2 - width / 2
                y: focusRoom.stacked ? 54 : Math.max(54, (parent.height - height) / 2)
                width: focusRoom.artSize
                spacing: 8
                RoundedArtwork {
                    width: parent.width
                    height: width
                    cornerRadius: 14
                    source: SpotifyDesk.albumArt
                    sourceSize: Qt.size(1200,1200)
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    Text {
                        anchors.centerIn: parent
                        visible: !SpotifyDesk.albumArt
                        text: '\uf001'
                        font.family: Appearance.font.icons
                        font.pixelSize: 44
                        color: Theme.paperMuted
                    }
                }
                Text {width:parent.width;horizontalAlignment:Text.AlignHCenter;text:SpotifyDesk.title;textFormat:Text.PlainText;wrapMode:Text.Wrap;maximumLineCount:2;elide:Text.ElideRight;font.family:Appearance.font.forText(text);font.pixelSize:Math.round(Math.max(18,Math.min(30,stage.width*.018)));font.weight:Font.DemiBold;color:Theme.paper}
                Text {visible:!!text;width:parent.width;horizontalAlignment:Text.AlignHCenter;text:SpotifyDesk.artist;textFormat:Text.PlainText;elide:Text.ElideRight;font.family:Appearance.font.forText(text);font.pixelSize:Appearance.textSize.title;color:Theme.paperMuted}
                Text {visible:!!text&&text!==SpotifyDesk.title;width:parent.width;horizontalAlignment:Text.AlignHCenter;text:SpotifyDesk.album;textFormat:Text.PlainText;elide:Text.ElideRight;font.family:Appearance.font.forText(text);font.pixelSize:Appearance.textSize.body;color:Theme.paperMuted}
            }
            LyricsFollower {
                id:focusLyrics
                visible: window.showLyrics
                width: Math.max(0, Math.min(760, (focusRoom.split ? focusRoom.half : stage.width) - 2 * focusRoom.margin))
                x: (focusRoom.split ? focusRoom.half * 1.5 : stage.width / 2) - width / 2
                y: focusRoom.stacked ? focusAlbum.y + focusAlbum.height + 16 : 56
                height: Math.max(0, stage.height - y - 56)
                immersive: true
                focusWindow: true
                controlsVisible: false
            }
        }
        Rectangle {
            id: focusTransport
            z: 2
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 12
            width: Math.min(parent.width - 24, 360)
            height: 48
            radius: 16
            color: Theme.alpha(Theme.ink, .92)
            border.color: Theme.rule
            visible: SpotifyDesk.zen
            opacity: window.transportShown ? 1 : 0
            enabled: window.transportShown
            Behavior on opacity { NumberAnimation { duration: Theme.reducedMotion ? 0 : 160 } }
            Row {
                anchors.centerIn: parent
                spacing: 6
                MusicButton { implicitWidth:46;implicitHeight:36;glyph:'\uf048';Accessible.name:'Previous track';enabled:!SpotifyDesk.trackLoading;onActivated:SpotifyDesk.action('previous') }
                MusicButton { implicitWidth:48;implicitHeight:36;glyph:SpotifyDesk.playing?'\uf04c':'\uf04b';Accessible.name:SpotifyDesk.playing?'Pause':'Play';onActivated:SpotifyDesk.action('toggle') }
                MusicButton { implicitWidth:46;implicitHeight:36;glyph:'\uf051';Accessible.name:'Next track';enabled:!SpotifyDesk.trackLoading;onActivated:SpotifyDesk.action('next') }
                MusicButton { implicitWidth:46;implicitHeight:36;glyph:'\uf03a';Accessible.name:'Toggle queue and playlists';selected:window.collectionOpen;onActivated:window.toggleQueue() }
            }
        }
        Text {visible:!SpotifyDesk.zen;x:stage.gutter;y:parent.height-34;width:parent.width-2*stage.gutter;text:SpotifyDesk.error||SpotifyDesk.statusError||SpotifyDesk.warning||'Esc / F11  restore widget     ·     Space  play / pause     ·     Tab  move between controls';textFormat:Text.PlainText;elide:Text.ElideRight;font.family:Appearance.font.forText(text);font.pixelSize:Appearance.textSize.body;color:SpotifyDesk.error||SpotifyDesk.statusError?Theme.signalRed:Theme.paperMuted}
    }
}
