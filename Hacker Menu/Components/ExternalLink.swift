import SwiftUI

struct ExternalLink: View {
    let title: String
    let link: URL
    let openConfig: NSWorkspace.OpenConfiguration
    @Binding var isActive: Bool

    @State private var isHover: Bool = false

    var body: some View {
        HStack {
            Button(
                action: { NSWorkspace.shared.open(link, configuration: openConfig) },
                label: {
                    Text(isHover ? "􀉣 " + title : title)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
            )
            .buttonStyle(.borderless)
            .focusable(false)
            .onHover { hovering in isHover = hovering }
            .fontWeight(.light)
            .underline(isHover || isActive)
            .shadow(color: .accent, radius: isHover || isActive ? 5 : 0)
            .animation(.default, value: isHover || isActive)

            Spacer()
        }
    }
}
