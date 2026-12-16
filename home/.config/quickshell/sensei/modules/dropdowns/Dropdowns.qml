import QtQuick
import QtQuick.Window
import QtQuick.Controls
import Quickshell.Io
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.components
import qs.config
import qs.services

// The layer the bar dropdowns live on. The surface is sized to the panel and
// nothing more. `sensei-popup` is not blurred (home/.config/hypr/custom-setup.lua
// sets `blur = false`), but that is one setting: a theme that turns blur on
// would frost whatever a full-screen surface covers, so the surface stays
// panel-sized. It anchors top-left with a
// zero exclusive zone, which puts its origin on the bar's, and slides down from
// under the bar in QML — Hyprland's own layer animation is off for this
// namespace, see external/hypr-sensei.lua.
Variants {
    id: dropdowns
    property var pins: ({})
    model: {
        const slots = [];
        for (const screen of ShellState.screens) {
            if (screen) slots.push(screen.name + ":0", screen.name + ":1");
        }
        return slots;
    }

    function recordPin(output, pin) {
        const next = Object.assign({}, pins);
        if (pin) next[output] = pin;
        else delete next[output];
        pins = next;
        ShellState.pinnedDropdowns = Object.values(next).map(pin => pin.name);
    }

    PanelWindow {
        id: popup

        required property string modelData
        readonly property string outputName: modelData.slice(0, -2)
        readonly property int slot: Number(modelData.slice(-1))
        readonly property var outputScreen: ShellState.screens.find(screen => screen.name === outputName)
        readonly property string slotSuffix: slot === 0 ? "" : "-secondary"
        Component.onDestruction: {
            if (sticky && dropdowns.pins[outputName]?.slot === slot)
                dropdowns.recordPin(outputName, null);
        }
        IpcHandler {
            target:'popup-'+popup.outputName+popup.slotSuffix
            function state():string{return JSON.stringify({visible:popup.visible,name:popup.current,edge:popup.anchorEdge,x:popup.margins.left,y:popup.contentOriginY,width:popup.width,height:popup.height,anchor:popup.anchorX,output:popup.outputScreen.name});}
            function pinned():bool { return popup.sticky; }
            function togglePin():void { if (popup.visible) popup.toggleSticky(); }
            // Focus diagnostics deliberately exclude text, labels and passwords.
            function focusState():string {
                let fields=[];
                function walk(item) {
                    if(!item)return;
                    if(typeof item.echoMode==='number'&&typeof item.selectByMouse==='boolean')
                        fields.push({focus:item.focus,active:item.activeFocus,visible:item.visible,enabled:item.enabled,password:item.echoMode!==TextInput.Normal});
                    for(const child of (item.children||[]))walk(child);
                }
                walk(content.item);
                return JSON.stringify({visible:popup.visible,requested:popup.requestedHere,enabled:holder.enabled,windowActive:holder.Window.active,fields:fields});
            }
        }

        // Keep-off-the-edge margin, and the gap below the bar.
        readonly property real edge: 12
        readonly property real gap: 8
        property string anchorEdge: "top"
        readonly property bool bottomPanel: anchorEdge === "bottom"
        readonly property real topInset: ShellState.barInset(outputScreen?.name??"",'top')
        readonly property real bottomInset: ShellState.barInset(outputScreen?.name??"",'bottom')
        readonly property real contentOriginY: bottomPanel?(outputScreen?.height??1080)-bottomInset-height-margins.bottom:((current==='calendar'||current==='weather')?0:topInset)+margins.top
        readonly property real surfaceInset: bottomPanel ? 0 : 6

        // Which panel the loader holds, and where the surface sits. Both lag
        // ShellState: `current` so the panel stays drawn while it slides back
        // up, `anchorX` so the surface never moves under a panel that is still
        // on screen — binding it straight to ShellState.dropdownAnchorX made a
        // swap teleport the outgoing panel to the incoming readout first.
        property string current: ""
        property bool requestedHere: false
        property real anchorX: ShellState.dropdownAnchorX
        // The surface is sized to the panel, but a panel that animates its own
        // height between two inner views exposes a stable `surfaceHeight` (the
        // taller of the two) so the *surface* never reconfigures mid-animation
        // -- only the visible panel inside it grows and shrinks. Reconfiguring
        // the layer every frame is exactly what made the height animation
        // stutter; see implicitHeight below.
        // Estimate geometry while QML loads. Keep the surface unmapped until
        // the loader is ready and its height has settled, so it opens without
        // an empty frame or a jump during the reveal.
        readonly property real loadingHeight: {
            if (bottomPanel) return 490;
            switch (current) {
            case "spotify": return 834;
            case "code": return 760;
            case "docker": return 800;
            case "calendar": case "weather": return 862;
            case "system": return 696;
            case "sound": return 616;
            case "notifications": return 610;
            case "wifi": return 1008;
            default: return 520;
            }
        }
        readonly property real chromeHeight: 32
        readonly property real panelHeight: chromeHeight + (content.item?.surfaceHeight ?? content.item?.implicitHeight ?? loadingHeight)
        property bool sticky: false
        readonly property bool canDismissOutside: requestedHere && !sticky && !(ShellState.instrumentPinned && current === "engineering")
        function toggleSticky():void {
            if (!sticky && dropdowns.pins[outputName]) return;
            sticky = !sticky;
            dropdowns.recordPin(outputName, sticky ? {
                slot: slot, name: current, center: margins.left + width / 2, window: popup
            } : null);
            outsideClose.stop();
            if (sticky) ShellState.dropdown = "";
            else routeTimer.restart();
        }

        // 0 hidden, 1 fully out. This only slides the panel *inside* the
        // surface; the surface's own fade is the compositor's, from the
        // `animation = fade` layer rule.
        property real reveal: 0
        property real measuredHeight: 0
        property int stableFrames: 0
        property bool surfaceReady: false
        property real firstHeight: 0
        readonly property real desiredHeight: Math.max(1, Math.min((outputScreen?.height ?? 1080) - topInset - bottomInset - 2 * gap, Math.round(panelHeight + 2 * surfaceInset)))

        // Hyprland refocuses the pointer the moment a focus grab starts. When
        // that lands with the pointer still on the bar, the bar loses its hover
        // state until the mouse moves, so the readout just clicked stops looking
        // clickable. The grab is only there to catch clicks outside the bar and
        // making one of those means moving off the bar first, so it holds until
        // the pointer leaves and then stays armed until the dropdown closes.
        property bool grabArmed: false
        // How far above its resting place the panel starts, i.e. how much of it
        // is still behind the bar at the start of the slide.
        readonly property real slide: Theme.reducedMotion ? 0 : 6
        readonly property bool blockedByPackagePrompt: current === "system" && ShellState.packagePromptPid > 0

        IpcHandler {target:"popupmotion-"+popup.outputName+popup.slotSuffix;function contentState():string {let texts=[];function walk(n,a){if(!n)return;let opacity=a*(n.opacity===undefined?1:n.opacity);if(n.visible===false||opacity<0.8)return;if(typeof n.text==='string'&&n.text.trim())texts.push(n.text.slice(0,160));for(let c of (n.children||[]))walk(c,opacity);}walk(content.item,1);return JSON.stringify({current:popup.current,texts:texts});}function state():string {return JSON.stringify({current:popup.current,reveal:popup.reveal,loaderReady:content.status===Loader.Ready,ready:popup.surfaceReady,width:popup.width,height:popup.height,panelHeight:popup.panelHeight,requestedHeight:popup.implicitHeight,measuredHeight:popup.measuredHeight,stableFrames:popup.stableFrames,open:openAnim.running,close:closeAnim.running,swap:swapAnim.running});}}
        function reserveCompanion():void {
            const y=popup.contentOriginY;
            ShellState.reserveCompanion('dropdown-'+popup.modelData,outputScreen?.name||'',popup.margins.left,y,popup.width,popup.height,popup.visible);
        }
        onVisibleChanged:reserveCompanion()
        onWidthChanged:reserveCompanion()
        onHeightChanged:reserveCompanion()
        onMarginsChanged:reserveCompanion()
        screen: outputScreen
        color: "transparent"
        mask: Region { width: (popup.sticky || popup.requestedHere) ? popup.width : 0; height: popup.height }
        visible: current !== "" && surfaceReady && !ShellState.externalDialogOpen && !blockedByPackagePrompt

        implicitWidth: Math.min((outputScreen?.width ?? 1920) - 2 * edge, 2 * surfaceInset + (current === "zondo" ? 640 : (current === "monitor" || current === "clipboard" || current === "usb" || current === "phone" || current === "oasis") ? 1040 : current === "external-display" ? 440 : current === "code" ? 1100 : current === "spotify" ? (SpotifyDesk.page>=7?1840:1080) : current === "docker" ? 1080 : current === "sound" ? 920 : current === "bluetooth" ? 620 : (current === "calendar" || current === "weather") ? 1080 : current === "comic" ? 740 : (current === "displays" || current === "camera" || current === "engineering") ? 740 : current === "controllers" ? 740 : current === "radio" ? 740 : current === "ethernet" ? 596 : current === "power" ? 500 : current === "notifications" ? 510 : current === "system" || current === "ident" ? 596 : 380))
        // Fixed to the panel. Animating this instead would reconfigure the layer
        // surface on every frame, which Hyprland cannot keep up with — that is
        // what made the slide stutter.
        implicitHeight: firstHeight > 0 ? firstHeight : desiredHeight

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "sensei-popup"
        readonly property bool glassChrome: current === "system" && Quickshell.env("SENSEI_LAUNCHER_BLUR") !== "0"
        property Region chromeBlurRegion: Region { item: chrome }
        BackgroundEffect.blurRegion: visible && glassChrome && reveal >= 0.99 ? chromeBlurRegion : null
        // OnDemand plus the focus grab below: the grab hands the surface the
        // keyboard while it is up, so Escape and the passphrase field get keys
        // without the surface stealing them from everything else.
        WlrLayershell.keyboardFocus: popup.visible && (popup.sticky || (popup.requestedHere && ShellState.dropdown === popup.current)) ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        exclusionMode: (current === "calendar" || current === "weather") ? ExclusionMode.Ignore : ExclusionMode.Normal
        exclusiveZone: 0

        anchors {
            top: !(popup.bottomPanel)
            bottom: popup.bottomPanel
            left: true
        }

        margins.top: popup.bottomPanel?0:((current==='calendar'||current==='weather')?topInset:0)+gap-surfaceInset
        margins.bottom: popup.bottomPanel?gap:0
        margins.left: Math.round(Math.max(popup.edge,Math.min((popup.anchorX||((popup.screen?.width??1920)/2))-popup.implicitWidth/2,(popup.screen?.width??1920)-popup.implicitWidth-popup.edge)))

        // Open, close and swap are three explicit animations rather than one
        // Behavior on `reveal`. A swap has to take the old panel out, change the
        // panel underneath, and bring the new one back in; a Behavior only ever
        // sees the end value, which is why switching dropdowns used to flash.
        NumberAnimation {
            id: openAnim

            target: popup
            property: "reveal"
            to: 1
            duration: Theme.reducedMotion ? 0 : Theme.motionReveal
            easing.type: Easing.OutCubic
            onFinished: popup.firstHeight = 0
        }

        Timer {
            id: presentTimer
            interval: 16
            onTriggered: {
                if (!popup.requestedHere || popup.current === "" || ShellState.dropdown !== popup.current || content.status !== Loader.Ready) return;
                if (popup.panelHeight <= 0) { restart(); return; }
                if (!popup.surfaceReady) {
                    const measured = Math.round(popup.panelHeight);
                    if (popup.measuredHeight !== measured) {
                        popup.measuredHeight=measured;
                        restart();
                        return;
                    }
                    popup.firstHeight=popup.desiredHeight;
                    popup.surfaceReady=true;
                    restart();
                    return;
                }
                // A late data/layout change must not resize a mapping layer.
                if (Math.round(popup.width) !== Math.round(popup.implicitWidth) || Math.round(popup.height) !== Math.round(popup.implicitHeight)) { restart(); return; }
                openAnim.start();
            }
        }

        SequentialAnimation {
            id: closeAnim
            NumberAnimation { target: popup; property: "reveal"; to: 0; duration: Theme.reducedMotion ? 0 : Theme.motionDismiss; easing.type: Easing.InCubic }
            // Keep the last panel instantiated: rebuilding a large QML tree on
            // every click was costing hundreds of milliseconds.
            ScriptAction { script: {popup.surfaceReady=false;popup.firstHeight=0;releaseCache.restart();} }
        }
        Timer {id:releaseCache;interval:20000;onTriggered:if(!popup.requestedHere&&!popup.visible)popup.current="";}

        SequentialAnimation {
            id: swapAnim

            property string next: ""
            property real nextX: 0
            property string nextEdge: "top"

            NumberAnimation {
                target: popup
                property: "reveal"
                to: 0
                duration: Theme.reducedMotion ? 0 : 85
                easing.type: Easing.InCubic
            }
            // The surface moves and resizes to the incoming panel here, with
            // nothing drawn in it.
            ScriptAction {
                script: {
                    popup.anchorX = swapAnim.nextX;
                    popup.anchorEdge = swapAnim.nextEdge;
                    popup.surfaceReady=false;
                    popup.firstHeight=0;
                    popup.current = swapAnim.next;
                }
            }
            ScriptAction { script: presentTimer.restart() }
        }

        Timer { id: routeTimer; interval: 0; onTriggered: popup.routeDropdown() }

        function routeDropdown(): void {
                if (popup.sticky) return;
                const requested = ShellState.dropdown;
                const wantedScreen = ShellState.dropdownOutput(ShellState.dropdownOriginScreen);
                const pin = dropdowns.pins[popup.outputName];
                const selectedSlot = pin?.slot === 0 ? 1 : 0;
                const want = popup.outputName === wantedScreen && popup.slot === selectedSlot && requested !== pin?.name ? requested : "";
                const nextEdge = ShellState.dropdownEdge;
                const nextAnchor = pin ? (pin.center < (popup.outputScreen?.width ?? 0) / 2 ? popup.outputScreen?.width ?? 0 : popup.edge) : ShellState.dropdownAnchorX;
                const wasRequested = popup.requestedHere;
                popup.requestedHere = want !== "";
                // Activity on a different output must not keep this hidden
                // panel alive or restart its dismissal/cache deadline.
                if (want === "" && !wasRequested) {
                    if (popup.current !== "" && !releaseCache.running && !closeAnim.running) releaseCache.start();
                    return;
                }
                releaseCache.stop();

                // **The ID editor arms at once.** It is typed into the moment
                // it opens, from a click on the bar -- and with the pointer
                // still over the bar, an unarmed grab left the surface without
                // the keyboard (measured: the editor's window went active and
                // lost it again 4 ms later, and a key typed then never arrived)
                // until the pointer moved into the panel. The other panels are
                // reached by moving into them first, and keep the wait.
                popup.grabArmed = want !== "" && (!ShellState.barHovered || want === "code" || want === "ident" || want === "comic" || want === "clipboard" || want === "monitor");

                outsideClose.stop();
                popup.stableFrames=0; popup.measuredHeight=0;
                presentTimer.stop();
                openAnim.stop();
                swapAnim.stop();
                closeAnim.stop();

                if (want === "") {
                    // Complete the content transition before unmapping its surface.
                    if (popup.current !== "") closeAnim.start();
                } else if (popup.current === "" || popup.current === want || !popup.surfaceReady) {
                    // Nothing showing, or the same panel caught mid-close.
                    popup.anchorX = nextAnchor;
                    popup.anchorEdge = nextEdge;
                    if (popup.current === "" || !popup.surfaceReady) {popup.reveal = 0; popup.surfaceReady=false;}
                    popup.current = want;
                    // Let the new surface and loader acquire their final size first.
                    presentTimer.restart();
                } else {
                    swapAnim.next = want;
                    swapAnim.nextX = nextAnchor;
                    swapAnim.nextEdge = nextEdge;
                    swapAnim.start();
                }
            }

        Connections {
            target: ShellState
            function onDropdownChanged(): void { routeTimer.restart(); }
            function onDropdownStampChanged(): void { routeTimer.restart(); }
            function onDropdownOriginScreenChanged(): void { routeTimer.restart(); }
            function onDropdownEdgeChanged(): void { routeTimer.restart(); }
            function onExternalDialogOpenChanged(): void {
                popup.grabArmed = false;
                if(ShellState.externalDialogOpen) focusReturn.stop();
                else if(popup.current!=="") focusReturn.restart();
            }

            function onBarHoveredChanged(): void {
                if (!ShellState.barHovered && popup.current !== "" && !ShellState.externalDialogOpen && !focusReturn.running)
                    popup.grabArmed = true;
            }
        }

        // A click anywhere outside closes. The bar is in the list so clicking
        // another readout reaches it and switches dropdowns in one go.
        HyprlandFocusGrab {
            active: popup.visible && popup.canDismissOutside && !Den.nativeSharing && popup.grabArmed && popup.reveal > 0.99 && !openAnim.running && !swapAnim.running && !presentTimer.running && ShellState.dropdown === popup.current && !ShellState.externalDialogOpen
            windows: [popup].concat(popup.current==='spotify'&&SpotifyDesk.videoWindow?[SpotifyDesk.videoWindow]:[]).concat(Object.values(dropdowns.pins).map(pin => pin.window)).concat(Object.values(ShellState.barWindows)).filter(w => w !== null)
            onCleared: if (popup.visible && popup.canDismissOutside && ShellState.dropdown === popup.current && !ShellState.barHovered && popup.grabArmed && !ShellState.externalDialogOpen && popup.reveal > 0.99 && !openAnim.running && !swapAnim.running && !presentTimer.running && !focusReturn.running) outsideClose.restart()
        }

        // Modal focus grabs exclude Lan Mouse's edge surfaces. During sharing,
        // preserve cursor freedom and dismiss passively on actual app/monitor focus.
        Connections {target:Hyprland
            function onRawEvent(event){
                if(!Den.nativeSharing||!popup.canDismissOutside||popup.current===""||!popup.grabArmed||ShellState.externalDialogOpen||popup.reveal<.99||openAnim.running||swapAnim.running)return;
                if(event.name==='activewindow'&&String(event.data).split(',')[0])outsideClose.restart();
                if(event.name==='focusedmon'&&String(event.data).split(',')[0]!==popup.outputScreen.name)outsideClose.restart();
            }
        }

        Timer { id: focusReturn; interval: 260; onTriggered: if(popup.current!==""&&!ShellState.externalDialogOpen) popup.grabArmed=true }

        Timer { id: outsideClose; interval: 0; onTriggered: if (popup.canDismissOutside && ShellState.dropdown === popup.current && !ShellState.barHovered && !ShellState.externalDialogOpen && popup.reveal > 0.99) ShellState.dropdown = "" }

        FocusScope {
            id: holder

            focus: popup.visible && (popup.sticky || popup.requestedHere) && holder.Window.active
            // Soft elevation without rendering the entire popup into another texture.

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: popup.surfaceInset
            anchors.rightMargin: popup.surfaceInset
            height: popup.panelHeight
            opacity: popup.reveal
            enabled: popup.visible && (popup.sticky || (popup.requestedHere && ShellState.dropdown === popup.current)) && popup.reveal > 0.85
            // Slides down into place from under the bar. Whatever is still above
            // the surface top is simply not drawn, so the bar hides it.
            y: popup.surfaceInset + (popup.bottomPanel ? 1 : -1) * popup.slide * (1 - popup.reveal)

            // A dropdown that has an inner view open (the Wi-Fi settings view)
            // takes Escape to step back out of it first; otherwise Escape
            // closes the dropdown.
            Keys.onEscapePressed: {
                if (content.item && content.item.canGoBack === true)
                    content.item.goBack();
                else if (!popup.sticky)
                    ShellState.dropdown = "";
            }

            // Below a short view the surface is sized to the taller one, so
            // there is transparent space under the visible panel; a click there
            // closes the dropdown like any click off it. Zero-height, and so
            // inert, for a panel that fills the surface.
            MouseArea {
                anchors.top: contentViewport.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                onClicked: if (popup.canDismissOutside) ShellState.dropdown = ""
            }

            // Keep a cold panel unmapped until its asynchronous tree is ready.
            // A full-sized placeholder looked like a black flash before controls.
            Rectangle {
                id: chrome
                width: parent.width
                height: popup.chromeHeight
                color: popup.glassChrome ? Theme.alpha(Theme.surfaceOne, 0.78) : Theme.surfaceOne
                Text {
                    anchors.right: pinButton.left
                    anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    visible: popup.sticky
                    text: "Pinned"
                    color: Theme.paperMuted
                    font.family: Appearance.font.accent
                    font.pixelSize: Appearance.size.katakana
                }
                ToolButton {
                    id: pinButton
                    anchors.right: parent.right
                    anchors.rightMargin: 5
                    anchors.verticalCenter: parent.verticalCenter
                    width: 34
                    height: 28
                    checkable: true
                    enabled: popup.sticky || !dropdowns.pins[popup.outputName]
                    checked: popup.sticky
                    Accessible.name: checked ? "Unpin widget" : "Keep widget open"
                    onClicked: popup.toggleSticky()
                    contentItem: Text {
                        text: "󰐃"
                        color: parent.checked ? Theme.signalRed : Theme.paperMuted
                        font.family: Appearance.font.barUi
                        font.pixelSize: 17
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                    background: Rectangle {
                        radius: 4
                        color: parent.hovered || parent.visualFocus ? Theme.alpha(Theme.text, .12) : "transparent"
                        border.width: parent.visualFocus ? 1 : 0
                        border.color: Theme.signalRed
                    }
                }
            }
            Flickable {
                id:contentViewport
                width:parent.width
                y: popup.chromeHeight
                height:Math.max(1,Math.min(popup.panelHeight,popup.height-2*popup.surfaceInset)-y)
                contentHeight:content.height
                clip:true
                interactive:popup.current!=='spotify'&&contentHeight>height
                boundsBehavior:Flickable.StopAtBounds
                ScrollBar.vertical:DeskScrollBar {}
            Loader {
                id: content
                // Heavy panels instantiate over multiple event-loop turns so
                // clicking a readout never blocks the bar's first response.
                asynchronous: true
                onStatusChanged: {
                    if (status === Loader.Ready && popup.requestedHere && popup.current !== "" && ShellState.dropdown === popup.current) {
                        popup.stableFrames=0;
                        presentTimer.restart();
                    } else if (status === Loader.Error) {
                        console.error("Dropdown failed to load:", popup.current);
                        popup.surfaceReady=false;
                        if (popup.requestedHere && ShellState.dropdown === popup.current) {
                            ShellState.dropdown="";
                            Quickshell.execDetached(["notify-send", "Panel unavailable", "The panel could not load. Check the Quickshell log and try again."]);
                        }
                    }
                }
                opacity: status === Loader.Ready ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.reducedMotion ? 0 : Theme.motionAck; easing.type: Easing.OutCubic } }

                width: Math.max(1,popup.implicitWidth-2*popup.surfaceInset)
                active: popup.current !== ""

                sourceComponent: {
                    switch (popup.current) {
                    case "code": return codePanel;
                    case "docker": return dockerPanel;
                    case "usb": return usbPanel;
                    case "phone": return phonePanel;
                    case "oasis": return null; // Noesis opens its own window; see services/NoesisBridge.qml
                    case "comic": return comicPanel;
                    case "spotify": return spotifyPanel;
                    case "sound": return soundPanel;
                    case "notifications": return notificationsPanel;
                    case "weather": return weatherPanel;
                    case "calendar": return calendarPanel;
                    case "external-display": return externalDisplayPanel;
                    case "ethernet":return ethernetPanel;
                    case "camera":return cameraPanel;
                    case "engineering":return engineeringPanel;
                    case "zondo": return zondoPanel;
                    case "controllers":return controllerPanel;
                    case "radio":return radioPanel;
                    case "displays": return displaysPanel;
                    case "monitor": return monitorPanel;
                    case "clipboard": return clipboardPanel;
                    case "ident":
                        return identPanel;
                    case "wifi":
                        return wifiPanel;
                    case "bluetooth":
                        return bluetoothPanel;
                    case "power":
                        return powerPanel;
                    case "system":
                        return systemPanel;
                    default:
                        return null;
                    }
                }
            }

            }
            Component {
                id: identPanel

                OperatorDropdown {
                    width: holder.width
                }
            }

            Component {
                id: wifiPanel

                WifiDropdown {
                    width: holder.width
                }
            }

            Component {
                id: bluetoothPanel

                BluetoothDropdown {
                    width: holder.width
                }
            }

            Component { id: codePanel; CodeDropdown { width: holder.width } }
            Component { id: dockerPanel; DockerDropdown { width: holder.width } }
            Component { id: usbPanel; UsbDropdown { width: holder.width } }
            Component { id: phonePanel; PhoneDropdown { width: holder.width } }
            Component { id: comicPanel; ComicDropdown { width: holder.width } }
            Component {id:controllerPanel;ControllerDropdown {width:holder.width}}
            Component { id: radioPanel; RadioDropdown { width:holder.width;hostWindow:popup } }
            Component { id: spotifyPanel; SpotifyDropdown { width: holder.width;hostWindow:popup;outputName:popup.outputScreen?.name||"" } }
            Component { id: soundPanel; SoundDropdown { width: holder.width } }
            Component { id: notificationsPanel; NotificationCenter { width: holder.width } }
            Component { id: weatherPanel; WeatherDropdown { width: holder.width } }
            Component { id: calendarPanel; CalendarDropdown { width: holder.width } }
            Component {id:externalDisplayPanel;ExternalDisplayDropdown {width:holder.width}}
            Component {id:ethernetPanel;EthernetDropdown {width:holder.width}}
            Component {id:engineeringPanel;EngineeringDropdown {width:holder.width;outputName:popup.outputScreen.name}}
            Component {id:zondoPanel;ZondoWorkspace {width:holder.width;opened:popup.requestedHere && popup.current === "zondo"}}
            Component {id:cameraPanel;CameraDropdown {width:holder.width;outputName:popup.outputScreen.name}}
            Component { id: displaysPanel; DisplayWallpapers { width: holder.width } }
            Component { id: monitorPanel; MonitorDropdown { width: holder.width } }
            Component { id: clipboardPanel; ClipboardDropdown { width: holder.width } }
            Component {
                id: systemPanel
                SystemDropdown { width: holder.width }
            }

            Component {
                id: powerPanel

                PowerDropdown {
                    width: holder.width
                }
            }
        }
    }
}
