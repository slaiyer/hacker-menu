import SwiftUI

struct ExternalLink: View {
    let title: String
    let link: URL
    let openConfig: NSWorkspace.OpenConfiguration
    @Binding var isHighlighted: Bool
    @Binding var isActive: Bool

    @State private var isHover: Bool = false

    var body: some View {
        HStack {
            Button(
                action: { NSWorkspace.shared.open(link, configuration: openConfig) },
                label: {
                    Text(title)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
            )
            .buttonStyle(.borderless)
            .focusable(false)
            .onHover { hovering in isHover = hovering }
            .fontWeight(.light)
            .underline(isHover || isActive, color: .accent.mix(with: .primary, by: 0.5))
            .shadow(color: .accent, radius: isHighlighted || isHover || isActive ? 5 : 0)
            .animation(.default, value: isHighlighted || isHover || isActive)

            Spacer()
        }
    }
}
