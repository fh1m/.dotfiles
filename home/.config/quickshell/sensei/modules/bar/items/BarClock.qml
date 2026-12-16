import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.config
import qs.components

Item {
    id: root
    implicitWidth: 250
    implicitHeight: 34

    readonly property string today: Qt.formatDate(clock.date, "yyyy-MM-dd")
    property string fetchedDay: ""
    property string requestDay: ""
    property double lastRequest: 0
    property string anniversary: ""
    readonly property bool showAnniversary: hoverDelay.ready && !ShellState.dropdown

    function publish() {
        const center = root.mapToItem(null, 0, 0).x + root.width / 2;
        const output = root.QsWindow.window?.screen?.name ?? "";
        ShellState.publishAnchor("calendar", center, output);
        ShellState.publishAnchor("weather", center, output);
    }

    function fetchAnniversary() {
        if (feed.running || (requestDay === today && Date.now() - lastRequest < 30000))
            return;
        requestDay = today;
        lastRequest = Date.now();
        runFeed("holidays");
    }

    function runFeed(kind) {
        const monthDay = Qt.formatDate(clock.date, "MM/dd");
        feed.kind = kind;
        feed.command = ["curl", "--fail", "--silent", "--max-time", "6", "--max-filesize", "2000000",
            "--user-agent", "DigitalDenClock/1.0 (https://github.com/fh1m/.dotfiles)",
            "https://en.wikipedia.org/api/rest_v1/feed/onthisday/" + kind + "/" + monthDay];
        feed.running = true;
    }

    Component.onCompleted: Qt.callLater(publish)
    onWidthChanged: Qt.callLater(publish)
    onXChanged: Qt.callLater(publish)
    onTodayChanged: if (showAnniversary) fetchAnniversary()

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Process {
        id: feed
        property string kind: "holidays"
        property bool accepted: false
        onStarted: accepted = false
        onExited: {
            if (!accepted && kind === "holidays" && root.requestDay === root.today && root.showAnniversary)
                Qt.callLater(() => root.runFeed("selected"));
        }
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const events = JSON.parse(text)[feed.kind]?.filter(item => typeof item.text === "string" && item.text.trim()) ?? [];
                    const event = feed.kind === "holidays"
                        ? events.find(item => /bangladesh/i.test(item.text)) ?? events[0]
                        : events.find(item => Number.isInteger(item.year));
                    if (event && root.requestDay === root.today) {
                        const prefix = Number.isInteger(event.year) ? event.year + " · " : "";
                        root.anniversary = prefix + event.text.replace(/\[[a-z0-9]+\]/gi, "").trim();
                        root.fetchedDay = root.requestDay;
                        feed.accepted = true;
                    }
                } catch (error) {}
            }
        }
    }

    Column {
        anchors.centerIn: parent
        spacing: 1
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 8
            Text {
                text: Qt.formatDateTime(clock.date, "h:mm AP")
                font.family: Appearance.font.telemetry
                font.pixelSize: 16
                font.weight: Font.DemiBold
                font.features: ({ "tnum": 1 })
                color: Theme.bright
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Qt.formatDate(clock.date, "ddd, d MMM")
                font.family: Appearance.font.barUi
                font.pixelSize: 12
                color: Theme.paperMuted
            }
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 7
            Text {
                visible: WeatherDesk.current.temperature_2m !== undefined
                text: WeatherDesk.glyph(WeatherDesk.current.weather_code)
                font.family: Appearance.font.icons
                font.pixelSize: 11
                color: Theme.paperMuted
            }
            Text {
                visible: WeatherDesk.current.temperature_2m !== undefined
                text: visible ? Math.round(WeatherDesk.current.temperature_2m) + "°C" : ""
                font.family: Appearance.font.telemetry
                font.pixelSize: 11
                color: Theme.paperMuted
            }
            Text {
                visible: CalendarDesk.barSummary !== ""
                width: Math.min(implicitWidth, 112)
                elide: Text.ElideRight
                textFormat: Text.PlainText
                text: CalendarDesk.barSummary
                font.family: Appearance.font.barUi
                font.pixelSize: 11
                color: Theme.paperMuted
            }
            Text {
                visible: CalendarDesk.focusReadout !== ""
                text: CalendarDesk.focusReadout
                font.family: Appearance.font.telemetry
                font.pixelSize: 11
                color: Theme.signalRed
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onEntered: hoverDelay.restart()
        onExited: { hoverDelay.stop(); hoverDelay.ready = false; }
        onClicked: event => ShellState.toggleDropdownAt(
            event.button === Qt.RightButton ? "weather" : "calendar", root, root.QsWindow.window)
    }

    Timer {
        id: hoverDelay
        property bool ready: false
        interval: 420
        onTriggered: { ready = true; if (root.showAnniversary) root.fetchAnniversary(); }
    }

    PopupWindow {
        id: dayCard
        anchor.item: root
        anchor.rect.x: (root.width - implicitWidth) / 2
        anchor.rect.y: root.height + 5
        visible: root.showAnniversary
        implicitWidth: 354
        implicitHeight: dayText.implicitHeight + 54
        color: "transparent"

        Rectangle {
            anchors.fill: parent
            radius: 8
            color: Theme.surfaceOne
            border.color: Theme.rule
            opacity: dayCard.visible ? 1 : 0
            Behavior on opacity {
                NumberAnimation { duration: Theme.reducedMotion ? 0 : 150; easing.type: Easing.OutCubic }
            }
            Column {
                anchors.fill: parent
                anchors.margins: 13
                spacing: 6
                Text {
                    text: "On this day  ·  Wikipedia"
                    color: Theme.signalRed
                    font.family: Appearance.font.accent
                    font.pixelSize: 11
                }
                Text {
                    id: dayText
                    width: parent.width
                    wrapMode: Text.Wrap
                    maximumLineCount: 4
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    text: root.fetchedDay === root.today ? root.anniversary
                        : feed.running ? "Looking up today’s history…" : "Today’s history is unavailable."
                    color: Theme.text
                    font.family: Appearance.font.reading
                    font.pixelSize: 13
                }
            }
        }
    }
}
