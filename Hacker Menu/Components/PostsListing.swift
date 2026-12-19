import SwiftUI

struct PostsListing: View {
    let posts: [StoryFetchResponse]

    private static let openConfig = {
        let conf = NSWorkspace.OpenConfiguration()
        conf.activates = false
        return conf
    }()

    private static let urlPrefixRegex = /https?:\/\/(?:www\.)?/
    private static let slash = CharacterSet(charactersIn: "/")

    private static let dateTimeFormatter = RelativeDateTimeFormatter()

    var body: some View {
        ForEach(posts) { post in
            let postTime = Date(timeIntervalSince1970: TimeInterval(post.time))

            PostRow(
                post: post,
                postTime: postTime,
                timestamp: PostsListing.dateTimeFormatter.localizedString(for: postTime, relativeTo: .now),
                openConfig: PostsListing.openConfig,
                urlPrefixRegex: PostsListing.urlPrefixRegex,
                slash: PostsListing.slash,
            )
            .onHover { hovering in
                if hovering {
                    NSApp.activate()
                }
            }
        }
    }
}

struct PostRow: View {
    let post: StoryFetchResponse
    let postTime: Date
    let timestamp: String
    let openConfig: NSWorkspace.OpenConfiguration
    let urlPrefixRegex: Regex<Substring>
    let slash: CharacterSet

    @State private var isHoverRow: Bool = false
    @State private var showTipRow: Bool = false
    @State private var isHoverExtLink: Bool = false
    @State private var isActiveExternalLink: Bool = false
    @State private var isActiveHnLink: Bool = false

    var body: some View {
        let extURL: URL? = if let url = post.url, let extURL = URL(string: url) { extURL } else { nil }
        let hnURL = URL(string: "https://news.ycombinator.com/item?id=\(post.id)")!

        VStack {
            HStack {
                TwinLink(extURL: extURL, hnURL: hnURL, openConfig: openConfig)
                    .padding(.leading, 2)
                    .blur(radius: isHoverRow ? 0 : 0.5)
                    .shadow(color: isHoverRow ? .accent.mix(with: .primary, by: 0.5) : .clear, radius: isHoverRow ? 1 : 0)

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
                .onHover { hovering in
                    if !hovering {
                        showTipRow = false
                    }
                }
            }
            .popover(isPresented: $showTipRow, arrowEdge: .leading) {
                VStack(alignment: .leading) {
                    if let title = post.title {
                        Text(title)
                            .font(.headline)
                            .fontDesign(.serif)
                            .shadow(color: .primary, radius: 0)

                        Divider()
                    }

                    HStack {
                        Text(post.type)

                        Divider()

                        Text("\(postTime)")
                    }
                    .font(.footnote.smallCaps())

                    if let extURL {
                        Divider()

                        let split = partition(extURL.standardized.absoluteString.trimmingPrefix(urlPrefixRegex).trimmingCharacters(in: slash))
                        Text("􀉣 **\(split.domain)**\(split.path.isEmpty ? "" : "/" + split.path)")
                            .fontDesign(.monospaced)
                            .font(.subheadline)
                            .shadow(color: .accent, radius: 0)
                    }
                }
                .frame(maxWidth: 350, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
                .fontWidth(.standard)
                .padding()
            }

            Spacer()
        }
        .contentShape(.rect)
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
            perform: { showTipRow = true },
        )
        .onTapGesture(count: 2) {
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
            if let extURL {
                NSWorkspace.shared.open(extURL, configuration: openConfig)

                isActiveExternalLink = true
            }

            NSWorkspace.shared.open(hnURL, configuration: openConfig)

            isActiveHnLink = true
        }
    }
}

struct TwinLink: View {
    let extURL: URL?
    let hnURL: URL
    let openConfig: NSWorkspace.OpenConfiguration

    @State private var isHovering: Bool = false

    var body: some View {
        Button {
            NSWorkspace.shared.open(hnURL, configuration: openConfig)

            if let extURL {
                NSWorkspace.shared.open(extURL, configuration: openConfig)
            }
        } label: {
            Text("􂪕")
                .font(.footnote)
                .shadow(color: isHovering ? .accent.mix(with: .primary,by: 0.5) : .accent, radius: isHovering ? 5 : 0)
                .frame(maxHeight: .infinity)
        }
        .buttonStyle(.glass)
        .focusable(false)
        .onHover { hovering in isHovering = hovering }
        .foregroundStyle(isHovering ? .accent.mix(with: .primary, by: 0.5) : .secondary.opacity(0.5))
        .contentShape(.circle)
        .clipShape(.circle)
        .clipped(antialiased: true)
        .animation(.default, value: isHovering)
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
        .underline(isHover || isActive)
        .shadow(color: isHover || isActive ? .accent : .clear, radius: isHover || isActive ? 5 : 0)
        .animation(.default, value: isHover || isActive)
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
        string[range.upperBound...]
    )
}
