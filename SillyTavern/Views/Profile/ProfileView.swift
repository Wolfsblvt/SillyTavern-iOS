import SwiftUI

/// A character or group profile: art, chats with branches, greetings, and Edit in SillyTavern.
struct ProfileView: View {
    let subject: STSubject
    @Environment(STRuntime.self) private var runtime
    @Environment(Navigator.self) private var navigator
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss
    @State private var chats: [STChatFile] = []
    @State private var loaded = false
    @State private var sprites: STSprites?

    private var character: STCharacter? {
        if case .character(let avatar) = subject { return runtime.character(avatar) }
        return nil
    }

    private var group: STGroup? {
        if case .group(let id) = subject { return runtime.group(id) }
        return nil
    }

    var body: some View {
        let name = runtime.name(of: subject)
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                hero(name: name)
                VStack(alignment: .leading, spacing: 20) {
                    actions
                    if let tags = character?.tags, !tags.isEmpty {
                        FlowTags(tags: tags)
                    }
                    if let about = character?.creatorNotes ?? character?.description, !about.isEmpty {
                        Text(about).font(palette.font(.body)).foregroundStyle(palette.secondary)
                    }
                    if let group {
                        RowGroup(title: "Members") {
                            ForEach(group.members, id: \.self) { member in
                                RowButton(title: runtime.character(member)?.name ?? member, subtitle: nil) {
                                    navigator.show(.profile(.character(member)))
                                } trailing: {
                                    Image(systemName: "chevron.right").foregroundStyle(palette.tertiary)
                                }
                            }
                        }
                    }
                    chatsSection
                    if let character {
                        RowGroup(title: "Character") {
                            expressionsRow
                            greetingsRow(character)
                            RowButton(title: "Edit in SillyTavern", subtitle: "Description, lore, advanced definitions", systemImage: "arrow.up.forward.square") {
                                editInSillyTavern(panel: "Character editor")
                            }
                        }
                    } else {
                        RowGroup {
                            RowButton(title: "Edit in SillyTavern", subtitle: "Members, reply order, group settings", systemImage: "arrow.up.forward.square") {
                                editInSillyTavern(panel: "Group editor")
                            }
                        }
                    }
                }
                .padding(16)
                .frame(maxWidth: 720, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
        }
        .ignoresSafeArea(edges: .top)
        .background { ServerBackground() }
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .task(id: subject) {
            chats = await runtime.chats(of: subject)
            loaded = true
            if let character { sprites = await runtime.sprites(of: character) }
        }
    }

    private var expressionsRow: some View {
        HStack(spacing: 12) {
            Image(systemName: "theatermasks").frame(width: 24).foregroundStyle(palette.secondary)
            RowText(title: "Expressions", subtitle: expressionsSummary)
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 48)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("expressions")
    }

    private var expressionsSummary: String? {
        guard let sprites else { return nil }
        switch (sprites.count, sprites.enabled) {
        case (0, _): return "No sprites. The stage shows the card art."
        case (let count, true): return "\(count) \(count == 1 ? "sprite" : "sprites"). The stage follows the mood of each reply."
        case (let count, false): return "\(count) \(count == 1 ? "sprite" : "sprites"). Character Expressions is off in SillyTavern, so the stage shows the card art."
        }
    }

    private func hero(name: String) -> some View {
        ZStack(alignment: .bottomLeading) {
            Group {
                if let character {
                    ServerImage(url: runtime.images.characterArt(file: character.avatar), loader: runtime.images) { palette.fill }
                } else if let group {
                    HStack(spacing: 2) {
                        ForEach(group.members.prefix(3), id: \.self) { member in
                            ServerImage(url: runtime.images.characterArt(file: member), loader: runtime.images) { palette.fill }
                                .frame(maxWidth: .infinity)
                                .clipped()
                        }
                    }
                }
            }
            .frame(height: 340)
            .frame(maxWidth: .infinity)
            .clipped()
            LinearGradient(colors: [.clear, .black.opacity(0.75)], startPoint: .center, endPoint: .bottom)
            VStack(alignment: .leading, spacing: 4) {
                Text(name).font(palette.font(.title)).foregroundStyle(.white)
                if let group {
                    Text("\(group.members.count) members").font(palette.font(.meta)).foregroundStyle(.white.opacity(0.8))
                }
            }
            .padding(16)
        }
        .frame(height: 340)
        .overlay(alignment: .top) {
            HStack {
                glassButton("chevron.left", label: "Back") { dismiss() }
                Spacer()
                if let character {
                    glassButton(character.fav ? "star.fill" : "star", label: character.fav ? "Remove from favourites" : "Add to favourites", tint: character.fav ? Palette.favourite : .white) {
                        Task { await runtime.setFavourite(character.avatar, !character.fav) }
                    }
                }
                glassButton("pencil", label: "Edit in SillyTavern") {
                    editInSillyTavern(panel: group == nil ? "Character editor" : "Group editor")
                }
            }
            .padding(.horizontal, 12)
            .safeAreaPadding(.top)
            .padding(.top, 4)
        }
    }

    private func glassButton(_ symbol: String, label: String, tint: Color = .white, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 40, height: 40)
                .background(Circle().fill(.ultraThinMaterial))
        }
        .frame(width: 44, height: 44)
        .accessibilityLabel(label)
    }

    @ViewBuilder private var actions: some View {
        if let latest = chats.first {
            VStack(spacing: 10) {
                Button("Continue “\(latest.fileName)”") { open(chatFile: latest.fileName) }
                    .buttonStyle(PrimaryButtonStyle())
                Button("New chat") { startNewChat(greeting: nil) }
                    .font(palette.font(.body).weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .panel(radius: palette.buttonRadius)
            }
        } else if loaded {
            Button("Start the first chat") { startNewChat(greeting: nil) }
                .buttonStyle(PrimaryButtonStyle())
        }
    }

    @ViewBuilder private var chatsSection: some View {
        if !loaded {
            ProgressView().frame(maxWidth: .infinity)
        } else if chats.isEmpty {
            Text("No chats yet. Starting one opens with the greeting.")
                .font(palette.font(.body))
                .foregroundStyle(palette.secondary)
        } else {
            RowGroup(title: "Chats") {
                ForEach(chats) { chat in
                    RowButton(
                        title: chat.fileName,
                        subtitle: "\(chat.isBranch ? "Branch · " : "")\(chat.messageCount) messages · \(RelativeTime.short(chat.lastDate))",
                        systemImage: chat.isBranch ? "arrow.triangle.branch" : nil
                    ) {
                        open(chatFile: chat.fileName)
                    } trailing: {
                        if runtime.isUnread(subject, chatFile: chat.fileName) { UnreadDot() }
                        Image(systemName: "chevron.right").foregroundStyle(palette.tertiary)
                    }
                }
            }
        }
    }

    @ViewBuilder private func greetingsRow(_ character: STCharacter) -> some View {
        if character.greetings > 1 {
            Menu {
                ForEach(0..<character.greetings, id: \.self) { index in
                    Button(index == 0 ? "First greeting" : "Alternate greeting \(index)") {
                        startNewChat(greeting: index)
                    }
                }
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "text.bubble").frame(width: 24).foregroundStyle(palette.secondary)
                    RowText(title: "Greetings", subtitle: "\(character.greetings) greetings. Start a new chat from any of them, or swipe the first message.")
                    Image(systemName: "chevron.up.chevron.down").foregroundStyle(palette.tertiary)
                }
                .padding(.horizontal, 16)
                .frame(minHeight: 48)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        } else {
            HStack(spacing: 12) {
                Image(systemName: "text.bubble").frame(width: 24).foregroundStyle(palette.secondary)
                RowText(title: "Greetings", subtitle: "One greeting")
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 48)
        }
    }

    private func open(chatFile: String) {
        Task { await runtime.open(subject, chatFile: chatFile) }
        navigator.show(.chat(subject))
    }

    private func startNewChat(greeting: Int?) {
        Task { await runtime.newChat(with: subject, greeting: greeting) }
        navigator.show(.chat(subject))
    }

    /// SillyTavern's editors edit the selected character or group, so select it first.
    private func editInSillyTavern(panel: String) {
        Task {
            await runtime.open(subject)
            runtime.openFull(panel: panel)
        }
    }
}

/// Tags as small chips that wrap.
private struct FlowTags: View {
    let tags: [String]
    @Environment(\.palette) private var palette

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(tags, id: \.self) { tag in
                    Text(tag)
                        .font(palette.font(.meta))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(palette.fill))
                }
            }
        }
    }
}
