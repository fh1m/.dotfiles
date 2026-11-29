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
    property string pastTurns: ""
    property bool opened: false
    onOpenedChanged: if (opened) loadHistory()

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
                root.pastTurns = saved.memory
                    ? saved.memory.map(card => card.label + "\n" + (card.text || "Nothing saved yet.")).join("\n\n")
                    : saved.turns.map(turn => (turn.role === "user" ? "You" : "Zondo") + "\n" + turn.text).join("\n\n");
                root.sent = "";
                root.reply = "";
                root.status = saved.memory ? "Saved memory · shared across the Den" : (saved.turns.length ? "Recent saved turns" : "No saved turns yet");
            } catch (error) { root.status = "Could not read the saved thread."; }
        }
    }

    function submit() {
        const text = prompt.text.trim();
        if (!text || chat.running || history.running) return;
        sent = text;
        reply = "";
        pastTurns = "";
        receivedResult = false;
        stopping = false;
        status = mode === "deep" ? "Waiting for Homie’s review model…" : "Waiting for Khuro…";
        prompt.clear();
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
                        root.status = event.exit_code === 0 ? "Saved to this thread" : "The turn did not finish";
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
                    root.pastTurns = "";
                    root.loadHistory();
                }
            }
        }
        Flow {
            Layout.fillWidth: true
            spacing: 6
            Button { text: "Conversation"; enabled: !chat.running && !history.running; onClicked: root.loadHistory() }
            Button { text: "Memory"; enabled: !chat.running && !history.running; onClicked: root.loadHistory("memory") }
            Button { text: "Engineering"; enabled: !chat.running; onClicked: ShellState.openDropdownOn("engineering", ShellState.dropdownOriginScreen) }
            Button { text: "Den status"; enabled: !chat.running; onClicked: { ShellState.monitorPage = 0; ShellState.openDropdownOn("monitor", ShellState.dropdownOriginScreen); } }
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
            ScrollView {
                anchors.fill: parent
                anchors.margins: 10
                clip: true
                TextArea {
                    id: transcript
                    readOnly: true
                    selectByMouse: true
                    wrapMode: Text.Wrap
                    textFormat: TextEdit.PlainText
                    text: root.pastTurns || (root.sent ? "You\n" + root.sent + (root.reply ? "\n\nZondo\n" + root.reply : "") : "Pick up a thought, talk through a problem, or ask what to try next.")
                    font.family: Appearance.font.reading
                    font.pixelSize: Appearance.textSize.body
                    color: Theme.text
                    background: null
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
            Button {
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
