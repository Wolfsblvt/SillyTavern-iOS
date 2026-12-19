import PhotosUI
import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// The conversation's sheets: chats, AI configuration, the Quick Reply tray, Add and open, Who answers next.
struct ConversationSheetView: View {
    let which: ConversationSheet
    let subject: STSubject
    @Binding var sheet: ConversationSheet?

    var body: some View {
        Group {
            switch which {
            case .chats: ChatsSheet(subject: subject, sheet: $sheet)
            case .ai: AISheet()
            case .tray: QuickReplyTray(sheet: $sheet)
            case .tools: ToolsSheet()
            case .speaker: SpeakerSheet(sheet: $sheet)
            }
        }
        .environment(\.closeSheet, { sheet = nil })
        .presentationDetents(which == .tools || which == .speaker ? [.medium, .large] : [.large])
    }
}

// MARK: - Chats

private struct ChatsSheet: View {
    let subject: STSubject
    @Binding var sheet: ConversationSheet?
    @Environment(STRuntime.self) private var runtime
    @Environment(Navigator.self) private var navigator
    @Environment(\.palette) private var palette
    @State private var chats: [STChatFile] = []
    @State private var renaming = false
    @State private var newName = ""
    @State private var deleting: STChatFile?
    @State private var showsPersona = false

    var body: some View {
        if showsPersona {
            PersonaPage(subject: subject, back: { withAnimation(.snappy) { showsPersona = false } })
                .transition(.move(edge: .trailing))
        } else {
            overview
        }
    }

    private var overview: some View {
        PaletteSheet(title: runtime.name(of: subject)) {
            RowGroup {
                RowButton(title: "Search in this chat", systemImage: "magnifyingglass") {
                    sheet = nil
                    Task {
                        try? await Task.sleep(for: .milliseconds(400))
                        runtime.findInChat()
                    }
                }
            }
            if !chats.isEmpty {
                RowGroup(title: "Chats") {
                    ForEach(chats) { chat in
                        ChoiceRow(
                            title: chat.fileName,
                            subtitle: "\(chat.isBranch ? "Branch · " : "")\(chat.messageCount) messages · \(RelativeTime.short(chat.lastDate))",
                            selected: chat.fileName == runtime.chat.chatId,
                            unread: runtime.isUnread(subject, chatFile: chat.fileName)
                        ) {
                            Task { await runtime.open(subject, chatFile: chat.fileName) }
                            sheet = nil
                        }
                        .contextMenu {
                            Button("Delete chat", systemImage: "trash", role: .destructive) { deleting = chat }
                        }
                    }
                }
            }
            RowGroup {
                RowButton(title: "New chat", systemImage: "plus", tinted: true) {
                    Task { await runtime.newChat(with: subject) }
                    sheet = nil
                }
                RowButton(title: "Rename this chat", systemImage: "pencil") {
                    newName = runtime.chat.name ?? ""
                    renaming = true
                }
                RowButton(title: subject.isGroup ? "Group profile" : "Character profile", systemImage: "person.crop.rectangle") {
                    sheet = nil
                    navigator.show(.profile(subject))
                }
            }
            if runtime.personas.active != nil {
                RowGroup(title: "You") {
                    Button { withAnimation(.snappy) { showsPersona = true } } label: { PersonaSummary(subject: subject) }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("persona")
                }
            }
        }
        .task { chats = await runtime.chats(of: subject) }
        .alert("Rename this chat", isPresented: $renaming) {
            TextField("Chat name", text: $newName)
            Button("Rename") {
                let name = newName.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !name.isEmpty else { return }
                Task {
                    await runtime.renameChat(name)
                    chats = await runtime.chats(of: subject)
                }
            }
            Button("Cancel", role: .cancel) {}
        }
        .confirmationDialog("Delete “\(deleting?.fileName ?? "")”?", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }), titleVisibility: .visible) {
            Button("Delete chat", role: .destructive) {
                guard let chat = deleting else { return }
                Task {
                    await runtime.deleteChat(of: subject, fileName: chat.fileName)
                    chats = await runtime.chats(of: subject)
                }
            }
        } message: {
            Text("SillyTavern deletes the chat file from the server.")
        }
    }
}

// MARK: - AI configuration

private struct AISheet: View {
    @Environment(STRuntime.self) private var runtime
    @Environment(\.palette) private var palette
    @State private var temperature: Double = 1

    var body: some View {
        PaletteSheet(title: "Model and sampler") {
            if let config = runtime.aiConfig {
                if !config.profiles.isEmpty {
                    RowGroup(title: "Connection profile") {
                        ForEach(config.profiles) { profile in
                            ChoiceRow(title: profile.name, subtitle: profile.detail, selected: profile.id == config.selectedProfile) {
                                Task { await runtime.setConnectionProfile(profile.id) }
                            }
                        }
                    }
                }
                RowGroup(title: "Sampler") {
                    if !config.presets.isEmpty {
                        Menu {
                            ForEach(config.presets, id: \.self) { preset in
                                Button {
                                    Task { await runtime.setPreset(preset) }
                                } label: {
                                    if preset == config.selectedPreset {
                                        Label(preset, systemImage: "checkmark")
                                    } else {
                                        Text(preset)
                                    }
                                }
                            }
                        } label: {
                            HStack {
                                Text("Preset").font(palette.font(.body))
                                Spacer()
                                Text(config.selectedPreset ?? "None").font(palette.font(.body)).foregroundStyle(palette.secondary).lineLimit(1)
                                Image(systemName: "chevron.up.chevron.down").foregroundStyle(palette.tertiary)
                            }
                            .padding(.horizontal, 16)
                            .frame(minHeight: 48)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    if let effort = config.reasoningEffort, !config.reasoningOptions.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Reasoning").font(palette.font(.body))
                            Picker("Reasoning", selection: Binding(
                                get: { effort },
                                set: { value in Task { await runtime.setReasoningEffort(value) } }
                            )) {
                                ForEach(config.reasoningOptions, id: \.self) { option in
                                    Text(option.capitalized).tag(option)
                                }
                            }
                            .pickerStyle(.segmented)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                    }
                    if config.temperature != nil {
                        HStack(spacing: 12) {
                            Text("Temperature").font(palette.font(.body))
                            Slider(value: $temperature, in: 0...2, step: 0.05, onEditingChanged: { editing in
                                if !editing { Task { await runtime.setTemperature(temperature) } }
                            })
                            .accessibilityLabel("Temperature")
                            Text(temperature, format: .number.precision(.fractionLength(2)))
                                .font(palette.font(.meta).monospacedDigit())
                                .frame(width: 40, alignment: .trailing)
                        }
                        .padding(.horizontal, 16)
                        .frame(minHeight: 48)
                        .accessibilityElement(children: .combine)
                    }
                }
            } else {
                ProgressView().frame(maxWidth: .infinity, minHeight: 120)
            }
            RowGroup {
                SillyTavernRow(title: "All settings in SillyTavern", systemImage: "slider.horizontal.3", panel: "AI Response Configuration")
            }
        }
        .task {
            await runtime.refreshAIConfig()
            temperature = runtime.aiConfig?.temperature ?? 1
        }
    }
}

// MARK: - Quick Replies

private struct QuickReplyTray: View {
    @Binding var sheet: ConversationSheet?
    @Environment(STRuntime.self) private var runtime
    @State private var path: [STQuickReply] = []

    var body: some View {
        NavigationStack(path: $path) {
            QuickReplyList(title: "Quick Replies", sets: runtime.quickReplies, isRoot: true, path: $path, sheet: $sheet)
                .navigationDestination(for: STQuickReply.self) { reply in
                    QuickReplyList(title: reply.label, sets: reply.children ?? [], isRoot: false, path: $path, sheet: $sheet)
                }
        }
    }
}

private struct QuickReplyList: View {
    let title: String
    let sets: [STQuickReplySet]
    let isRoot: Bool
    @Binding var path: [STQuickReply]
    @Binding var sheet: ConversationSheet?
    @Environment(STRuntime.self) private var runtime
    @Environment(\.palette) private var palette

    var body: some View {
        PaletteSheet(title: title, back: isRoot ? nil : { path.removeLast() }) {
            if sets.isEmpty {
                Text("No Quick Reply sets are active for this chat. Sets are made and switched on in SillyTavern.")
                    .font(palette.font(.body))
                    .foregroundStyle(palette.secondary)
            }
            ForEach(sets) { set in
                RowGroup(title: isRoot ? "\(set.name) · \(scopeName(set.scope))" : set.name) {
                    ForEach(set.replies) { reply in
                        row(reply)
                    }
                }
            }
            if isRoot {
                RowGroup {
                    SillyTavernRow(title: "Edit Quick Replies in SillyTavern", subtitle: "Pins are saved in SillyTavern, for your account", systemImage: "square.and.pencil", panel: "Quick Reply")
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    @ViewBuilder private func row(_ reply: STQuickReply) -> some View {
        if reply.children?.isEmpty == false {
            RowButton(title: reply.label, subtitle: reply.title, systemImage: "square.stack") {
                path.append(reply)
            } trailing: {
                Image(systemName: "chevron.right").foregroundStyle(palette.tertiary)
            }
        } else {
            RowButton(title: reply.label, subtitle: reply.title, systemImage: "play") {
                Task { await runtime.runQuickReply(reply) }
                sheet = nil
            } trailing: {
                Button {
                    Task { await runtime.setPinned(reply, pinned: !reply.pinned) }
                } label: {
                    Image(systemName: reply.pinned ? "pin.fill" : "pin")
                        .foregroundStyle(reply.pinned ? palette.accent : palette.tertiary)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(reply.pinned ? "Unpin from the bar" : "Pin to the bar")
            }
        }
    }

    private func scopeName(_ scope: String) -> String {
        switch scope {
        case "global": "Global"
        case "chat": "This chat"
        case "character": "This character"
        default: scope.capitalized
        }
    }
}

// MARK: - Add and open

private struct ToolsSheet: View {
    @Environment(STRuntime.self) private var runtime
    @Environment(\.closeSheet) private var closeSheet
    @State private var choosingPhotos = false
    @State private var choosingFiles = false
    @State private var photos: [PhotosPickerItem] = []

    var body: some View {
        ActionSheet(title: "Extensions", close: { closeSheet?() }) { extensions in
            overview(extensions)
        }
    }

    private func overview(_ extensions: ActionRows) -> some View {
        PaletteSheet(title: "Add and open") {
            RowGroup {
                RowButton(title: "Attach a photo", subtitle: "Goes with your next message", systemImage: "photo") {
                    choosingPhotos = true
                }
                RowButton(title: "Attach a file", subtitle: "Text, documents and images", systemImage: "paperclip") {
                    choosingFiles = true
                }
            }
            extensions
            RowGroup(title: "Open in full SillyTavern") {
                SillyTavernRow(title: "World Info", systemImage: "book", panel: "World Info")
                SillyTavernRow(title: "Author’s Note", systemImage: "note.text", panel: "Author’s Note")
                SillyTavernRow(title: "Extensions", systemImage: "square.grid.2x2", panel: "Extensions")
                SillyTavernRow(title: "This chat, original interface", systemImage: "globe", panel: nil)
            }
        }
        .photosPicker(isPresented: $choosingPhotos, selection: $photos, maxSelectionCount: 10, matching: .images)
        .fileImporter(isPresented: $choosingFiles, allowedContentTypes: [.item], allowsMultipleSelection: true) { result in
            guard case .success(let urls) = result else { return }
            attach { urls.compactMap(PickedFile.init(contentsOf:)) }
        }
        .onChange(of: photos) { _, items in
            guard !items.isEmpty else { return }
            photos = []
            attach { await PickedFile.photos(items) }
        }
    }

    /// Closes the sheet and hands the picked files to SillyTavern's send form.
    private func attach(_ pick: @escaping @MainActor () async -> [PickedFile]) {
        guard let thread = runtime.chat.thread else { return }
        closeSheet?()
        Task {
            let files = await pick()
            if files.isEmpty {
                runtime.notice = "Those files couldn’t be read."
            } else {
                await runtime.attach(files, in: thread)
            }
        }
    }
}

extension PickedFile {
    /// Reads a file the user picked in Files, which is only reachable inside its security scope.
    init?(contentsOf url: URL) {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url) else { return nil }
        let type = UTType(filenameExtension: url.pathExtension)?.preferredMIMEType ?? "application/octet-stream"
        self.init(name: url.lastPathComponent, type: type, data: data)
    }

    /// Whether iOS made this copy for the app when another app opened the file with it.
    static func isHandedOverCopy(_ url: URL, home: String = NSHomeDirectory()) -> Bool {
        let folder = url.deletingLastPathComponent().resolvingSymlinksInPath()
        return folder.lastPathComponent.hasSuffix("Inbox") && folder.path.hasPrefix(URL(filePath: home).resolvingSymlinksInPath().path + "/")
    }

    /// Photos as JPEG, which every SillyTavern browser and captioning backend reads; HEIC is not.
    static func photos(_ items: [PhotosPickerItem]) async -> [PickedFile] {
        var files: [PickedFile] = []
        for (number, item) in items.enumerated() {
            guard let data = try? await item.loadTransferable(type: Data.self),
                  let jpeg = UIImage(data: data)?.jpegData(compressionQuality: 0.9) else { continue }
            let name = items.count == 1 ? "Photo.jpg" : "Photo \(number + 1).jpg"
            files.append(PickedFile(name: name, type: "image/jpeg", data: jpeg))
        }
        return files
    }
}

// MARK: - Groups

private struct SpeakerSheet: View {
    @Binding var sheet: ConversationSheet?
    @Environment(STRuntime.self) private var runtime

    var body: some View {
        PaletteSheet(title: "Who answers next") {
            RowGroup {
                ChoiceRow(title: "Automatic", subtitle: "SillyTavern’s group reply order decides", selected: runtime.nextSpeaker == nil) {
                    runtime.nextSpeaker = nil
                    sheet = nil
                }
                ForEach(runtime.chat.groupMembers, id: \.self) { member in
                    ChoiceRow(title: runtime.character(member)?.name ?? member, subtitle: "Answers your messages", selected: runtime.nextSpeaker == member) {
                        runtime.nextSpeaker = member
                        sheet = nil
                    } leading: {
                        AvatarView(url: runtime.images.avatarThumbnail(file: member), loader: runtime.images, name: runtime.character(member)?.name ?? member, width: 32)
                    }
                }
            }
            RowGroup {
                SillyTavernRow(title: "Group settings in SillyTavern", subtitle: "Reply strategy, muting, auto mode", systemImage: "person.2", panel: "Group editor")
            }
        }
    }
}

// MARK: - Message menu

/// The long-press menu for one message. On the user's own messages Edit comes first.
struct MessageMenu: View {
    let request: STMessageMenuRequest
    @Environment(STRuntime.self) private var runtime
    @Environment(\.palette) private var palette

    var body: some View {
        ActionSheet(ref: request.ref, title: "More actions", close: { runtime.messageMenu = nil }) { extensions in
            overview(extensions)
        }
        .presentationDetents([.medium, .large])
    }

    private func overview(_ extensions: ActionRows) -> some View {
        PaletteSheet(title: request.isUser ? "Your message" : "Message") {
            Text(request.preview)
                .font(palette.font(.meta))
                .foregroundStyle(palette.secondary)
                .lineLimit(3)
                .padding(.horizontal, 4)
            RowGroup {
                ForEach(items, id: \.title) { item in
                    RowButton(title: item.title, systemImage: item.symbol, role: item.destructive ? .destructive : nil) {
                        runtime.messageMenu = nil
                        Task { await item.run() }
                    }
                }
            }
            extensions
        }
    }

    private struct Item {
        let title: String
        let symbol: String
        var destructive = false
        let run: @MainActor () async -> Void
    }

    private var items: [Item] {
        let ref = request.ref
        let copy = Item(title: "Copy", symbol: "doc.on.doc") { [text = request.text] in UIPasteboard.general.string = text }
        let edit = Item(title: "Edit", symbol: "pencil") { await runtime.editMessage(ref: ref) }
        var rest: [Item] = [
            Item(title: "Branch from here", symbol: "arrow.triangle.branch") { await runtime.messageAction(.branch, ref: ref) },
            Item(title: "Checkpoint", symbol: "flag") { await runtime.messageAction(.checkpoint, ref: ref) },
        ]
        if request.isHidden {
            rest.append(Item(title: "Show to the AI again", symbol: "eye") { await runtime.messageAction(.unhide, ref: ref) })
        } else if !request.isSystem {
            rest.append(Item(title: "Hide from prompt", symbol: "eye.slash") { await runtime.messageAction(.hide, ref: ref) })
        }
        rest.append(Item(title: "More in SillyTavern", symbol: "arrow.up.forward.square") { await runtime.messageAction(.openInSillyTavern, ref: ref) })
        rest.append(Item(title: "Delete", symbol: "trash", destructive: true) { await runtime.deleteWithUndo(ref: ref) })
        return (request.isUser ? [edit, copy] : [copy, edit]) + rest
    }
}
