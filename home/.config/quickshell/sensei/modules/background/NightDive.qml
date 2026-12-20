import QtQuick
import qs.config
import qs.services

Item {
    id: root
    required property string sourceName
    readonly property bool launch: sourceName.endsWith("night-dive-mangroves.jpg")
    readonly property bool trace: sourceName.endsWith("night-dive-screenpad.jpg")
    readonly property bool dock: sourceName.endsWith("night-dive-dock.jpg")
    readonly property bool animate: visible && !Theme.reducedMotion && !StoryWallpapers.reduced
    readonly property real craftWidth: Math.min(width * .165, height * .43)
    readonly property real targetX: launch ? .68 : dock ? .77 : .69
    property real phase: 0.34
    readonly property bool underway: (phase >= .025 && phase < .34) || (phase >= .71 && phase < .97)
    readonly property bool onStation: phase >= .34 && phase < .71
    readonly property real paintedWidth: backdrop.paintedWidth
    readonly property real paintedHeight: backdrop.paintedHeight

    Image {
        id: backdrop
        anchors.fill: parent
        source: root.sourceName
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(root.width, root.height)
        asynchronous: true
    }

    function ease(value: real): real {
        const t = Math.max(0, Math.min(1, value));
        return t * t * (3 - 2 * t);
    }

    // A slow approach, a pause to survey, and a departure through the edge.
    // Time is shared without asking either computer to send animation frames.
    Timer {
        interval: root.trace ? 145 : root.underway ? 48 : root.onStation ? 135 : 200
        running: root.animate
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            const passTime = Date.now() % 54000;
            const startsAt = root.launch ? 0 : root.dock ? 36000 : 18000;
            root.phase = Math.max(0, Math.min(1, (passTime - startsAt) / 18000));
        }
    }

    // Restore a readable composition if reduced motion is enabled mid-pass.
    onAnimateChanged: if (!animate) phase = .34

    Rectangle {
        visible: !root.launch && !root.dock && root.animate && root.onStation
        readonly property real pulse: (root.phase * 6) % 1
        width: 9 + pulse * Math.min(126, root.height * .2)
        height: width * .54
        x: (root.width - root.paintedWidth) / 2 + root.paintedWidth * .76 - width / 2
        y: (root.height - root.paintedHeight) / 2 + root.paintedHeight * .705 - height / 2
        radius: height / 2
        border.color: "#e485a4"
        border.width: 1
        color: "transparent"
        opacity: .52 * (1 - pulse)
    }

    Item {
        id: vehicle
        visible: !root.trace && root.phase >= .025 && root.phase < .97
        width: root.craftWidth
        height: width * .4375
        readonly property real approach: root.ease((root.phase - .03) / .31)
        readonly property real departure: root.ease((root.phase - .72) / .28)
        readonly property real targetY: root.launch ? .53 : root.dock ? .67 : .60
        readonly property real survey: root.ease((root.phase - .32) / .39)
        x: root.width * (-.18 + (root.targetX + .18) * approach
            + .035 * survey + (1.165 - root.targetX) * departure) - width / 2
        y: root.height * (targetY - (root.launch ? .27 : .11) * (1 - approach) - (root.dock ? .02 : .11) * departure)
            - height / 2 + (root.animate ? 4 * Math.sin(root.phase * Math.PI * 8) : 0)
        rotation: -9 + 7 * approach - 4 * departure
            + (root.animate ? 2 * Math.sin(root.phase * Math.PI * 8) * survey * (1 - departure) : 0)
        opacity: root.ease(root.phase / .09) * (1 - root.ease((root.phase - .93) / .07))

        Repeater {
            model: 6
            Rectangle {
                required property int index
                readonly property real wake: (root.phase * 14 + index / 6) % 1
                x: vehicle.width * (.10 - .43 * wake)
                y: vehicle.height * (.49 + Math.sin(index * 1.56) * wake * .19)
                width: 3 + 4 * wake
                height: width
                radius: width / 2
                color: "#88b6e9"
                opacity: root.animate ? .42 * (1 - wake) : 0
            }
        }

        Image {
            x: vehicle.width * .88
            y: vehicle.height * .38 - height / 2
            width: vehicle.width * .87
            height: width * .36
            source: Paths.url(Paths.home + "/.config/quickshell/sensei/assets/night-dive/light.png")
            opacity: .42 + .30 * vehicle.survey
            mipmap: true
        }

        Image {
            anchors.fill: parent
            source: Paths.url(Paths.home + "/.config/quickshell/sensei/assets/night-dive/vehicle.png")
            sourceSize.width: 480
        }

        Repeater {
            model: 2
            Rectangle {
                required property int index
                readonly property real pulse: ((root.phase - .35) * 7 + index * .5 + 7) % 1
                readonly property real scan: root.ease((root.phase - .34) / .06)
                    * (1 - root.ease((root.phase - .66) / .08))
                width: 14 + pulse * vehicle.width * 1.14
                height: width * .49
                x: vehicle.width * .88 - width / 2
                y: vehicle.height * .46 - height / 2
                radius: height / 2
                color: "transparent"
                border.color: "#8fd4ff"
                border.width: 1
                opacity: root.animate && !root.launch ? .52 * scan * (1 - pulse) : 0
            }
        }
    }
}
