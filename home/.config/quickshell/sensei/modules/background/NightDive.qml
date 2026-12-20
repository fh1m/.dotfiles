import QtQuick
import qs.config
import qs.services

Item {
    id: root
    required property string sourceName
    readonly property bool launch: sourceName.endsWith("night-dive-mangroves.jpg")
    readonly property bool trace: sourceName.endsWith("night-dive-screenpad.jpg")
    readonly property bool targetZone: sourceName.endsWith("night-dive-dock.jpg")
    readonly property bool animate: visible && !Theme.reducedMotion && !StoryWallpapers.reduced
    readonly property real craftWidth: Math.min(width * .165, height * .43)
    property real phase: 0.34
    readonly property bool underway: phase > 0 && phase < 1
        && (!targetZone || phase < .48 || phase > .70)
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

    // A cubic Hermite segment keeps the planned forward speed continuous.
    // Its independent depth curve allows heave while the hull holds pitch.
    function leg(phase: real, start: real, end: real, from: real, to: real,
                 entry: real, exit: real): real {
        const duration = end - start;
        const t = Math.max(0, Math.min(1, (phase - start) / duration));
        const u = 1 - t;
        return (1 + 2 * t) * u * u * from + t * t * (3 - 2 * t) * to
            + duration * (t * u * u * entry - t * t * u * exit);
    }

    // Submerge, cross the gate and approach the target on successive displays.
    // Time is shared without asking either computer to send animation frames.
    Timer {
        interval: root.trace ? 145 : root.underway ? 33
            : root.targetZone && root.phase >= .50 && root.phase <= .66 ? 48
            : root.onStation ? 130 : 200
        running: root.animate
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            const passTime = Date.now() % 54000;
            const startsAt = root.launch ? 0 : root.targetZone ? 36000 : 18000;
            root.phase = Math.max(0, Math.min(1, (passTime - startsAt) / 18000));
        }
    }

    // Restore a readable composition if reduced motion is enabled mid-pass.
    onAnimateChanged: if (!animate) phase = .34

    function plateX(ratio: real): real {
        return (width - paintedWidth) / 2 + paintedWidth * ratio;
    }

    function plateY(ratio: real): real {
        return (height - paintedHeight) / 2 + paintedHeight * ratio;
    }

    Rectangle {
        visible: (root.targetZone || root.trace) && root.animate && root.onStation
        readonly property real pulse: (root.phase * 6) % 1
        width: 9 + pulse * Math.min(126, root.height * .2)
        height: width * .54
        x: (root.width - root.paintedWidth) / 2 + root.paintedWidth * .71 - width / 2
        y: (root.height - root.paintedHeight) / 2 + root.paintedHeight * (root.trace ? .727 : .666) - height / 2
        radius: height / 2
        border.color: "#ffd28e"
        border.width: 1
        color: "transparent"
        opacity: .52 * (1 - pulse)
    }

    Rectangle {
        visible: root.targetZone && root.animate && root.phase >= .52 && root.phase < .66
        readonly property real fall: root.ease((root.phase - .52) / .13)
        x: root.plateX(.71) - width / 2
        y: vehicle.y + vehicle.height * .78
            + (root.plateY(.666) - vehicle.y - vehicle.height * .78) * fall
        width: Math.max(3, root.craftWidth * .023)
        height: width
        radius: width / 2
        color: "#f9dcac"
        opacity: 1 - root.ease((root.phase - .638) / .021)
    }

    Item {
        id: vehicle
        visible: !root.trace && root.phase > 0 && root.phase < 1
        width: root.craftWidth
        height: width * .4375
        readonly property real t: root.phase
        readonly property bool stationKeeping: root.targetZone && t >= .48 && t <= .70
        readonly property real thrust: stationKeeping ? .16
            : root.launch ? .25 + .75 * root.ease((t - .16) / .23)
            : root.targetZone ? .15 + .70 * (1 - root.ease((t - .25) / .23)
                                             + root.ease((t - .70) / .27)) : .68
        readonly property real positionX: root.launch
            ? root.leg(t, .04, 1, .235, 1.16, 0, 1.13)
            : !root.targetZone ? -.13 + 1.29 * t
            : t < .48 ? root.leg(t, 0, .48, -.13, .71, 1.29, 0)
            : root.leg(t, .70, 1, .71, 1.16, 0, 1.5)
        readonly property real positionY: root.launch
            ? .185 + .245 * root.ease((t - .02) / .53)
            : !root.targetZone ? .43 + .112 * root.ease((t - .06) / .59)
            : .542 + .022 * root.ease(t / .46) - .25 * root.ease((t - .74) / .26)
        x: root.plateX(positionX) - width / 2
        y: root.plateY(positionY) - height / 2
            + (root.animate && stationKeeping ? 1.1 * Math.sin((t - .48) * 21) : 0)
        rotation: root.launch ? 3.8 * Math.sin(Math.PI * root.ease(t / .68))
            : root.targetZone ? -4 * root.ease((t - .76) / .24) : 0
        opacity: root.launch && root.animate ? root.ease(t / .06) : 1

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
                opacity: root.animate ? .25 * vehicle.thrust * (1 - wake) : 0
            }
        }

        Image {
            x: vehicle.width * .88
            y: vehicle.height * .38 - height / 2
            width: vehicle.width * .87
            height: width * .36
            source: Paths.url(Paths.home + "/.config/quickshell/sensei/assets/night-dive/light.png")
            opacity: root.targetZone ? .17 : .07
            mipmap: true
        }

        Image {
            anchors.fill: parent
            source: Paths.url(Paths.home + "/.config/quickshell/sensei/assets/night-dive/vehicle.png")
            sourceSize.width: 960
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
                opacity: root.animate && root.targetZone ? .34 * scan * (1 - pulse) : 0
            }
        }
    }

    Image {
        visible: !root.launch && !root.targetZone && !root.trace
            && root.phase > .39 && root.phase < .58
        x: root.plateX(.518)
        y: root.plateY(.317)
        width: root.paintedWidth * .035
        height: root.paintedHeight * .484
        source: Paths.url(Paths.home + "/.config/quickshell/sensei/assets/night-dive/gate-front.png")
    }

}
