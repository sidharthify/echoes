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
                        .accessibilityLabel(attachment.name)
                } else {
                    AttachmentChip(attachment: attachment)
                }
            }
            if !message.text.isEmpty {
                Text(message.text)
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

struct ReplyView: View {
    let saved: Message
    // only there while the reply is coming in. reading it here and not in the chat means a new
    // word redraws this view and nothing else.
    let live: Reply?
    // takes another model to try, if any. nil while a reply is coming in.
    let retry: ((Model.ID?) -> Void)?

    var body: some View {
        let message = live?.message ?? saved
        let phase = live?.phase
        VStack(alignment: .leading, spacing: 12) {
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
                }
                .font(.subheadline)
            }
            MarkdownText(text: message.text, isGrowing: phase == .writing)
            if let problem = message.problem {
                Text(problem)
                    .font(.subheadline)
                    .foregroundStyle(.red)
            }
            if phase == nil {
                ReplyActions(message: message, retry: retry)
            }
        }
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
            "Reading, \(progress.formatted(.percent.precision(.fractionLength(0))))"
        case .lookingUp(.search): "Searching the web"
        case .lookingUp(.page): "Reading the page"
        case .thinking, .writing: nil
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

    var body: some View {
        DisclosureGroup {
            Text(message.thinking.trimmingCharacters(in: .whitespacesAndNewlines))
                .foregroundStyle(.secondary)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 8)
        } label: {
            HStack(spacing: 8) {
                if isLive {
                    EchoPulse()
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                    if isLive {
                        // cut off at the front, so the newest words are the ones that show.
                        Text(message.thinking.suffix(160).replacing("\n", with: " "))
                            .font(.footnote)
                            .foregroundStyle(.tertiary)
                            .lineLimit(1)
                            .truncationMode(.head)
                    }
                }
            }
        }
        .font(.subheadline)
        .tint(.secondary)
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
    let retry: ((Model.ID?) -> Void)?

    @Environment(Connection.self) private var connection
    @State private var isSelecting = false

    var body: some View {
        HStack(spacing: 0) {
            Group {
                if !message.text.isEmpty {
                    CopyButton(text: message.text)
                }
                if let retry {
                    Button("Try again", systemImage: "arrow.clockwise") {
                        retry(nil)
                    }
                }
                Menu("More", systemImage: "ellipsis") {
                    Section(details) {
                        if !message.text.isEmpty {
                            Button("Select text", systemImage: "text.cursor") {
                                isSelecting = true
                            }
                            ShareLink(item: message.text)
                        }
                        if let retry {
                            Menu("Try again with", systemImage: "arrow.trianglehead.swap") {
                                ForEach(connection.models) { model in
                                    Button(model.id) {
                                        retry(model.id)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .frame(width: 44, height: 44)
            .contentShape(.rect)

            Spacer()
            Text(credit)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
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
    private var credit: String {
        let speed = message.speed.map {
            "\($0.formatted(.number.precision(.fractionLength(0)))) tokens/s"
        }
        return [message.model, speed].compactMap(\.self).joined(separator: ", ")
    }

    private var details: String {
        guard let used = message.tokens else {
            return ""
        }
        guard let context = connection.current?.meta?.context, message.model == connection.model
        else {
            return "\(used.formatted()) tokens in use"
        }
        return "\(used.formatted()) of \(context.formatted()) tokens in use"
    }
}
