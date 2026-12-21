import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.config
import qs.services

// The wallpaper layer, one surface per screen, below everything else.
Variants {
    model: ShellState.screens

    PanelWindow {
        id:wallpaperWindow
        required property ShellScreen modelData

        screen: modelData
        readonly property bool story: StoryWallpapers.outputs.includes(modelData.name)
            && !Wallpapers.displays[modelData.name]?.independent
        visible:!story||!StoryWallpapers.nativePlayback
        color: story?"transparent":Theme.deep

        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.namespace: "sensei-background"
        exclusionMode: ExclusionMode.Ignore

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        Wallpaper {
            visible:!wallpaperWindow.story && !nightDive.active
            decodeInBackground: true
            // A previous login's thumbnail must not take over before settings load.
            source: Wallpapers.loaded ? Wallpapers.displaySource(modelData.name) : ""
            imageFillMode: Wallpapers.displayMode((modelData?.name ?? (MachineProfile.primaryOutput||"DP-3")))
            anchors.fill: parent

            // Crisp wallpaper with a mild static dim behind workspaces.
            dim: 0.2
        }

        Loader {
            id: nightDive
            anchors.fill: parent
            readonly property string selected: String(Wallpapers.displaySource(modelData.name))
            active: !wallpaperWindow.story && Wallpapers.loaded &&
                ["mangroves", "survey", "dock", "screenpad", "surface"].some(name => selected.endsWith("/night-dive-" + name + ".jpg"))
            sourceComponent: NightDive {
                sourceName: nightDive.selected
                portable: !MachineProfile.desktop && !ShellState.screens.some(
                    screen => ShellState.isExternalOutput(screen.name))
            }
        }

        Repeater {model:wallpaperWindow.story&&!StoryWallpapers.panorama&&!StoryWallpapers.reduced?3:0
            Rectangle {required property int index;width:2;height:2;x:parent.width*(.24+index*.27);y:parent.height*(.16+index*.08);color:Theme.signalRed;opacity:.15
                SequentialAnimation on opacity {loops:Animation.Infinite;running:visible
                    NumberAnimation {to:.4;duration:1800+index*450}
                    NumberAnimation {to:.08;duration:2400+index*450}
                    PauseAnimation {duration:3500}
                }
            }
        }
        // Only under EVERYTHING. This surface is behind every window, so lines
        // on it never touch window content whatever the exclusion says.
        Scanlines {
            surface: "wallpaper"
        }
    }
}
