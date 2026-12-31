// SPDX-License-Identifier: GPL-3.0-or-later

import PhotosUI
import SwiftUI

enum AttachmentSource {
    case camera
    case photos
    case files
}

struct AttachButton: View {
    @Binding var attachments: [Attachment]
    // set to open one of the pickers, by this menu or from anywhere else.
    @Binding var source: AttachmentSource?
    let size: CGFloat

    @State private var photos: [PhotosPickerItem] = []
    @State private var isLoading = false
    @State private var problem = ""
    @State private var hasProblem = false

    var body: some View {
        Menu {
            if Camera.isAvailable {
                Button("Camera", systemImage: "camera") {
                    source = .camera
                }
            }
            Button("Photos", systemImage: "photo") {
                source = .photos
            }
            Button("Files", systemImage: "folder") {
                source = .files
            }
        } label: {
            Group {
                if isLoading {
                    ProgressView()
                } else {
                    Label("Attach", systemImage: "plus")
                        .labelStyle(.iconOnly)
                }
            }
            .frame(width: size, height: size)
            .contentShape(.circle)
        }
        .tint(.primary)
        .glassEffect(.regular.interactive(), in: .circle)
        .disabled(isLoading)
        .fullScreenCover(isPresented: $source.equals(.camera)) {
            Camera { jpeg in
                add {
                    attachments.append(try await Attachment.picture(jpeg, name: "Picture"))
                }
            }
            .ignoresSafeArea()
        }
        .photosPicker(isPresented: $source.equals(.photos), selection: $photos, matching: .images)
        .fileImporter(
            isPresented: $source.equals(.files), allowedContentTypes: [.item],
            allowsMultipleSelection: true
        ) { picked in
            add {
                for file in try picked.get() {
                    attachments.append(try await Attachment.load(file))
                }
            }
        }
        .onChange(of: photos) { _, picked in
            photos = []
            add {
                for photo in picked {
                    if let data = try await photo.loadTransferable(type: Data.self) {
                        attachments.append(try await Attachment.picture(data, name: "Photo"))
                    }
                }
            }
        }
        .alert("Couldn't attach that", isPresented: $hasProblem) {
        } message: {
            Text(problem)
        }
    }

    private func add(_ load: @escaping () async throws -> Void) {
        isLoading = true
        Task {
            do {
                try await load()
            } catch {
                problem = error.localizedDescription
                hasProblem = true
            }
            isLoading = false
        }
    }
}

extension Binding<AttachmentSource?> {
    fileprivate func equals(_ source: AttachmentSource) -> Binding<Bool> {
        Binding<Bool> {
            wrappedValue == source
        } set: { isPresented in
            if !isPresented, wrappedValue == source {
                wrappedValue = nil
            }
        }
    }
}

struct AttachmentChip: View {
    let attachment: Attachment
    var remove: (() -> Void)?

    var body: some View {
        HStack(spacing: 8) {
            if let image = attachment.picture.flatMap(UIImage.init) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 28, height: 28)
                    .clipShape(.rect(cornerRadius: 6))
            } else {
                Image(systemName: "doc.text")
                    .foregroundStyle(.secondary)
            }
            Text(attachment.name)
                .lineLimit(1)
                .truncationMode(.middle)
            if let remove {
                Button("Remove \(attachment.name)", systemImage: "xmark", action: remove)
                    .labelStyle(.iconOnly)
                    .foregroundStyle(.secondary)
            }
        }
        .font(.footnote)
        .padding(.horizontal, 10)
        .frame(height: 40)
        .frame(maxWidth: 200)
        .background(.fill.tertiary, in: .rect(cornerRadius: 12))
    }
}
