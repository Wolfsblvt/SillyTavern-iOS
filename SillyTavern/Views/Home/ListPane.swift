import SwiftUI

/// The Chats home and the Library: one list pane, switched by tab (phone) or segmented control (wide).
struct ListPane: View {
    @Environment(STRuntime.self) private var runtime
    @Environment(Navigator.self) private var navigator
    @Environment(\.palette) private var palette
    @State private var query = ""
    @State private var libraryQuery = ""
    @State private var libraryTag: String?

    private var isLibrary: Bool { navigator.tab == .library }

    var body: some View {
        @Bindable var navigator = navigator
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if navigator.wide {
                    Picker("Sections", selection: $navigator.tab) {
                        Text("Chats").tag(Navigator.Tab.chats)
                        Text("Library").tag(Navigator.Tab.library)
                    }
                    .pickerStyle(.segmented)
                }
                if isLibrary {
                    SearchField(placeholder: "Search characters", text: $libraryQuery)
                    LibraryResults(query: libraryQuery, tag: $libraryTag)
                } else {
                    SearchField(placeholder: "Search chats", text: $query)
                    ChatsResults(query: query)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
        .safeAreaInset(edge: .top, spacing: 0) { header }
        .background { ServerBackground() }
        .refreshable {
            await runtime.refreshSnapshot()
            await runtime.refreshRecentChats()
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    private var header: some View {
        HStack(spacing: 12) {
            Text(isLibrary ? "Library" : "Chats")
                .font(palette.font(.title))
                .accessibilityAddTraits(.isHeader)
            Spacer()
            if isLibrary {
                Button {
                    runtime.openFull(panel: "Character Management")
                } label: {
                    Image(systemName: "plus").font(.system(size: 19, weight: .medium)).frame(width: 44, height: 44)
                }
                .accessibilityLabel("Add or import a character in SillyTavern")
            }
            Button {
                navigator.showSettings = true
            } label: {
                AvatarView(url: runtime.personaAvatarURL(runtime.snapshot?.persona), loader: runtime.images, name: runtime.snapshot?.persona?.name ?? "", width: 34)
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("\(runtime.snapshot?.persona?.name ?? "Persona"). Persona and settings")
            .accessibilityIdentifier("settings")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 4)
        .bar(.top)
    }
}

/// The user's SillyTavern background under the chat tint, behind lists and the conversation.
struct ServerBackground: View {
    @Environment(STRuntime.self) private var runtime
    @Environment(\.palette) private var palette

    var body: some View {
        ZStack {
            palette.isSillyTavern ? Color.black : palette.background
            if palette.isSillyTavern, let url = runtime.background {
                GeometryReader { proxy in
                    ServerImage(url: url, loader: runtime.images) { Color.clear }
                        .frame(width: proxy.size.width, height: proxy.size.height)
                        .clipped()
                }
            }
            palette.isSillyTavern ? palette.chatTint : Color.clear
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

// MARK: - Chats

private struct ChatsResults: View {
    let query: String
    @Environment(STRuntime.self) private var runtime
    @Environment(\.palette) private var palette

    var body: some View {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        let rows = runtime.recentChats.filter { chat in
            guard let subject = chat.subject else { return false }
            return q.isEmpty || runtime.name(of: subject).lowercased().contains(q)
        }
        VStack(alignment: .leading, spacing: 16) {
            if !runtime.recentChatsLoaded {
                ChatsLoading()
            } else {
                if q.isEmpty {
                    FavouritesStrip()
                }
                if rows.isEmpty {
                    Text(q.isEmpty
                         ? "No chats yet. Pick someone in the Library to start one."
                         : "Nothing matches “\(query)”. Search looks at character and group names.")
                        .font(palette.font(.body))
                        .foregroundStyle(palette.secondary)
                        .padding(.vertical, 24)
                        .frame(maxWidth: .infinity)
                        .multilineTextAlignment(.center)
                } else {
                    LazyVStack(spacing: 0) {
                        ForEach(rows) { chat in
                            if let subject = chat.subject {
                                ChatRow(chat: chat, subject: subject)
                            }
                        }
                    }
                }
            }
        }
    }
}

/// The user's SillyTavern favourites, even ones with no chat yet.
private struct FavouritesStrip: View {
    @Environment(STRuntime.self) private var runtime
    @Environment(Navigator.self) private var navigator
    @Environment(\.palette) private var palette

    var body: some View {
        let favourites = (runtime.snapshot?.characters ?? []).filter(\.fav)
        if !favourites.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 14) {
                    ForEach(favourites) { character in
                        Button {
                            openLatest(character)
                        } label: {
                            VStack(spacing: 6) {
                                AvatarView(url: runtime.images.avatarThumbnail(file: character.avatar), loader: runtime.images, name: character.name, width: 60)
                                Text(firstName(character.name))
                                    .font(palette.font(.meta))
                                    .lineLimit(1)
                                    .frame(width: 68)
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(character.name)
                    }
                }
                .padding(.vertical, 4)
            }
            .accessibilityLabel("Favourites")
        }
    }

    private func openLatest(_ character: STCharacter) {
        let subject = STSubject.character(character.avatar)
        Task { await runtime.open(subject) }
        navigator.show(.chat(subject), fromList: true)
    }

    private func firstName(_ name: String) -> String {
        let trimmed = name.replacingOccurrences(of: #"^(Professor|Captain|Sister|Dr\.|The) "#, with: "", options: .regularExpression)
        return trimmed.split(separator: " ").first.map(String.init) ?? name
    }
}

/// One row per character or group: avatar, name, last line, time.
private struct ChatRow: View {
    let chat: STRecentChat
    let subject: STSubject
    @Environment(STRuntime.self) private var runtime
    @Environment(Navigator.self) private var navigator
    @Environment(\.palette) private var palette
    @State private var confirmDelete = false

    var body: some View {
        let name = runtime.name(of: subject)
        let current = navigator.wide && runtime.chat.subject == subject
        Button {
            Task { await runtime.open(subject, chatFile: chat.fileName) }
            navigator.show(.chat(subject), fromList: true)
        } label: {
            HStack(spacing: 12) {
                AvatarView(url: runtime.avatarURL(of: subject), loader: runtime.images, name: name, width: 52)
                VStack(alignment: .leading, spacing: 3) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(name).font(palette.font(.section)).lineLimit(1)
                        Spacer(minLength: 8)
                        Text(RelativeTime.short(chat.lastDate))
                            .font(palette.font(.meta))
                            .foregroundStyle(palette.tertiary)
                    }
                    Text(chat.lastMessage.isEmpty ? chat.chatName : chat.lastMessage)
                        .font(palette.font(.body))
                        .foregroundStyle(palette.secondary)
                        .lineLimit(2)
                }
            }
            .padding(.vertical, 10)
            .padding(.horizontal, current ? 8 : 0)
            .background {
                if current {
                    RoundedRectangle(cornerRadius: palette.panelRadius, style: .continuous).fill(palette.fill)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .contextMenu {
            if case .character(let avatar) = subject, let character = runtime.character(avatar) {
                Button(character.fav ? "Remove from favourites" : "Add to favourites", systemImage: "star") {
                    Task { await runtime.setFavourite(avatar, !character.fav) }
                }
            }
            Button("New chat", systemImage: "plus") {
                Task {
                    await runtime.open(subject)
                    await runtime.newChat()
                }
                navigator.show(.chat(subject), fromList: true)
            }
            Button("Profile", systemImage: "person.crop.rectangle") {
                navigator.show(.profile(subject), fromList: true)
            }
            Button("Delete chat", systemImage: "trash", role: .destructive) {
                confirmDelete = true
            }
        }
        .confirmationDialog("Delete “\(chat.chatName)”?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete chat", role: .destructive) {
                Task { await runtime.deleteChat(of: subject, fileName: chat.fileName) }
            }
        } message: {
            Text("SillyTavern deletes the chat file from the server.")
        }
    }
}

/// Avatar-shaped placeholders while the first list loads.
private struct ChatsLoading: View {
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 14) {
                ForEach(0..<4, id: \.self) { _ in AvatarPlaceholder(width: 60) }
            }
            ForEach(0..<5, id: \.self) { _ in
                HStack(spacing: 12) {
                    AvatarPlaceholder(width: 52)
                    VStack(alignment: .leading, spacing: 8) {
                        RoundedRectangle(cornerRadius: 4).fill(palette.fill).frame(width: 120, height: 12)
                        RoundedRectangle(cornerRadius: 4).fill(palette.fill).frame(height: 10)
                    }
                }
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Loading chats")
    }
}

// MARK: - Library

private struct LibraryResults: View {
    let query: String
    @Binding var tag: String?
    @Environment(STRuntime.self) private var runtime
    @Environment(Navigator.self) private var navigator
    @Environment(\.palette) private var palette

    var body: some View {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        let characters = (runtime.snapshot?.characters ?? [])
            .filter { (q.isEmpty || $0.name.lowercased().contains(q)) && (tag == nil || $0.tags.contains(tag!)) }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        let groups = (runtime.snapshot?.groups ?? []).filter { q.isEmpty || $0.name.lowercased().contains(q) }
        let tags = Array(Set((runtime.snapshot?.characters ?? []).flatMap(\.tags))).sorted()

        VStack(alignment: .leading, spacing: 18) {
            if !tags.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        chip(nil, "All")
                        ForEach(tags, id: \.self) { chip($0, $0) }
                    }
                }
            }
            if !groups.isEmpty && tag == nil {
                section("Groups")
                VStack(spacing: 0) {
                    ForEach(groups) { group in
                        Button {
                            navigator.show(.profile(.group(group.id)), fromList: true)
                        } label: {
                            HStack(spacing: 12) {
                                AvatarView(url: runtime.avatarURL(of: .group(group.id)), loader: runtime.images, name: group.name, width: 52)
                                RowText(title: group.name, subtitle: "\(group.members.count) members · \(group.chats.count) chats")
                            }
                            .padding(.vertical, 8)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            if !characters.isEmpty {
                section("Characters")
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 104, maximum: 160), spacing: 12)], spacing: 16) {
                    ForEach(characters) { character in
                        CharacterCard(character: character)
                    }
                }
            }
            if characters.isEmpty && groups.isEmpty {
                Text("No characters match.\nNew characters are created or imported in full SillyTavern.")
                    .font(palette.font(.body))
                    .foregroundStyle(palette.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 24)
            }
        }
    }

    private func section(_ title: String) -> some View {
        Text(title).font(palette.font(.section)).accessibilityAddTraits(.isHeader)
    }

    private func chip(_ value: String?, _ label: String) -> some View {
        let selected = tag == value
        return Button(label) { tag = value }
            .font(palette.font(.meta).weight(.semibold))
            .padding(.horizontal, 12)
            .frame(minHeight: 32)
            .background(Capsule().fill(selected ? palette.accent.opacity(0.25) : palette.fill))
            .overlay(Capsule().strokeBorder(selected ? palette.accent : .clear, lineWidth: 1))
            .buttonStyle(.plain)
            .accessibilityAddTraits(selected ? [.isSelected] : [])
    }
}

private struct CharacterCard: View {
    let character: STCharacter
    @Environment(STRuntime.self) private var runtime
    @Environment(Navigator.self) private var navigator
    @Environment(\.palette) private var palette

    var body: some View {
        Button {
            navigator.show(.profile(.character(character.avatar)), fromList: true)
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                ServerImage(url: runtime.images.avatarThumbnail(file: character.avatar), loader: runtime.images) {
                    palette.fill
                }
                .aspectRatio(2.0 / 3.0, contentMode: .fit)
                .frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: palette.panelRadius, style: .continuous))
                .overlay(alignment: .topTrailing) {
                    if character.fav {
                        Image(systemName: "star.fill")
                            .font(.system(size: 13))
                            .foregroundStyle(Palette.favourite)
                            .padding(6)
                            .background(Circle().fill(.black.opacity(0.45)))
                            .padding(6)
                            .accessibilityLabel("Favourite")
                    }
                }
                Text(character.name).font(palette.font(.speaker)).lineLimit(1)
                if let notes = character.creatorNotes, !notes.isEmpty {
                    Text(notes).font(palette.font(.meta)).foregroundStyle(palette.secondary).lineLimit(2)
                }
            }
        }
        .buttonStyle(.plain)
    }
}
