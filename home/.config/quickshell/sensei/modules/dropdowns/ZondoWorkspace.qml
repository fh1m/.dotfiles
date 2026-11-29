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
    property string mode: "fast"
    property string resultSession: ""
    property bool receivedResult: false
    property bool stopping: false

    function submit() {
        const text = prompt.text.trim();
        if (!text || chat.running) return;
        sent = text;
        reply = "";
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
            Label {
                text: "Zondo"
                color: Theme.text
                font.family: Appearance.font.reading
                font.pixelSize: 26
                Layout.fillWidth: true
            }
            ComboBox {
                id: modes
                model: ["Chat · Khuro", "Deep review · Homie"]
                Accessible.name: "Conversation and model"
                enabled: !chat.running
                onActivated: {
                    root.mode = currentIndex === 0 ? "fast" : "deep";
                    root.reply = "";
                    root.sent = "";
                    root.status = currentIndex === 0 ? "Saved local conversation" : "Separate saved engineering thread";
                }
            }
        }
        RowLayout {
            Button { text: "Engineering tasks"; enabled: !chat.running; onClicked: ShellState.openDropdownOn("engineering", ShellState.dropdownOriginScreen) }
            Button { text: "Den resources"; enabled: !chat.running; onClicked: { ShellState.monitorPage = 0; ShellState.openDropdownOn("monitor", ShellState.dropdownOriginScreen); } }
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
                    text: root.sent ? "You\n" + root.sent + (root.reply ? "\n\nZondo\n" + root.reply : "") : "Pick up a thought, talk through a problem, or ask what to try next."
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
