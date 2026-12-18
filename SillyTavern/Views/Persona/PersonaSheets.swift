import SwiftUI

/// The persona in use, why it is in use, and SillyTavern's locks: for the open chat, for its character or
/// group, and as the default. Without a chat, as in Settings, only the default can be set.
struct PersonaPage: View {
    let subject: STSubject?
    var back: (() -> Void)?
    @Environment(STRuntime.self) private var runtime
    @Environment(\.palette) private var palette

    private var thread: STThread? { subject.flatMap { runtime.openThread(of: $0) } }

    var body: some View {
        let personas = runtime.personas
        PaletteSheet(title: "Persona", back: back) {
            if let persona = personas.active {
                HStack(spacing: 14) {
                    AvatarView(url: runtime.personaAvatarURL(persona), loader: runtime.images, name: persona.name, width: 56)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(persona.name).font(palette.font(.section))
                        Text(runtime.personaReason(for: subject)).font(palette.font(.meta)).foregroundStyle(palette.secondary)
                    }
                }
                .padding(.horizontal, 4)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("persona-current")
                if personas.canLock { locks(for: persona) }
            }
            RowGroup(title: "All personas") {
                ForEach(personas.list) { persona in
                    PersonaRow(persona: persona, selected: persona.avatar == personas.current, badges: badges(of: persona)) {
                        Task { await runtime.setPersona(persona.avatar, in: thread) }
                    }
                }
            }
            RowGroup {
                SillyTavernRow(
                    title: "Manage personas in SillyTavern", subtitle: "Descriptions, pictures, lorebooks and backups",
                    systemImage: "person.crop.circle", panel: "Persona Management"
                )
            }
        }
    }

    @ViewBuilder private func locks(for persona: STPersona) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            RowGroup(title: "Use \(persona.name)") {
                if let subject, let thread {
                    ToggleRow(title: "In this chat", subtitle: thread.chatId, isOn: lock(.chat, persona, persona.inChat))
                        .accessibilityIdentifier("persona-lock-chat")
                    ToggleRow(
                        title: "With \(runtime.name(of: subject))",
                        subtitle: subject.isGroup ? "Every chat with this group" : "Every chat with this character",
                        isOn: lock(.character, persona, persona.withSubject)
                    )
                    .accessibilityIdentifier("persona-lock-character")
                }
                ToggleRow(title: "By default", subtitle: "Wherever nothing else is set", isOn: lock(.byDefault, persona, persona.isDefault))
                    .accessibilityIdentifier("persona-lock-default")
            }
            if let subject {
                Text(orderNote(subject))
                    .font(palette.font(.meta))
                    .foregroundStyle(palette.secondary)
                    .padding(.horizontal, 4)
            }
        }
    }

    /// The switch moves once SillyTavern has changed the lock.
    private func lock(_ lock: PersonaLock, _ persona: STPersona, _ isOn: Bool) -> Binding<Bool> {
        Binding(
            get: { isOn },
            set: { on in Task { await runtime.setPersonaLock(lock, on, for: persona, in: thread) } }
        )
    }

    private func orderNote(_ subject: STSubject) -> String {
        let order = "The chat’s persona comes first, then the \(subject.isGroup ? "group" : "character")’s, then your default."
        let connected = runtime.personas.list.filter(\.withSubject).count
        return connected > 1 && runtime.personas.asks ? "\(order) \(runtime.name(of: subject)) has \(connected) personas, so a new chat asks which one." : order
    }

    private func badges(of persona: STPersona) -> [PersonaRow.Badge] {
        var badges: [PersonaRow.Badge] = []
        if let subject {
            if persona.inChat { badges.append(.init(systemImage: "lock", label: "Locked to this chat")) }
            if persona.withSubject {
                badges.append(.init(systemImage: subject.isGroup ? "person.2" : "person", label: "Connected to \(runtime.name(of: subject))"))
            }
        }
        if persona.isDefault { badges.append(.init(systemImage: "star", label: "Default")) }
        return badges
    }
}

/// SillyTavern's "which persona?" for a chat whose character or group has several.
struct PersonaAskSheet: View {
    let subject: STSubject
    @Environment(STRuntime.self) private var runtime
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss
    @State private var remember = true

    var body: some View {
        // Kept while the sheet leaves, when the question is already answered.
        let choices = runtime.personas.list.filter { runtime.personaAsk?.personas.contains($0.avatar) ?? $0.withSubject }
        PaletteSheet(title: "Who are you here?", closeLabel: "None") {
            Text("\(runtime.name(of: subject)) has several personas connected. Pick one for this chat.")
                .font(palette.font(.body))
                .foregroundStyle(palette.secondary)
                .padding(.horizontal, 4)
            RowGroup {
                ForEach(choices) { persona in
                    PersonaRow(persona: persona, selected: false) {
                        Task { await runtime.answerPersonaAsk(persona, remember: remember) }
                        dismiss()
                    }
                    .accessibilityIdentifier("persona-choice")
                }
            }
            RowGroup {
                ToggleRow(title: "Remember for this chat", subtitle: "Otherwise it asks again next time", isOn: $remember)
            }
        }
        .presentationDetents([.medium, .large])
    }
}

/// The persona in use as a row that leads to its page.
struct PersonaSummary: View {
    let subject: STSubject?
    @Environment(STRuntime.self) private var runtime
    @Environment(\.palette) private var palette

    var body: some View {
        let persona = runtime.personas.active
        HStack(spacing: 12) {
            AvatarView(url: runtime.personaAvatarURL(persona), loader: runtime.images, name: persona?.name ?? "", width: 32)
            RowText(title: persona?.name ?? "No persona", subtitle: runtime.personaReason(for: subject))
                .foregroundStyle(palette.text)
            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(palette.tertiary)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 52)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

private struct PersonaRow: View {
    struct Badge: Hashable {
        var systemImage: String
        var label: String
    }

    let persona: STPersona
    let selected: Bool
    var badges: [Badge] = []
    let action: () -> Void
    @Environment(STRuntime.self) private var runtime
    @Environment(\.palette) private var palette

    var body: some View {
        ChoiceRow(title: persona.name, subtitle: persona.note, selected: selected, action: action) {
            AvatarView(url: runtime.personaAvatarURL(persona), loader: runtime.images, name: persona.name, width: 32)
        }
        .padding(.trailing, CGFloat(badges.count) * 22)
        .overlay(alignment: .trailing) {
            HStack(spacing: 6) {
                ForEach(badges, id: \.self) { Image(systemName: $0.systemImage) }
            }
            .font(.system(size: 13))
            .foregroundStyle(palette.secondary)
            .padding(.trailing, 16)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
        .accessibilityValue(badges.map(\.label).joined(separator: ", "))
    }
}

extension STRuntime {
    /// Why this persona speaks, in a line. In Settings no chat counts, only the default.
    func personaReason(for subject: STSubject?) -> String {
        guard let subject else {
            return personas.active?.isDefault == true ? "Your default persona" : "In use now"
        }
        switch personas.reason ?? .unlocked {
        case .chat: return "Locked to this chat"
        case .subject: return "Connected to \(name(of: subject))"
        case .byDefault: return "Your default persona"
        case .unlocked: return "In use now"
        case .temporary(let next):
            guard let next else { return "Only for now. SillyTavern asks again the next time this chat opens." }
            return "Only for now. \(next) is back the next time this chat opens."
        }
    }
}
