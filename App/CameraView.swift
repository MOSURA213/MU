import SwiftUI
import UIKit

/// A plain camera: take a photo, it goes to your library. No filters, no feed.
struct CameraView: View {
    @State private var showing = true
    @State private var saved = 0
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Screen(title: "Camera", trailing: saved > 0 ? "\(saved) saved" : nil) {
            Text("Photos go straight to your library.")
                .font(Face.text(17))
                .foregroundStyle(Ink.mute)
            Button { showing = true } label: {
                Text("Take a photo").font(Face.head(24))
                    .foregroundStyle(Ink.paper)
                    .frame(maxWidth: .infinity, minHeight: 60)
                    .background(Ink.ink)
            }
            .buttonStyle(.plain)
            Spacer()
        }
        .fullScreenCover(isPresented: $showing) {
            CameraPicker { image in
                UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
                saved += 1
            }
            .ignoresSafeArea()
        }
    }
}

struct CameraPicker: UIViewControllerRepresentable {
    let onPhoto: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = UIImagePickerController.isSourceTypeAvailable(.camera) ? .camera : .photoLibrary
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ controller: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPicker
        init(_ parent: CameraPicker) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if picker.sourceType == .camera, let image = info[.originalImage] as? UIImage {
                parent.onPhoto(image)
            }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}
