import QtQuick
import QtQuick.Window
import Quickshell.Io
import qs.config
import "MissionClock.js" as Clock

Item {
    id: root
    required property string sourceName
    property bool portable: false

    readonly property string stage: sourceName.endsWith("night-dive-mangroves.jpg") ? "launch"
        : sourceName.endsWith("night-dive-screenpad.jpg") ? "trace"
        : sourceName.endsWith("night-dive-dock.jpg") ? "target"
        : sourceName.endsWith("night-dive-surface.jpg") ? "surface" : "gate"
    readonly property bool animate: visible && !Theme.reducedMotion
    readonly property string assetFolder: Paths.home + "/.config/quickshell/sensei/assets/night-dive/"
    readonly property var shot: mission[stage] ?? ({})
    readonly property bool active: !animate || run.name === stage
    readonly property real phase: animate && active ? run.phase : .46
    readonly property var sample: Clock.sample(shot.path, phase)
    readonly property real shotFade: !animate ? 1
        : Math.min(1, run.progress / .035, (1 - run.progress) / .045)
    property var run: Clock.state(Date.now(), portable)
    property var mission: ({})

    Image {
        id: backdrop
        anchors.fill: parent
        source: root.stage === "trace" ? "" : root.sourceName
        fillMode: Image.PreserveAspectCrop
        // The OLED has a 4K physical buffer even at 2× logical scaling.
        sourceSize: Qt.size(Math.min(3840, Math.ceil(root.width * Screen.devicePixelRatio)),
                            Math.min(2160, Math.ceil(root.height * Screen.devicePixelRatio)))
        asynchronous: true
    }

    FileView {
        path: root.assetFolder + "mission.json"
        onLoaded: {
            try { root.mission = JSON.parse(text()); }
            catch (error) { console.warn("Night Dive camera data:", error); }
        }
    }

    // Only the current physical scene advances at motion cadence. The wide
    // instrument follows the same run, with a separate slower paint budget.
    Timer {
        interval: root.stage === "trace" ? 90 : root.active ? 33 : 160
        repeat: true
        triggeredOnStart: true
        running: root.animate
        onTriggered: root.run = Clock.state(Date.now(), root.portable)
    }
    onPortableChanged: run = Clock.state(Date.now(), portable)

    Loader {
        anchors.fill: parent
        active: root.stage === "trace"
        sourceComponent: MissionTrace {
            mission: root.mission
            poolPlate: root.sourceName
            run: root.run
            portable: root.portable
            animate: root.animate
        }
    }

    function plateX(u) {
        return (width - backdrop.paintedWidth) / 2 + backdrop.paintedWidth * u;
    }
    function plateY(v) {
        return (height - backdrop.paintedHeight) / 2 + backdrop.paintedHeight * v;
    }

    Image {
        readonly property real tide: Math.sin(root.run.cycle * Math.PI * (root.portable ? 6 : 12))
        visible: root.stage === "gate" && root.animate
        source: visible ? Paths.url(root.assetFolder + "mission-glints.png") : ""
        x: root.plateX(.004) + tide * 9
        y: root.plateY(.004)
        width: backdrop.paintedWidth * .994
        height: backdrop.paintedHeight * .33
        fillMode: Image.Stretch
        opacity: .37 + tide * .16
        asynchronous: true
    }

    Image {
        visible: root.sample.length > 0 && root.active
        source: Paths.url(root.assetFolder + "mission-shadow.png")
        x: root.plateX(root.sample[3] ?? 0) - width / 2
        y: root.plateY(root.sample[4] ?? 0) - height / 2
        width: backdrop.paintedWidth * .10 / Math.max(1, (root.sample[2] ?? 4) / 4)
        height: width * .27
        opacity: root.shotFade * (root.stage === "target" ? .36 : .18)
    }

    Rectangle {
        visible: root.active && root.animate
            && ((root.stage === "target" && root.phase >= .48 && root.phase < .57)
                || (root.stage === "surface" && root.phase < .42))
        x: root.plateX(root.sample[5] ?? 0) - width / 2
        y: root.plateY(root.sample[6] ?? 0) - height / 2
        width: Math.max(3, backdrop.paintedWidth * .005)
        height: width
        radius: width / 2
        color: "#e9ddad"
        border.color: "#c0b38f"
        border.width: 1
        gradient: Gradient {
            GradientStop { position: 0; color: "#fff8d0" }
            GradientStop { position: 1; color: "#9c8c62" }
        }
    }

    Item {
        id: vehicle
        readonly property var poses: root.shot.poses ?? []
        readonly property int index: {
            const next = poses.findIndex(pose => pose[0] >= root.phase);
            return next < 0 ? Math.max(0, poses.length - 1) : next;
        }
        readonly property var first: poses[Math.max(0, index - 1)] ?? []
        readonly property var second: poses[index] ?? []
        readonly property real mix: first[0] === second[0] ? 1
            : (root.phase - first[0]) / (second[0] - first[0])
        x: root.plateX(root.sample[0] ?? 0)
        y: root.plateY(root.sample[1] ?? 0)
        visible: root.active && poses.length > 0
        opacity: root.shotFade

        function screenRect(pose) {
            const factor = (pose[7] ?? 0) / Math.max(.01, root.sample[2] ?? 3)
                * backdrop.paintedWidth / 3840;
            return Qt.rect(-(pose[5] ?? 0) * factor, -(pose[6] ?? 0) * factor,
                           (pose[3] ?? 0) * factor, (pose[4] ?? 0) * factor);
        }

        function atlasRect(pose) {
            const w = Math.max(1, poseTexture.implicitWidth);
            const h = Math.max(1, poseTexture.implicitHeight);
            return Qt.vector4d(((pose[1] ?? 0) + .5) / w, ((pose[2] ?? 0) + .5) / h,
                Math.max(0, (pose[3] ?? 0) - 1) / w, Math.max(0, (pose[4] ?? 0) - 1) / h);
        }

        Image {
            id: poseTexture
            source: root.stage === "trace" ? "" : Paths.url(root.assetFolder + "mission-" + root.stage + ".png")
            visible: false
            asynchronous: true
        }

        ShaderEffect {
            id: blend
            readonly property rect boundsA: vehicle.screenRect(vehicle.first)
            readonly property rect boundsB: vehicle.screenRect(vehicle.second)
            x: Math.min(boundsA.x, boundsB.x)
            y: Math.min(boundsA.y, boundsB.y)
            width: Math.max(boundsA.x + boundsA.width, boundsB.x + boundsB.width) - x
            height: Math.max(boundsA.y + boundsA.height, boundsB.y + boundsB.height) - y
            visible: poseTexture.status === Image.Ready && width > 0 && height > 0
            property var atlas: poseTexture
            property vector4d areaA: relative(boundsA)
            property vector4d areaB: relative(boundsB)
            property vector4d atlasA: vehicle.atlasRect(vehicle.first)
            property vector4d atlasB: vehicle.atlasRect(vehicle.second)
            property real weight: vehicle.mix
            fragmentShader: Paths.url(root.assetFolder + "mission-pose.qsb")

            function relative(rect) {
                const w = Math.max(1, width);
                const h = Math.max(1, height);
                return Qt.vector4d((rect.x - x) / w, (rect.y - y) / h, rect.width / w, rect.height / h);
            }
        }
    }

    Image {
        readonly property var front: root.stage === "gate" ? root.shot.front ?? [] : []
        visible: front.length === 4 && root.active
        x: root.plateX(front[0] ?? 0)
        y: root.plateY(front[1] ?? 0)
        width: backdrop.paintedWidth * (front[2] ?? 0)
        height: backdrop.paintedHeight * (front[3] ?? 0)
        source: root.stage === "gate" ? Paths.url(root.assetFolder + "gate-front.png") : ""
        asynchronous: true
    }

    Repeater {
        model: root.stage === "launch" || root.stage === "surface" ? 2 : 0
        Rectangle {
            required property int index
            readonly property real eventPhase: root.stage === "launch" ? .035 : .905
            readonly property real wave: (root.phase - eventPhase - index * .022) / .095
            readonly property var surface: root.stage === "launch"
                ? Clock.sample(root.shot.path, 0) : root.shot.surface ?? []
            visible: root.active && root.animate && wave > 0 && wave < 1 && surface.length > 0
            x: root.plateX(surface[0] ?? 0) - width / 2
            y: root.plateY(surface[1] ?? 0) - height / 2
            width: backdrop.paintedWidth * (.018 + .047 * Math.max(0, wave))
            height: width * .25
            radius: height / 2
            color: "transparent"
            border.width: 1
            border.color: "#c3eeec"
            opacity: .48 * (1 - Math.max(0, wave))
        }
    }

}
