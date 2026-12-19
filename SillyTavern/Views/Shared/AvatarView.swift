import SwiftUI

/// A character, group or persona avatar in SillyTavern's active avatar shape.
struct AvatarView: View {
    let url: URL?
    let loader: ServerImageLoader?
    var name: String = ""
    var width: CGFloat = 44
    @Environment(\.stTheme) private var theme

    var body: some View {
        let shape = theme.avatarShape
        let height = width / shape.aspectRatio
        ServerImage(url: url, loader: loader) {
            ZStack {
                theme.botMessage.opaque.color.opacity(0.6)
                Text(initials)
                    .font(.system(size: width * 0.36, weight: .semibold))
                    .foregroundStyle(theme.body.color.opacity(0.7))
            }
        }
        .frame(width: width, height: height)
        .clipShape(RoundedRectangle(cornerRadius: shape.cornerRadius(forWidth: width), style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: shape.cornerRadius(forWidth: width), style: .continuous)
                .strokeBorder(theme.border.color, lineWidth: 0.5)
        )
        .accessibilityHidden(true)
    }

    private var initials: String {
        let words = name.split(separator: " ").prefix(2)
        return words.compactMap { $0.first.map(String.init) }.joined()
    }
}

/// Avatar-shaped placeholders for loading lists.
struct AvatarPlaceholder: View {
    var width: CGFloat = 44
    @Environment(\.stTheme) private var theme

    var body: some View {
        let shape = theme.avatarShape
        RoundedRectangle(cornerRadius: shape.cornerRadius(forWidth: width), style: .continuous)
            .fill(theme.body.color.opacity(0.08))
            .frame(width: width, height: width / shape.aspectRatio)
    }
}
