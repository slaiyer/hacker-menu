import SwiftUI

struct PostsListing: View {
    let posts: [StoryFetchResponse]

    private static let openConfig = {
        let conf = NSWorkspace.OpenConfiguration()
        conf.activates = false
        return conf
    }()

    private static let dateTimeFormatter = RelativeDateTimeFormatter()

    var body: some View {
        ForEach(posts) { post in
            let postTime = Date(timeIntervalSince1970: TimeInterval(post.time))

            PostRow(
                post: post,
                postTime: postTime,
                timestamp: PostsListing.dateTimeFormatter.localizedString(for: postTime, relativeTo: .now),
                openConfig: PostsListing.openConfig,
            )
        }
    }
}

struct PostRow: View {
    let post: StoryFetchResponse
    let postTime: Date
    let timestamp: String
    let openConfig: NSWorkspace.OpenConfiguration

    @State private var isHoverRow: Bool = false
    @State private var showTipRow: Bool = false
    @State private var isHoverExtLink: Bool = false
    @State private var isActiveExternalLink: Bool = false
    @State private var isActiveHnLink: Bool = false

    var body: some View {
        let extURL: URL? = if let url = post.url, let extURL = URL(string: url) { extURL } else { nil }
        let hnURL = URL(string: "https://news.ycombinator.com/item?id=\(post.id)")!

        Group {
            VStack(alignment: .leading) {
                let title = post.title ?? "⸻"

                if let extURL {
                    ExternalLink(
                        title: title,
                        link: extURL,
                        openConfig: openConfig,
                        isHighlighted: $isHoverRow,
                        isActive: $isActiveExternalLink,
                    )
                    .foregroundStyle(.primary)
                    .opacity(isHoverRow ? 1.0 : 0.75)
                } else {
                    Text(title)
                        .foregroundStyle(.accent.mix(with: .primary, by: 0.5))
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .shadow(color: .accent, radius: isHoverRow ? 5 : 0)
                }

                PostInfo(
                    post: post,
                    hnURL: hnURL,
                    timestamp: timestamp,
                    openConfig: openConfig,
                    isActive: $isActiveHnLink,
                )
                .foregroundStyle(isHoverRow ? .accent.mix(with: .primary, by: 0.5) : .secondary)
            }
            .padding(.horizontal)
            .padding(.vertical, 4)
            .contentShape(.rect)
            .background {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(isHoverRow && !showTipRow ? .accent.opacity(0.1) : .clear)
                    .blur(radius: isHoverRow && !showTipRow ? 0.5 : 0)
            }
            .popover(isPresented: $showTipRow, arrowEdge: .leading) {
                VStack(alignment: .leading) {
                    if let title = post.title {
                        Text(title)
                            .font(.headline)
                            .fontDesign(.serif)
                            .shadow(color: .accent, radius: 5)

                        Divider()
                    }

                    HStack {
                        Text(post.type)

                        Divider()

                        Text("\(postTime)")
                    }
                    .font(.footnote.smallCaps())
                            .shadow(color: .accent, radius: 0)

                    if let extURL {
                        Divider()

                        let split = partition(
                            extURL
                                .standardized
                                .absoluteString
                                .trimmingPrefix(/https?:\/\/(?:www\.)?/)
                                .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
                        )
                        Text("􀉣 **\(split.domain)**\(split.path.isEmpty ? "" : "/" + split.path)")
                            .fontDesign(.monospaced)
                            .font(.subheadline)
                            .shadow(color: .accent, radius: 2)
                    }
                }
                .frame(maxWidth: 350, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
                .fontWidth(.standard)
                .padding()
            }
        }
        .padding(.horizontal)
        .animation(.default, value: isHoverRow)
        .onHover { hovering in
            isHoverRow = hovering

            if !hovering {
                showTipRow = false
                isActiveExternalLink = false
                isActiveHnLink = false
            }
        }
        .onLongPressGesture(
            minimumDuration: 0.3,
            perform: {
                isActiveExternalLink = false
                isActiveHnLink = false

                showTipRow = true
            },
        )
        .onTapGesture {
            isActiveExternalLink = false
            isActiveHnLink = false

            let flags = NSEvent.modifierFlags

            let cmd = flags.contains(.command)
            let opt = flags.contains(.option)

            switch (cmd, opt) {
                case (true, false):
                    if let extURL {
                        NSWorkspace.shared.open(extURL, configuration: openConfig)

                        isActiveExternalLink = true
                        isActiveHnLink = false
                    } else {
                        NSWorkspace.shared.open(hnURL, configuration: openConfig)

                        isActiveExternalLink = false
                        isActiveHnLink = true
                    }

                case (false, true):
                    NSWorkspace.shared.open(hnURL, configuration: openConfig)

                    isActiveHnLink = true

                case (true, true):
                    if let extURL {
                        NSWorkspace.shared.open(extURL, configuration: openConfig)

                        isActiveExternalLink = true
                    }

                    NSWorkspace.shared.open(hnURL, configuration: openConfig)

                    isActiveHnLink = true

                default:
                    break
            }
        }
        .onTapGesture(count: 2) {
            isActiveExternalLink = false
            isActiveHnLink = false

            if let extURL {
                NSWorkspace.shared.open(extURL, configuration: openConfig)

                isActiveExternalLink = true
                isActiveHnLink = false
            } else {
                NSWorkspace.shared.open(hnURL, configuration: openConfig)

                isActiveExternalLink = false
                isActiveHnLink = true
            }
        }
        .onTapGesture(count: 3) {
            isActiveExternalLink = false
            isActiveHnLink = false

            if let extURL {
                NSWorkspace.shared.open(extURL, configuration: openConfig)

                isActiveExternalLink = true
            }

            NSWorkspace.shared.open(hnURL, configuration: openConfig)

            isActiveHnLink = true
        }
    }
}

struct PostInfo: View {
    let post: StoryFetchResponse
    let hnURL: URL
    let timestamp: String
    let openConfig: NSWorkspace.OpenConfiguration
    @Binding var isActive: Bool

    @State private var isHover: Bool = false

    var body: some View {
        HStack {
            Button(
                action: { NSWorkspace.shared.open(hnURL, configuration: openConfig) },
                label: {
                    Text("􀆇 \(abbreviateNumber(post.score))")
                        .frame(minWidth: 50, alignment: .leading)

                    Text("􀌲 \(abbreviateNumber(post.comments))")
                        .frame(minWidth: 50, alignment: .leading)

                    if post.type != "story" {
                        Text("􀈕 \(post.type)")
                            .textCase(.uppercase)
                            .frame(alignment: .leading)
                    }
                }
            )
            .padding(.leading)
            .buttonStyle(.borderless)
            .focusable(false)
            .onHover { hovering in isHover = hovering}

            Spacer()

            Button(
                action: { NSWorkspace.shared.open(hnURL, configuration: openConfig) },
                label: {
                    Text(timestamp)
                        .font(.default.smallCaps())
                        .frame(alignment: .trailing)
                }
            )
            .buttonStyle(.borderless)
            .focusable(false)
            .onHover { hovering in isHover = hovering}
        }
        .fontWeight(.thin)
        .underline(isHover || isActive, color: .accent.mix(with: .primary, by: 0.5))
        .shadow(color: isHover || isActive ? .accent : .clear, radius: isHover || isActive ? 5 : 0)
    }

    private func abbreviateNumber(_ number: Int?) -> String {
        guard let number = number else {
            return "—"
        }

        return number.formatted(.number.notation(.compactName))
    }
}

func partition(
    _ string: String,
    by separator: String = "/",
) -> (domain: Substring, path: Substring) {
    precondition(!separator.isEmpty)

    guard let range = string.firstRange(of: separator) else {
        return (string[...], "")
    }

    return (
        string[..<range.lowerBound],
        string[range.upperBound...],
    )
}
