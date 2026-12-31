// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI

// SwiftUI has no camera of its own.
struct Camera: UIViewControllerRepresentable {
    let taken: (Data) -> Void

    @Environment(\.dismiss) private var dismiss

    static var isAvailable: Bool {
        UIImagePickerController.isSourceTypeAvailable(.camera)
    }

    func makeCoordinator() -> Coordinator {
        Coordinator { image in
            if let jpeg = image?.jpegData(compressionQuality: 0.9) {
                taken(jpeg)
            }
            dismiss()
        }
    }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let controller = UIImagePickerController()
        controller.sourceType = .camera
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ controller: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UIImagePickerControllerDelegate,
        UINavigationControllerDelegate
    {
        private let finished: (UIImage?) -> Void

        init(finished: @escaping (UIImage?) -> Void) {
            self.finished = finished
        }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            finished(info[.originalImage] as? UIImage)
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            finished(nil)
        }
    }
}
