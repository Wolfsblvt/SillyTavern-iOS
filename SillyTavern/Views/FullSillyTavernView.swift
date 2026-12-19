import SwiftUI

/// The original SillyTavern interface: the same retained page, unframed, under one way back.
struct FullSillyTavernView: View {
    @Environment(STRuntime.self) private var runtime
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button {
                    runtime.closeFull()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left").font(.system(size: 17, weight: .semibold))
                        Text("Back to the app").font(palette.font(.body))
                    }
                    .frame(minHeight: 44)
                }
                .accessibilityIdentifier("back-to-app")
                Spacer()
            }
            .padding(.horizontal, 12)
            .bar(.top)
            RetainedWebView(placement: runtime.placement)
                .ignoresSafeArea(edges: .bottom)
        }
        .background(palette.background.ignoresSafeArea())
    }
}
