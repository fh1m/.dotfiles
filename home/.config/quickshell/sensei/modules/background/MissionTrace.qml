import QtQuick
import QtQuick.Shapes
import qs.components
import "MissionClock.js" as Clock

// A view of the illustrated run, rendered from its world-space waypoints.
Item {
    id: root
    required property var mission
    required property url poolPlate
    required property var run
    required property bool portable
    required property bool animate

    readonly property var inks: ["#42b8ed", "#62f3e0", "#ffad78", "#8cebb0"]
    readonly property color signal: inks[run.index] ?? inks[1]
    readonly property var scenes: ["mangroves", "survey", "dock", "surface"]
    readonly property int stageIndex: portable || !animate ? 1 : run.index
    function sceneSource(index) {
        return String(poolPlate).replace(/screenpad\.jpg$/, scenes[index] + ".jpg");
    }
    readonly property var pose: Clock.sample(mission[run.name]?.path, run.phase)
    readonly property real mapWidth: width * .63
    readonly property real depthLeft: width * .73
    readonly property real depthWidth: width * .23

    function mapX(meters) { return width * .045 + mapWidth * ((meters + 9) / 18); }
    function mapY(meters) { return height * (.37 + .46 * ((meters - .1) / 5.1)); }
    function depthY(meters) { return height * (.39 + .36 * (1 - meters / 2.13)); }

    Rectangle { anchors.fill: parent; color: "#070f17" }

    Wallpaper {
        anchors.fill: parent
        source: root.sceneSource(root.stageIndex)
        decodeInBackground: true
        fadeDuration: 900
        dim: .56
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: "#bb08131b" }
            GradientStop { position: .35; color: "#9c09151e" }
            GradientStop { position: .63; color: "#8909141d" }
            GradientStop { position: .83; color: "#3209141d" }
            GradientStop { position: 1; color: "#1509141d" }
        }
    }

    Rectangle {
        x: root.width * .707
        y: root.height * .34
        width: root.width * .267
        height: root.height * .54
        radius: 4
        color: "#be08131d"
        border.color: "#58638b9c"
    }

    Row {
        x: root.width * .045
        y: root.height * .045
        width: root.width * .929
        height: root.height * .235
        spacing: 8

        Repeater {
            model: root.scenes.length
            Item {
                required property int index
                readonly property bool current: index === root.stageIndex
                width: (parent.width - parent.spacing * (root.scenes.length - 1)) / root.scenes.length
                height: parent.height
                Rectangle { anchors.fill: parent; color: "#0b1c26" }
                Image {
                    anchors.fill: parent
                    anchors.margins: 2
                    source: root.sceneSource(index)
                    sourceSize: Qt.size(Math.ceil(width * 2), 0)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    opacity: parent.current ? 1 : .67
                }
                Rectangle {
                    anchors.fill: parent
                    color: "transparent"
                    border.width: parent.current ? 2 : 1
                    border.color: parent.current ? root.signal : "#6581a1af"
                }
                Rectangle {
                    anchors.left: parent.left
                    anchors.bottom: parent.bottom
                    height: 3
                    width: parent.width * (parent.current ? root.run.progress : 1)
                    visible: parent.current || (!root.portable && index < root.stageIndex)
                    color: parent.current ? root.signal : "#899cc6cb"
                }
            }
        }
    }

    Canvas {
        id: charts
        anchors.fill: parent
        onPaint: {
            const g = getContext("2d");
            g.reset();
            g.clearRect(0, 0, width, height);

            function line(x1,y1,x2,y2,ink,weight) {
                g.strokeStyle = ink;
                g.lineWidth = weight;
                g.beginPath();
                g.moveTo(x1,y1);
                g.lineTo(x2,y2);
                g.stroke();
            }
            function square(x,y,w,h,ink) {
                g.strokeStyle = ink;
                g.lineWidth = 1;
                g.strokeRect(root.mapX(x),root.mapY(y),
                    root.mapX(x+w)-root.mapX(x),root.mapY(y+h)-root.mapY(y));
            }
            function mark(x,y,r,ink) {
                g.strokeStyle = ink;
                g.lineWidth = 2;
                g.beginPath();
                g.arc(root.mapX(x), root.mapY(y), r, 0, Math.PI*2);
                g.stroke();
            }

            for (let x = -9; x <= 9; ++x) {
                const px = root.mapX(x);
                line(px, root.mapY(.1), px, root.mapY(5.2), x % 3 === 0 ? "#2a4251" : "#182b38",1);
            }
            for (let y = 0; y <= 5; ++y)
                line(root.mapX(-9),root.mapY(y+.1),root.mapX(9),root.mapY(y+.1),"#1a2d3b",1);
            square(-8.7,1.8,1.4,1.4,"#4381a4");
            square(6.6,1.65,2,2,"#428f7b");
            square(1.2,1.4,8,2,"#285952");
            line(root.mapX(0),root.mapY(.87),root.mapX(0),root.mapY(2.37),"#597987",2);
            mark(0,.87,3,"#ed7169");
            mark(0,2.37,3,"#7adeab");
            mark(-2.6,.65,4,"#db9e66");
            mark(2.3,2.25,4,"#8c494b"); mark(4.1,2.7,4,"#a25455");
            mark(5.9,2.2,5,"#f68970"); mark(7.7,2.6,4,"#539de7");
            mark(6.7,4.43,3,"#d7b468");

            const legs = root.portable ? [{name:"gate",end:1,start:0,duration:29000}] : Clock.legs;
            const total = root.portable ? 29000 : 78000;
            for (let i=0; i<legs.length; ++i) {
                const leg = legs[i];
                const points = root.mission[leg.name]?.path ?? [];
                const last = Math.round((points.length - 1)*leg.end);
                const ink = root.portable ? root.inks[1] : root.inks[i];
                if (last < 1) continue;
                g.strokeStyle = ink;
                g.globalAlpha = .62;
                g.lineWidth = 2.05;
                g.beginPath();
                for (let j=0; j<=last; ++j) {
                    const p = points[j];
                    const x = root.mapX(p[7]), y = root.mapY(p[8]);
                    if (!j) g.moveTo(x,y); else g.lineTo(x,y);
                }
                g.stroke();
                g.beginPath();
                for (let j=0; j<=last; ++j) {
                    const f = (leg.start+leg.duration*j/last)/total;
                    const x = root.depthLeft+root.depthWidth*f, y = root.depthY(points[j][9]);
                    if (!j) g.moveTo(x,y); else g.lineTo(x,y);
                }
                g.stroke();
                g.globalAlpha = 1;
            }
            for (let i=0; i<4; ++i) {
                const y = root.depthY(2.13*i/3);
                line(root.depthLeft,y,root.depthLeft+root.depthWidth,y,"#263b4a",1);
            }
        }
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        Component.onCompleted: requestPaint()
        Connections {
            target: root
            function onMissionChanged() { charts.requestPaint(); }
            function onPortableChanged() { charts.requestPaint(); }
        }
    }

    Rectangle {
        x: root.width * .696
        y: root.height*.34; width: 1; height: root.height*.54
        color: "#5c80a5b7"
    }

    Repeater {
        model: 5
        Rectangle {
            required property int index
            readonly property var point: Clock.sample(root.mission[root.run.name]?.path,
                Math.max(0, root.run.phase - (index+1)*.016))
            visible: point.length > 9 && root.animate && root.run.phase > (index+1)*.016
            x: root.mapX(point[7] ?? 0) - width/2
            y: root.mapY(point[8] ?? 0) - height/2
            width: Math.max(2, 5-index*.65); height: width; radius: width/2
            color: root.signal; opacity: .65-index*.090
        }
    }

    Rectangle {
        readonly property bool acquiring: root.run.name === "target" && root.run.phase >= .42 && root.run.phase <= .62
        readonly property bool localizing: root.run.name === "surface" && root.run.phase >= .23 && root.run.phase <= .41
        readonly property real pulse: (root.run.phase * 15) % 1
        visible: root.animate && (acquiring || localizing)
        x: root.mapX(acquiring ? 5.9 : 6.7) - width/2
        y: root.mapY(acquiring ? 2.2 : 4.43) - height/2
        width: 12 + 66*pulse
        height: width
        radius: width/2
        color: "transparent"
        border.width: 1
        border.color: root.signal
        opacity: .62*(1-pulse)
    }

    Shape {
        visible: root.pose.length > 10
        width: 14; height: 12
        x: root.mapX(root.pose[7] ?? 0)-width/2
        y: root.mapY(root.pose[8] ?? 0)-height/2
        rotation: root.pose[10] ?? 0
        ShapePath {
            strokeColor: "#0a1722"; strokeWidth: 1
            fillColor: root.signal
            startX: 14; startY: 6
            PathLine { x: 0; y: 0 }
            PathLine { x: 3; y: 6 }
            PathLine { x: 0; y: 12 }
            PathLine { x: 14; y: 6 }
        }
    }

    Rectangle {
        visible: root.pose.length > 9
        x: root.depthLeft + root.depthWidth*root.run.cycle - width/2
        y: root.depthY(root.pose[9] ?? 0) - height/2
        width: 10; height: 10; radius: 5
        color: root.signal
        border.width: 1
        border.color: "#f0fffa"
    }

    Rectangle {
        x: root.depthLeft + root.depthWidth * root.run.cycle
        y: root.height * .38
        width: 1
        height: root.height * .39
        color: root.signal
        opacity: .35
    }

    Row {
        x: root.depthLeft
        y: root.height*.79
        spacing: 4
        Repeater {
            model: root.portable ? 1 : 4
            Rectangle {
                required property int index
                width: root.portable ? root.depthWidth : (root.depthWidth - 12)/4
                height: 2
                color: root.portable || index === root.run.index ? root.signal : "#263c4a"
            }
        }
    }
}
