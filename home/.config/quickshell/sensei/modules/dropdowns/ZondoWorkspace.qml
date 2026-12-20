import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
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
    property bool imageTurn: false
    FileDialog {
        id: imagePicker
        title: "Choose an image for Zondo"
        nameFilters: ["Images (*.png *.jpg *.jpeg)"]
        onVisibleChanged: ShellState.externalDialogOpen = visible
        onAccepted: {
            const url = selectedFile.toString();
            if (!url.startsWith("file:///")) { root.status = "Choose a local PNG or JPEG."; return; }
            const question = prompt.text.trim();
            root.brightnessDisplays = [];
            root.pendingBrightness = null;
            root.pendingSearch = "";
            root.memoryPreview = "";
            root.pendingMemoryPreview = "";
            root.searchProposal = "";
            root.queuedActions = [];
            root.reminder = null;
            root.reminderApproval = null;
            root.brightnessPlan = null;
            root.sent = question || "Describe the selected image";
            root.reply = "";
            root.viewingMemory = false;
            root.followLatest = true;
            root.imageTurn = true;
            root.receivedResult = false;
            root.stopping = false;
            root.status = "Homie is inspecting the selected image…";
            prompt.clear();
            chat.stdinEnabled = false;
            chat.command = ["/usr/bin/python3", Quickshell.env("HOME") + "/.local/share/sensei/zondo_queries.py",
                "attach", decodeURIComponent(url.slice(7)), question];
            chat.running = true;
        }
    }
    property var savedTurns: []
    property var memoryCards: []
    property var memoryRequest: null
    property var memoryEdit: null
    property string memoryPreview: ""
    property string pendingMemoryPreview: ""
    onViewingMemoryChanged: memoryEdit = null
    function manageMemory(request) {
        if (memoryProcess.running || chat.running || history.running) return;
        viewingMemory = true;
        memoryRequest = request;
        memoryProcess.stdinEnabled = true;
        memoryProcess.running = true;
    }
    Process {
        id: memoryProcess
        command: [Quickshell.env("HOME") + "/.local/bin/sensei-zondo", "memory"]
        onStarted: {
            write(JSON.stringify(root.memoryRequest) + "\n");
            stdinEnabled = false;
        }
        stdout: StdioCollector { id: memoryResponse }
        onExited: code => {
            try {
                const result = JSON.parse(memoryResponse.text);
                if (code !== 0 || result.error) throw new Error(result.error || "Memory unavailable.");
                if (root.memoryRequest.op !== "list") {
                    if (root.memoryRequest.op === "stage") root.memoryPreview = "";
                    root.status = root.memoryRequest.op === "stage" ? "Nothing saved. Review the proposal below."
                        : root.memoryRequest.op === "approve" ? "Memory updated." : "Proposal rejected.";
                    if (result.warning) root.status += " " + result.warning;
                    Qt.callLater(() => root.manageMemory({op: "list"}));
                    return;
                }
                root.memoryCards = result.pending.map(row => ({
                    role: "memory", label: "Review: " + row.payload.action,
                    text: row.payload.action === "patch" ? "Before: " + row.payload.matched_entry + "\nAfter: " + row.payload.content
                        : row.payload.matched_entry || row.payload.content,
                    proposal: row
                })).concat(result.saved.map(row => ({
                    role: "memory", label: row.target === "user" ? "Saved preference" : "Saved Den fact",
                    text: row.text, saved: row
                })));
            } catch (error) { root.status = String(error.message); }
        }
    }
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

    property var brightnessDisplays: []
    property var pendingBrightness: null
    property string pendingSearch: ""
    property string searchProposal: ""
    property var pendingActions: []
    property var queuedActions: []
    property var reminder: null
    property var reminderApproval: null
    function nextAction() {
        reminderApproval = null;
        reminder = queuedActions[0] ?? null;
        queuedActions = queuedActions.slice(1);
    }
    function reminderRequest(apply) {
        const args = [Quickshell.env("HOME") + "/.local/bin/sensei-actions",
            apply ? "run" : "prepare", reminder.action, "--params", JSON.stringify(reminder.params)];
        if (apply) args.push("--confirmation", reminderApproval);
        reminderApproval = null;
        calendarAction.command = args;
        calendarAction.running = true;
    }
    Process {
        id: calendarAction
        stdout: StdioCollector { id: calendarResult }
        onExited: code => {
            try {
                const response = JSON.parse(calendarResult.text);
                if (code !== 0 || response.error) throw new Error(response.error || "The action failed.");
                const proposed = root.reminder;
                if (response.plan?.action === proposed.action &&
                        Object.keys(proposed.params).every(key => response.plan.params[key] === proposed.params[key]) &&
                        /^[a-f0-9]{32}$/.test(response.confirmation)) {
                    root.reminderApproval = response.confirmation;
                    root.status = "Confirm this action on " + response.plan.host + ".";
                } else if (response.saved === true && response.owner === "calendar" || response.moved === true || response.started === true) {
                    root.nextAction();
                    root.status = response.started ? "Package job started. Review and authorize in System → Packages."
                        : response.moved ? "File moved." : "Reminder saved to Calendar.";
                } else throw new Error("The action did not return a verified result.");
            } catch (error) { root.status = String(error.message); }
        }
    }
    property var brightnessPlan: null
    property int requestedBrightness: -1
    property string displayOperation: ""
    function displayRequest(operation, args) {
        displayOperation = operation;
        displays.command = [Quickshell.env("HOME") + "/.local/bin/sensei-actions", "--host", "homie", ...args];
        displays.running = true;
    }
    function chooseDisplay(display) {
        const percent = requestedBrightness < 0 ? Math.max(10, display.level - 10) : requestedBrightness;
        if (percent === display.level) { status = "That display is already at " + percent + "%."; return; }
        displayRequest("prepare", ["prepare", "display.brightness", "--params", JSON.stringify({
            output: display.output, display_id: display.id, percent: percent
        })]);
    }
    Process {
        id: displays
        stdout: StdioCollector { id: displayResult }
        onExited: code => {
            try {
                const result = JSON.parse(displayResult.text);
                if (code !== 0 || result.error) throw new Error(result.error || "Display request failed.");
                if (root.displayOperation === "prepare") {
                    if (result.plan?.host !== "homie" || result.plan?.action !== "display.brightness" || !result.confirmation)
                        throw new Error("Homie did not return a valid approval.");
                    root.brightnessPlan = result;
                    root.status = "Confirm " + result.plan.params.output + " on Homie at " + result.plan.params.percent + "%.";
                } else {
                    root.brightnessDisplays = [];
                    root.reply = "Homie’s " + result.display.label + " reports " + result.display.level + "% brightness.";
                    root.status = "Brightness verified on Homie";
                }
            } catch (error) { root.status = String(error.message || "Homie display controls unavailable."); }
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
        if (!text || chat.running || history.running || displays.running || calendarAction.running || memoryProcess.running) return;
        if (text.startsWith("/remember ")) {
            manageMemory({op: "stage", action: "add", content: text.slice(10).trim()});
            prompt.clear();
            return;
        }
        if (viewingMemory && !command) {
            const request = memoryEdit ? {op: "stage", action: "patch", target: memoryEdit.target,
                old_text: memoryEdit.text, content: text} : {op: "stage", action: "add", content: text};
            manageMemory(request);
            prompt.clear();
            memoryEdit = null;
            return;
        }
        brightnessPlan = null;
        brightnessDisplays = [];
        pendingBrightness = null;
        pendingSearch = "";
        pendingMemoryPreview = "";
        memoryPreview = "";
        searchProposal = "";
        pendingActions = [];
        queuedActions = [];
        reminder = null;
        reminderApproval = null;
        imageTurn = false;
        followLatest = true;
        sent = text;
        reply = "";
        viewingMemory = false;
        receivedResult = false;
        stopping = false;
        status = text === "/status" ? "Checking the Den…" : text.startsWith("/web ") ? "Searching public sources…" : (mode === "deep" ? "Waiting for Homie…" : "Waiting for Khuro…");
        if (!command) prompt.clear();
        chat.stdinEnabled = true;
        chat.command = [Quickshell.env("HOME") + "/.local/bin/sensei-zondo", mode];
        chat.running = true;
    }
    Process {
        id: chat
        onStarted: {
            if (root.imageTurn) return;
            write(root.sent + "\n");
            stdinEnabled = false;
        }
        onExited: code => {
            if (root.stopping) root.status = "Stopped. Check the saved thread before resending.";
            else if (code === 75) root.status = "A Zondo turn is already running.";
            else if (code !== 0 || !root.receivedResult) root.status = "Turn interrupted. Check the connection before resending.";
            else if (root.pendingBrightness) {
                root.requestedBrightness = root.pendingBrightness.percent ?? -1;
                root.brightnessDisplays = root.pendingBrightness.displays;
                root.status = "Select a Homie display to review the proposal";
            }
            if (code === 0 && !root.stopping && root.receivedResult && root.pendingSearch) {
                root.searchProposal = root.pendingSearch;
                if (!root.brightnessDisplays.length) root.status = "Review the query before sending it to public sources.";
            }
            if (code === 0 && !root.stopping && root.receivedResult && root.pendingActions.length) {
                root.queuedActions = root.pendingActions;
                root.nextAction();
                root.status = "Review each proposed action separately.";
            }
            if (code === 0 && !root.stopping && root.receivedResult && root.pendingMemoryPreview) {
                root.memoryPreview = root.pendingMemoryPreview;
                root.status = "Memory proposed, not saved.";
            }
            root.pendingMemoryPreview = "";
            root.pendingActions = [];
            root.pendingSearch = "";
            root.pendingBrightness = null;
        }
        stdout: SplitParser {
            onRead: line => {
                try {
                    const event = JSON.parse(line);
                    if (event.type === "tool_result" && event.name === "mcp__zondo_tools__propose_homie_brightness" && !event.is_error) {
                        const proposal = JSON.parse(JSON.parse(event.output).result);
                        if (proposal.ok && proposal.kind === "brightness_proposal" && proposal.host === "homie" &&
                                Array.isArray(proposal.displays) && (proposal.percent === null ||
                                (Number.isInteger(proposal.percent) && proposal.percent >= 10 && proposal.percent <= 100))) {
                            root.pendingBrightness = proposal;
                        }
                    } else if (event.type === "tool_result" && event.name === "mcp__zondo_tools__propose_memory" && !event.is_error) {
                        const proposal = JSON.parse(JSON.parse(event.output).result);
                        if (proposal.ok && proposal.kind === "memory_preview" &&
                            typeof proposal.content === "string" && proposal.content.length <= 1000)
                            root.pendingMemoryPreview = proposal.content;
                    } else if (event.type === "tool_result" &&
                            ["mcp__zondo_tools__search_public_sources", "mcp__zondo_tools__propose_public_search"].includes(event.name) && !event.is_error) {
                        const proposal = JSON.parse(JSON.parse(event.output).result);
                        if (proposal.ok && proposal.kind === "public_search_proposal" &&
                                typeof proposal.query === "string" && proposal.query.length >= 2 &&
                                proposal.query.length <= 200 && !/[\x00-\x1f\x7f]/.test(proposal.query)) {
                            root.pendingSearch = proposal.query;
                        }
                    } else if (event.type === "tool_result" &&
                            ["mcp__zondo_tools__propose_reminder", "mcp__zondo_tools__propose_file_move",
                                "mcp__zondo_tools__propose_package_install"].includes(event.name) && !event.is_error) {
                        const item = JSON.parse(JSON.parse(event.output).result);
                        const actions = {
                            calendar_reminder_proposal: ["calendar.remind", "Save reminder", ["title", "when"]],
                            file_move_proposal: ["files.move", "Move file", ["source", "destination"]],
                            package_install_proposal: ["package.install", "Start package job", ["name"]]
                        };
                        const spec = actions[item.kind];
                        if (item.ok && Array.isArray(spec) && spec[2].every(key => typeof item.params?.[key] === "string")) {
                            const params = {};
                            for (const key of spec[2]) params[key] = item.params[key];
                            const preview = item.kind === "package_install_proposal"
                                ? params.name + "\nFull system upgrade; package authentication is still required."
                                : spec[2].map(key => params[key]).join(item.kind === "file_move_proposal" ? "\n→ " : "\n");
                            const key = JSON.stringify([spec[0], params]);
                            if (root.pendingActions.length < 8 && !root.pendingActions.some(action => action.key === key))
                                root.pendingActions = root.pendingActions.concat({action: spec[0], label: spec[1], preview, params, key});
                        }
                    } else if (event.type === "text" && typeof event.text === "string") {
                        root.reply = (root.reply + event.text).slice(0, 16000);
                        root.status = root.mode === "deep" ? "Homie is replying" : "Khuro is replying";
                    } else if (event.type === "result") {
                        root.receivedResult = true;
                        root.resultSession = event.session_id || "";
                        if (event.exit_code !== 0) {
                            root.pendingBrightness = null;
                            root.pendingSearch = "";
                            root.pendingMemoryPreview = "";
                            root.pendingActions = [];
                        }
                        if (typeof event.text === "string" && event.text) root.reply = event.text.slice(0, 16000);
                        root.status = event.exit_code === 0
                            ? root.imageTurn ? "Homie vision · not saved" : root.sent.startsWith("/web ")
                                ? event.source_mode === "direct" ? "Public matches · no model summary" : "Hermes · sourced web answer"
                                : root.sent === "/status" ? "Live snapshot · no model used" : "Saved to this thread"
                            : "The request did not finish";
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
            Image {
                Layout.preferredWidth: 58
                Layout.preferredHeight: 64
                source: "file://" + Quickshell.env("HOME") + "/.local/share/sensei-companion/zondo-chat-portrait.png"
                asynchronous: true
                fillMode: Image.PreserveAspectFit
                layer.enabled: root.visible
                layer.effect: ShaderEffect {
                    property color accent: Theme.adaptive.primary ?? "#77aee0"
                    fragmentShader: Paths.url(Paths.home + "/.local/share/sensei-companion/palette-accent.qsb")
                }
            }
            ColumnLayout {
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
            Item { Layout.fillWidth: true }
            ComboBox {
                id: modes
                Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
                Layout.preferredWidth: 160
                model: ["Quick chat · Khuro", "Deep work · Homie"]
                Accessible.name: "Conversation and model"
                enabled: !chat.running && !history.running && !calendarAction.running
                font.family: Appearance.font.reading
                font.pixelSize: Appearance.textSize.secondary
                palette.base: Theme.surfaceOne
                palette.window: Theme.surfaceOne
                palette.button: Theme.surfaceOne
                palette.text: Theme.text
                palette.buttonText: Theme.text
                palette.windowText: Theme.text
                palette.highlight: Theme.alpha(Theme.widgetAccent, .24)
                palette.highlightedText: Theme.text
                onActivated: {
                    root.mode = currentIndex === 0 ? "fast" : "deep";
                    root.reply = "";
                    root.sent = "";
                    root.brightnessPlan = null;
                    root.brightnessDisplays = [];
                    root.searchProposal = "";
                    root.queuedActions = [];
                    root.reminder = null;
                    root.reminderApproval = null;
                    root.savedTurns = [];
                    root.loadHistory();
                }
            }
        }
        Flow {
            Layout.fillWidth: true
            spacing: 6
            DeskAction {
                glyph: "󰭹"; text: "Conversation"; checkable: true; checked: !root.viewingMemory
                enabled: !chat.running && !history.running && !memoryProcess.running
                onClicked: {
                    if (root.viewingMemory) prompt.clear();
                    root.loadHistory();
                }
            }
            DeskAction { glyph: "󰠮"; text: "Memory"; checkable: true; checked: root.viewingMemory; enabled: !chat.running && !history.running && !memoryProcess.running; onClicked: { root.status = "Only approved entries are saved."; root.manageMemory({op: "list"}); } }
            DeskAction { glyph: "󰒓"; text: "Engineering"; enabled: !chat.running; onClicked: ShellState.openDropdownOn("engineering", ShellState.dropdownOriginScreen) }
            DeskAction { glyph: "󰄬"; text: "Check Den"; enabled: !chat.running && !history.running; onClicked: root.submit("/status") }
            DeskAction { glyph: "󰋩"; text: "Attach image"; enabled: !chat.running && !history.running && !displays.running && !calendarAction.running; onClicked: imagePicker.open() }
            DeskAction { glyph: "󰖟"; text: "Search web"; enabled: !chat.running && !displays.running; onClicked: { prompt.text = "/web "; prompt.forceActiveFocus(); prompt.cursorPosition = prompt.length; } }
        }
        Flow {
            Layout.fillWidth: true
            spacing: 6
            visible: root.brightnessDisplays.length > 0
            Repeater {
                model: root.brightnessPlan ? [] : root.brightnessDisplays
                DeskAction {
                    required property var modelData
                    glyph: "󰃠"
                    text: modelData.label + " (" + modelData.level + "%)"
                    enabled: !displays.running && !chat.running
                    onClicked: root.chooseDisplay(modelData)
                }
            }
            DeskAction {
                glyph: "󰄬"; text: "Apply brightness"
                visible: !!root.brightnessPlan
                enabled: !displays.running && !chat.running
                onClicked: {
                    const approved = root.brightnessPlan;
                    root.brightnessPlan = null;
                    root.displayRequest("run", ["run", "display.brightness", "--params",
                        JSON.stringify(approved.plan.params), "--confirmation", approved.confirmation]);
                }
            }
            DeskAction {
                glyph: "󰅖"; text: "Cancel"; enabled: !displays.running
                onClicked: { root.brightnessPlan = null; root.brightnessDisplays = []; root.status = "Brightness unchanged."; }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            visible: root.memoryPreview !== "" && !root.viewingMemory
            Label {
                Layout.fillWidth: true
                text: root.memoryPreview
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                color: Theme.text
                font.family: Appearance.font.reading
            }
            DeskAction {
                glyph: "󰠮"; text: "Review memory"
                enabled: !memoryProcess.running
                onClicked: root.manageMemory({op: "stage", action: "add", content: root.memoryPreview})
            }
            DeskAction { glyph: "󰅖"; text: "Dismiss"; onClicked: root.memoryPreview = "" }
        }
        RowLayout {
            Layout.fillWidth: true
            visible: root.searchProposal !== ""
            Label {
                Layout.fillWidth: true
                text: "Public query: " + root.searchProposal
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                color: Theme.text
                font.family: Appearance.font.reading
                font.pixelSize: Appearance.textSize.secondary
            }
            DeskAction {
                glyph: "󰖟"; text: "Search this query"
                enabled: !chat.running && !history.running && !displays.running
                onClicked: root.submit("/web " + root.searchProposal)
            }
            DeskAction {
                glyph: "󰅖"; text: "Cancel search"
                onClicked: { root.searchProposal = ""; root.status = "Nothing sent."; }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            visible: !!root.reminder
            Label {
                Layout.fillWidth: true
                text: root.reminder ? root.reminder.preview +
                    (root.queuedActions.length ? "\n" + root.queuedActions.length + " more to review" : "") : ""
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                color: Theme.text
                font.family: Appearance.font.reading
            }
            DeskAction {
                glyph: "󰄬"; text: root.reminderApproval ? (root.reminder?.label || "Confirm") : "Review action"
                enabled: !chat.running && !calendarAction.running
                onClicked: root.reminderRequest(!!root.reminderApproval)
            }
            DeskAction {
                glyph: "󰅖"; text: root.queuedActions.length ? "Skip action" : "Dismiss"
                enabled: !calendarAction.running
                onClicked: { root.nextAction(); root.status = "Proposal dismissed."; }
            }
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
                                text: turn.modelData.live ? (root.reply || (chat.running ? "Thinking…" : root.status)) : turn.modelData.text
                                textFormat: TextEdit.PlainText
                                readOnly: true
                                selectByMouse: true
                                wrapMode: TextEdit.Wrap
                                color: Theme.text
                                font.family: Appearance.font.reading
                                font.pixelSize: Appearance.textSize.body
                            }
                            Flow {
                                Layout.fillWidth: true
                                spacing: 6
                                visible: !!(turn.modelData.proposal || turn.modelData.saved)
                                DeskAction {
                                    glyph: "󰄬"; text: "Approve"
                                    visible: !!turn.modelData.proposal
                                    enabled: !memoryProcess.running
                                    onClicked: root.manageMemory({op: "approve", id: turn.modelData.proposal.id, digest: turn.modelData.proposal.digest})
                                }
                                DeskAction {
                                    glyph: "󰅖"; text: "Reject"
                                    visible: !!turn.modelData.proposal
                                    enabled: !memoryProcess.running
                                    onClicked: root.manageMemory({op: "reject", id: turn.modelData.proposal.id, digest: turn.modelData.proposal.digest})
                                }
                                DeskAction {
                                    glyph: "󰏫"; text: "Correct"
                                    visible: !!turn.modelData.saved
                                    enabled: !memoryProcess.running
                                    onClicked: {
                                        root.memoryEdit = turn.modelData.saved;
                                        prompt.text = turn.modelData.saved.text;
                                        prompt.forceActiveFocus();
                                    }
                                }
                                DeskAction {
                                    glyph: "󰆴"; text: "Propose forgetting"
                                    visible: !!turn.modelData.saved
                                    enabled: !memoryProcess.running
                                    onClicked: root.manageMemory({op: "stage", action: "remove", target: turn.modelData.saved.target, old_text: turn.modelData.saved.text})
                                }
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
                    text: root.viewingMemory ? "No saved or pending memories." : "Tell me what you’re working on, or pick up a thought."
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
                placeholderText: root.viewingMemory ? (root.memoryEdit ? "Correct the saved entry" : "What should Zondo remember?") : "Message Zondo"
                Accessible.name: placeholderText
                maximumLength: 4000
                implicitHeight: 34
                leftPadding: 10
                rightPadding: 10
                font.family: Appearance.font.reading
                font.pixelSize: Appearance.textSize.body
                color: Theme.text
                placeholderTextColor: Theme.paperMuted
                selectionColor: Theme.alpha(Theme.widgetAccent, .32)
                selectedTextColor: Theme.text
                background: Rectangle {
                    radius: 5
                    color: Theme.surfaceOne
                    border.color: prompt.activeFocus ? Theme.widgetAccent : Theme.alpha(Theme.text, .22)
                }
                enabled: !chat.running && !memoryProcess.running
                onAccepted: root.submit()
            }
            DeskAction {
                glyph: "󰍡"
                text: "Show card"
                visible: !root.viewingMemory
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
                text: chat.running ? "Stop" : root.viewingMemory ? "Review memory" : "Send"
                enabled: !memoryProcess.running && (chat.running || !!prompt.text.trim())
                onClicked: {
                    if (chat.running) { root.stopping = true; chat.running = false; }
                    else root.submit();
                }
            }
        }
    }
}
