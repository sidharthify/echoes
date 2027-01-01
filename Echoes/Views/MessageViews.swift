// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI

struct UserMessage: View {
    let message: Message
    let edit: (Message) -> Void

    var body: some View {
        VStack(alignment: .trailing, spacing: 8) {
            ForEach(message.attachments ?? []) { attachment in
                if let image = attachment.picture.flatMap(UIImage.init) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: 220, maxHeight: 220)
                        .clipShape(.rect(cornerRadius: 20))
                        // keeps a white picture from melting into a white chat.
                        .overlay {
                            RoundedRectangle(cornerRadius: 20)
                                .strokeBorder(.primary.opacity(0.1))
                        }
                        .accessibilityLabel(attachment.name)
                } else {
                    AttachmentChip(attachment: attachment)
                }
            }
            if !message.text.isEmpty {
                LongText(text: message.text)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(.fill.secondary, in: .rect(cornerRadius: 20))
                    .contentShape(.contextMenuPreview, .rect(cornerRadius: 20))
                    .contextMenu {
                        Button("Copy", systemImage: "doc.on.doc") {
                            UIPasteboard.general.string = message.text
                        }
                        Button("Edit", systemImage: "pencil") {
                            edit(message)
                        }
                    }
            }
        }
        .padding(.leading, 48)
        .frame(maxWidth: .infinity, alignment: .trailing)
    }
}

// a pasted log shouldn't take ten screens to scroll past.
private struct LongText: View {
    let text: String

    @State private var showsAll = false

    private var isLong: Bool {
        text.count > 800 || text.count(where: \.isNewline) > 14
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(text)
                .lineLimit(isLong && !showsAll ? 12 : nil)
            if isLong {
                Button(showsAll ? "Show less" : "Show all") {
                    withAnimation(.snappy(duration: 0.25)) {
                        showsAll.toggle()
                    }
                }
                .font(.subheadline)
            }
        }
    }
}

struct ReplyView: View {
    let saved: Message
    // only there while the reply is coming in. reading it here and not in the chat means a new
    // word redraws this view and nothing else.
    let live: Reply?
    let versions: VersionPicker?
    // the chat can't change while a reply is coming in, whichever one it is.
    let isBusy: Bool
    // takes another model to try, if any.
    let retry: (Model.ID?) -> Void

    var body: some View {
        let message = live?.message ?? saved
        let phase = live?.phase
        VStack(alignment: .leading, spacing: 14) {
            if !message.thinking.isEmpty {
                Thinking(message: message, isLive: phase == .thinking)
            }
            ForEach(Array((message.steps ?? []).enumerated()), id: \.offset) { _, step in
                StepView(step: step)
            }
            if let wait = phase?.wait {
                HStack(spacing: 8) {
                    EchoPulse()
                    Text(wait)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                .font(.subheadline)
                // leaves at once, or it shows through the thoughts that take its place.
                .transition(.asymmetric(insertion: .opacity, removal: .identity))
            }
            MarkdownText(text: message.text, isGrowing: phase == .writing)
            if let problem = message.problem {
                Text(problem)
                    .font(.subheadline)
                    .foregroundStyle(.red)
            }
            if phase == nil {
                ReplyActions(message: message, versions: versions, isBusy: isBusy, retry: retry)
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.2), value: phase?.wait)
        .animation(.easeOut(duration: 0.2), value: phase == nil)
    }
}

extension Reply.Phase {
    // what the user is waiting for, until the reply itself says something.
    fileprivate var wait: String? {
        switch self {
        case .sending: "Sending"
        case .queued: "Waiting for another reply to finish"
        case .loading: "Loading the model"
        case .reading(let progress):
            progress.map { "Reading, \($0.formatted(.percent.precision(.fractionLength(0))))" }
                ?? "Reading"
        case .lookingUp(.search): "Searching the web"
        case .lookingUp(.page): "Reading the page"
        case .thinking, .writing: nil
        }
    }
}

// the standard one puts a loud arrow at the far edge, away from the words it belongs to.
private struct QuietDisclosure: DisclosureGroupStyle {
    func makeBody(configuration: Configuration) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(.snappy(duration: 0.25)) {
                    configuration.isExpanded.toggle()
                }
            } label: {
                HStack(spacing: 6) {
                    configuration.label
                    Image(systemName: "chevron.right")
                        .font(.caption2.weight(.semibold))
                        .rotationEffect(.degrees(configuration.isExpanded ? 90 : 0))
                }
                .foregroundStyle(.secondary)
                .frame(minHeight: 32)
                .contentShape(.rect)
            }
            // the other styles mix in the accent color, which is hard to read this faint.
            .buttonStyle(.plain)
            if configuration.isExpanded {
                configuration.content
                    .transition(.opacity)
            }
        }
    }
}

private struct StepView: View {
    let step: Step

    var body: some View {
        Group {
            switch step {
            case .search(let query):
                Label("Searched for \(query)", systemImage: "magnifyingglass")
            case .page(let url):
                Link(destination: url) {
                    Label("Read \(url.host() ?? url.absoluteString)", systemImage: "globe")
                }
            }
        }
        .font(.subheadline)
        .foregroundStyle(.secondary)
    }
}

private struct Thinking: View {
    let message: Message
    let isLive: Bool

    @State private var isExpanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            DisclosureGroup(isExpanded: $isExpanded) {
                Text(message.thinking.trimmingCharacters(in: .whitespacesAndNewlines))
                    .lineSpacing(3)
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 4)
            } label: {
                if isLive {
                    EchoPulse()
                }
                Text(title)
            }
            .font(.subheadline)
            .disclosureGroupStyle(QuietDisclosure())

            if isLive, !isExpanded {
                // cut off at the front, so the newest words are the ones that show.
                Text(message.thinking.suffix(160).replacing("\n", with: " "))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.head)
                    .accessibilityHidden(true)
            }
        }
    }

    private var title: String {
        guard let time = message.thinkingTime else {
            return "Thinking"
        }
        let duration = Duration.seconds(max(1, time))
        return "Thought for \(duration.formatted(.units(allowed: [.minutes, .seconds])))"
    }
}

private struct ReplyActions: View {
    let message: Message
    let versions: VersionPicker?
    let isBusy: Bool
    let retry: (Model.ID?) -> Void

    @Environment(Connection.self) private var connection
    @State private var isSelecting = false

    var body: some View {
        HStack(spacing: 0) {
            Group {
                if !message.text.isEmpty {
                    CopyButton(text: message.text)
                }
                Button("Try again", systemImage: "arrow.clockwise") {
                    retry(nil)
                }
                .disabled(isBusy)
                Menu("More", systemImage: "ellipsis") {
                    Section(details) {
                        if !message.text.isEmpty {
                            Button("Select text", systemImage: "text.cursor") {
                                isSelecting = true
                            }
                            ShareLink(item: message.text)
                        }
                        Menu("Try again with", systemImage: "arrow.trianglehead.swap") {
                            ForEach(connection.models) { model in
                                Button(model.id) {
                                    retry(model.id)
                                }
                            }
                        }
                        .disabled(isBusy)
                    }
                }
            }
            .frame(width: 44, height: 44)
            .contentShape(.rect)

            versions
                .disabled(isBusy)
            Spacer()
            ViewThatFits {
                Text(credit.joined(separator: ", "))
                Text(credit.first ?? "")
                Text(verbatim: "")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            .lineLimit(1)
        }
        .labelStyle(.iconOnly)
        .font(.subheadline)
        .tint(.secondary)
        // lines the first icon up with the text above it.
        .padding(.leading, -12)
        .sheet(isPresented: $isSelecting) {
            TextSelection(text: message.text)
        }
    }

    // chats can mix models, so every reply says who wrote it.
    private var credit: [String] {
        let speed = message.speed.map {
            "\($0.formatted(.number.precision(.fractionLength(0)))) tokens/s"
        }
        return [message.model, speed].compactMap(\.self)
    }

    private var details: String {
        guard let used = message.tokens else {
            return ""
        }
        guard let context = connection.current?.meta?.context, message.model == connection.model
        else {
            return "\(used.formatted()) tokens"
        }
        return "\(used.formatted()) of \(context.formatted()) tokens"
    }
}
