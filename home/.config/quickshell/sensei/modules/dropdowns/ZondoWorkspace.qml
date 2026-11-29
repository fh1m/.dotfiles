import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.config
import qs.services

Rectangle {
    id: root
    color: Theme.surfaceOne
    implicitHeight: 570
    property string reply: ""
    property string sent: ""
    property string status: "Saved local conversation"
    property string mode: "deep"
    property string resultSession: ""
    property bool receivedResult: false
    property bool stopping: false
    property var savedTurns: []
    property var memoryCards: []
    property bool viewingMemory: false
    property bool followLatest: true
    component DeskAction: Button {
        id: action
        required property string glyph
        leftPadding: 9
        rightPadding: 9
        implicitHeight: 32
        Accessible.name: text
        contentItem: RowLayout {
            spacing: 6
            Label {
                text: action.glyph
                color: action.checked ? Theme.widgetAccent : Theme.paperMuted
                font.family: Appearance.font.barUi
                font.pixelSize: 15
            }
            Label {
                text: action.text
                color: action.enabled ? Theme.text : Theme.paperMuted
                font.family: Appearance.font.reading
                font.pixelSize: Appearance.textSize.secondary
            }
        }
        background: Rectangle {
            radius: 5
            color: Theme.alpha(Theme.text, action.hovered || action.checked ? .09 : .025)
            border.color: Theme.alpha(action.visualFocus ? Theme.widgetAccent : Theme.text, action.visualFocus ? 1 : .15)
        }
    }
    readonly property var entries: viewingMemory ? memoryCards : savedTurns.concat(sent ? [
        {role: "user", text: sent === "/status" ? "Check the Den" : sent},
        {role: "assistant", live: true}
    ] : [])
    property bool opened: false
    onOpenedChanged: if (opened) loadHistory()

    Process {
        id: speechCard
        stdout: StdioCollector { id: speechResult }
        onExited: code => {
            root.status = code === 0 && speechResult.text.trim() === "true"
                ? "Shown as a text card"
                : "Zondo has no free spot for a card on this desktop.";
        }
    }

    function loadHistory(view = mode) {
        if (history.running || chat.running) return;
        history.command = [Quickshell.env("HOME") + "/.local/bin/sensei-zondo", "history", view];
        history.running = true;
    }

    Process {
        id: history
        stdout: StdioCollector { id: historyData }
        onExited: code => {
            if (code !== 0) {
                root.status = "Could not read the saved thread.";
                return;
            }
            try {
                const saved = JSON.parse(historyData.text);
                root.viewingMemory = !!saved.memory;
                if (root.viewingMemory) {
                    root.memoryCards = saved.memory.map(card => ({role: "memory", label: card.label, text: card.text || "Nothing saved yet."}));
                } else {
                    root.followLatest = true;
                    root.savedTurns = saved.turns;
                }
                root.sent = "";
                root.reply = "";
                root.status = saved.memory ? "Saved memory · shared across the Den" : (saved.turns.length ? "Recent saved turns" : "No saved turns yet");
            } catch (error) { root.status = "Could not read the saved thread."; }
        }
    }

    function submit(command = "") {
        const text = command || prompt.text.trim();
        if (!text || chat.running || history.running) return;
        followLatest = true;
        sent = text;
        reply = "";
        viewingMemory = false;
        receivedResult = false;
        stopping = false;
        status = text === "/status" ? "Checking the Den…" : (mode === "deep" ? "Waiting for Homie…" : "Waiting for Khuro…");
        if (!command) prompt.clear();
        chat.stdinEnabled = true;
        chat.command = [Quickshell.env("HOME") + "/.local/bin/sensei-zondo", mode];
        chat.running = true;
    }
    Process {
        id: chat
        onStarted: {
            write(root.sent + "\n");
            stdinEnabled = false;
        }
        onExited: code => {
            if (root.stopping) root.status = "Stopped. Check the saved thread before resending.";
            else if (code === 75) root.status = "A Zondo turn is already running.";
            else if (code !== 0 || !root.receivedResult) root.status = "Turn interrupted. Check the connection before resending.";
        }
        stdout: SplitParser {
            onRead: line => {
                try {
                    const event = JSON.parse(line);
                    if (event.type === "text" && typeof event.text === "string") {
                        root.reply = (root.reply + event.text).slice(0, 16000);
                        root.status = root.mode === "deep" ? "Homie is replying" : "Khuro is replying";
                    } else if (event.type === "result") {
                        root.receivedResult = true;
                        root.resultSession = event.session_id || "";
                        if (typeof event.text === "string" && event.text) root.reply = event.text.slice(0, 16000);
                        root.status = event.exit_code === 0 ? (root.sent === "/status" ? "Live snapshot · no model used" : "Saved to this thread") : "The request did not finish";
                    }
                } catch (error) {}
            }
        }
    }
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 18
        spacing: 12
        RowLayout {
            Layout.fillWidth: true
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 3
                Label {
                    text: "Zondo"
                    color: Theme.text
                    font.family: Appearance.font.reading
                    font.pixelSize: 26
                }
                Label {
                    text: "Your local deskbuddy"
                    color: Theme.paperMuted
                    font.family: Appearance.font.reading
                    font.pixelSize: Appearance.textSize.secondary
                }
            }
            ComboBox {
                id: modes
                model: ["Chat · Homie", "Quick thread · Khuro"]
                Accessible.name: "Conversation and model"
                enabled: !chat.running && !history.running
                onActivated: {
                    root.mode = currentIndex === 0 ? "deep" : "fast";
                    root.reply = "";
                    root.sent = "";
                    root.savedTurns = [];
                    root.loadHistory();
                }
            }
        }
        Flow {
            Layout.fillWidth: true
            spacing: 6
            DeskAction { glyph: "󰭹"; text: "Conversation"; checkable: true; checked: !root.viewingMemory; enabled: !chat.running && !history.running; onClicked: root.loadHistory() }
            DeskAction { glyph: "󰠮"; text: "Memory"; checkable: true; checked: root.viewingMemory; enabled: !chat.running && !history.running; onClicked: root.loadHistory("memory") }
            DeskAction { glyph: "󰒓"; text: "Engineering"; enabled: !chat.running; onClicked: ShellState.openDropdownOn("engineering", ShellState.dropdownOriginScreen) }
            DeskAction { glyph: "󰄬"; text: "Check Den"; enabled: !chat.running && !history.running; onClicked: root.submit("/status") }
        }
        Label {
            Layout.fillWidth: true
            text: root.status
            textFormat: Text.PlainText
            color: Theme.paperMuted
            font.family: Appearance.font.reading
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 100
            color: Theme.alpha(Theme.text, .045)
            border.color: Theme.alpha(Theme.text, .12)
            radius: 5
            ListView {
                id: thread
                anchors.fill: parent
                anchors.margins: 10
                clip: true
                spacing: 9
                boundsBehavior: Flickable.StopAtBounds
                model: root.entries
                ScrollBar.vertical: ScrollBar {}
                property bool userScrolling: false
                onMovementStarted: userScrolling = true
                onMovementEnded: {
                    root.followLatest = atYEnd;
                    userScrolling = false;
                }
                onContentHeightChanged: {
                    if (!root.viewingMemory && root.followLatest && !userScrolling)
                        Qt.callLater(() => { if (!root.viewingMemory && root.followLatest && !userScrolling) thread.positionViewAtEnd(); });
                }
                onModelChanged: {
                    if (root.viewingMemory) Qt.callLater(() => thread.positionViewAtBeginning());
                }
                delegate: Item {
                    id: turn
                    required property var modelData
                    readonly property bool fromUser: modelData.role === "user"
                    width: thread.width - 8
                    height: card.height
                    Rectangle {
                        id: card
                        x: turn.fromUser ? turn.width - width : 0
                        width: turn.modelData.role === "memory" ? turn.width : turn.width * .86
                        height: body.implicitHeight + 20
                        radius: 7
                        color: turn.fromUser ? Theme.alpha(Theme.widgetAccent, .10) : Theme.surfaceOne
                        border.color: Theme.alpha(turn.fromUser ? Theme.widgetAccent : Theme.text, .16)
                        ColumnLayout {
                            id: body
                            x: 11; y: 10
                            width: parent.width - 22
                            spacing: 4
                            Label {
                                text: turn.modelData.label || (turn.fromUser ? "You" : "Zondo")
                                color: turn.fromUser ? Theme.widgetAccent : Theme.paperMuted
                                font.family: Appearance.font.reading
                                font.pixelSize: Appearance.textSize.secondary
                            }
                            TextEdit {
                                Layout.fillWidth: true
                                text: turn.modelData.live ? (root.reply || (chat.running ? "Thinking…" : "No reply received.")) : turn.modelData.text
                                textFormat: TextEdit.PlainText
                                readOnly: true
                                selectByMouse: true
                                wrapMode: TextEdit.Wrap
                                color: Theme.text
                                font.family: Appearance.font.reading
                                font.pixelSize: Appearance.textSize.body
                            }
                        }
                    }
                }
                Label {
                    visible: !thread.count
                    anchors.centerIn: parent
                    width: Math.min(parent.width - 16, 330)
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    text: "Tell me what you’re working on, or pick up a thought."
                    color: Theme.paperMuted
                    font.family: Appearance.font.reading
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            TextField {
                id: prompt
                Layout.fillWidth: true
                placeholderText: "Message Zondo"
                Accessible.name: "Message Zondo"
                maximumLength: 4000
                enabled: !chat.running
                onAccepted: root.submit()
            }
            DeskAction {
                glyph: "󰍡"
                text: "Show card"
                enabled: !chat.running && !speechCard.running && root.reply.trim().length > 0
                onClicked: {
                    const line = root.reply.trim();
                    const excerpt = line.length > 320 ? line.slice(0, 316).replace(/\s+\S*$/, "") + "…" : line;
                    speechCard.command = ["qs", "ipc", "--any-display", "-p",
                        Quickshell.env("HOME") + "/.local/state/homie-control/cursor-ui/shell.qml",
                        "call", "companion-chat", "present", "text:" + excerpt];
                    speechCard.running = true;
                }
            }
            DeskAction {
                glyph: chat.running ? "󰓛" : "󰒊"
                text: chat.running ? "Stop" : "Send"
                enabled: chat.running || !!prompt.text.trim()
                onClicked: {
                    if (chat.running) { root.stopping = true; chat.running = false; }
                    else root.submit();
                }
            }
        }
    }
}
