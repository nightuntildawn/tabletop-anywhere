import SwiftUI
import AVFoundation
import UIKit

enum CaptureMode {
    case regular
    case card
    case dice
}

struct CameraView: View {
    @Environment(\.presentationMode) var presentationMode
    @StateObject private var imageProcessor = ImageProcessor()
    @State private var capturedImages: [UIImage] = []
    @State private var processedPieces: [GamePiece] = []
    @State private var showingImagePicker = false
    @State private var showingPreview = false
    @State private var currentImage: UIImage?
    @State private var currentProcessedImage: UIImage?
    @State private var isProcessing = false
    @State private var captureMode: CaptureMode?
    
    // Card-specific state
    @State private var cardBackImage: UIImage?
    @State private var cardFrontImage: UIImage?
    @State private var isCapturingCardBack = false
    
    // Dice-specific state
    @State private var showingDiceSidesInput = false
    @State private var diceSidesInput = "6"
    
    let onComplete: ([GamePiece]) -> Void
    
    var headerText: String {
        if isCapturingCardBack {
            return "Take a photo of the BACK side of the card"
        } else if captureMode == .card && cardBackImage != nil {
            return "Now take a photo of the FRONT side"
        } else if captureMode == .dice {
            return "Take a photo of the dice"
        } else {
            return "Choose what type of piece to scan"
        }
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                // Header
                Text("Scan Game Pieces")
                    .font(.title)
                    .fontWeight(.bold)
                    .padding(.top)
                
                Text(headerText)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                
                Spacer()
                
                // Processing indicator
                if isProcessing {
                    VStack {
                        ProgressView()
                            .scaleEffect(1.5)
                        Text("Processing image...")
                            .font(.headline)
                            .padding(.top)
                    }
                    .frame(width: 200, height: 200)
                } else {
                    // Three camera buttons
                    VStack(spacing: 15) {
                        // Regular piece button
                        Button(action: {
                            captureMode = .regular
                            showingImagePicker = true
                        }) {
                            HStack {
                                Image(systemName: "camera.fill")
                                    .font(.system(size: 24))
                                Text("Take Photo")
                                    .font(.headline)
                            }
                            .frame(maxWidth: 280)
                            .padding()
                            .foregroundColor(.white)
                            .background(Color.blue)
                            .cornerRadius(15)
                            .shadow(radius: 5)
                        }
                        
                        // Card button
                        Button(action: {
                            captureMode = .card
                            isCapturingCardBack = true
                            showingImagePicker = true
                        }) {
                            HStack {
                                Image(systemName: "rectangle.on.rectangle")
                                    .font(.system(size: 24))
                                Text("Take Photo (Card)")
                                    .font(.headline)
                            }
                            .frame(maxWidth: 280)
                            .padding()
                            .foregroundColor(.white)
                            .background(Color.purple)
                            .cornerRadius(15)
                            .shadow(radius: 5)
                        }
                        
                        // Dice button
                        Button(action: {
                            captureMode = .dice
                            showingImagePicker = true
                        }) {
                            HStack {
                                Image(systemName: "die.face.5")
                                    .font(.system(size: 24))
                                Text("Take Photo (Dice)")
                                    .font(.headline)
                            }
                            .frame(maxWidth: 280)
                            .padding()
                            .foregroundColor(.white)
                            .background(Color.green)
                            .cornerRadius(15)
                            .shadow(radius: 5)
                        }
                    }
                }
                
                Spacer()
                
                // Scanned pieces count
                if !processedPieces.isEmpty {
                    Text("\(processedPieces.count) piece\(processedPieces.count == 1 ? "" : "s") scanned")
                        .font(.headline)
                        .foregroundColor(.green)
                }
                
                // Action buttons
                HStack(spacing: 20) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                    .foregroundColor(.red)
                    
                    if !processedPieces.isEmpty {
                        Button("Done") {
                            onComplete(processedPieces)
                            presentationMode.wrappedValue.dismiss()
                        }
                        .foregroundColor(.green)
                        .fontWeight(.bold)
                    }
                }
                .padding(.bottom)
            }
            .navigationBarHidden(true)
        }
        .sheet(isPresented: $showingImagePicker, onDismiss: {
            // Process image after camera sheet is dismissed
            if let image = currentImage {
                isProcessing = true
                imageProcessor.processImage(image) { processedImage in
                    currentProcessedImage = processedImage
                    isProcessing = false
                    // Small delay to ensure smooth transition
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                        showingPreview = true
                    }
                }
            }
        }) {
            ImagePicker { image in
                currentImage = image
            }
        }
        .sheet(isPresented: $showingPreview) {
            if let image = currentImage, let processedImage = currentProcessedImage {
                ImagePreviewView(
                    originalImage: image,
                    processedImage: processedImage,
                    onContinue: {
                        handleImageContinue(processedImage)
                    },
                    onRetake: {
                        showingPreview = false
                        currentImage = nil
                        currentProcessedImage = nil
                        showingImagePicker = true
                    }
                )
            }
        }
        .alert("Dice Sides", isPresented: $showingDiceSidesInput) {
            TextField("Number of sides", text: $diceSidesInput)
                .keyboardType(.numberPad)
            Button("Cancel", role: .cancel) {
                currentImage = nil
                currentProcessedImage = nil
            }
            Button("OK") {
                if let processedImage = currentProcessedImage {
                    addDicePiece(processedImage, sides: Int(diceSidesInput) ?? 6)
                }
            }
        } message: {
            Text("How many sides does this dice have?")
        }
    }
    
    private func handleImageContinue(_ processedImage: UIImage) {
        guard let mode = captureMode else { return }
        
        switch mode {
        case .regular:
            addRegularPiece(processedImage)
            showingPreview = false
            
        case .card:
            if isCapturingCardBack {
                // Save back side and prompt for front
                cardBackImage = processedImage
                isCapturingCardBack = false
                showingPreview = false
                currentImage = nil
                currentProcessedImage = nil
                // Automatically open camera for front side
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    showingImagePicker = true
                }
            } else {
                // Save front side and create card piece
                cardFrontImage = processedImage
                if let backImage = cardBackImage {
                    addCardPiece(backImage: backImage, frontImage: processedImage)
                }
                // Reset card state
                cardBackImage = nil
                cardFrontImage = nil
                showingPreview = false
            }
            
        case .dice:
            // Show dice sides input
            showingPreview = false
            showingDiceSidesInput = true
        }
    }
    
    private func addRegularPiece(_ image: UIImage) {
        guard let imageData = image.pngData() else { return }
        
        let offsetX = Double(processedPieces.count % 5) * 120.0 - 240.0
        let offsetY = Double(processedPieces.count / 5) * 120.0 - 240.0
        
        let piece = GamePiece(
            imageData: imageData,
            name: "Piece \(processedPieces.count + 1)",
            position: CGPoint(x: 2000 + offsetX, y: 2000 + offsetY),
            type: .regular
        )
        
        processedPieces.append(piece)
    }
    
    private func addCardPiece(backImage: UIImage, frontImage: UIImage) {
        guard let backData = backImage.pngData(),
              let frontData = frontImage.pngData() else { return }
        
        let offsetX = Double(processedPieces.count % 5) * 120.0 - 240.0
        let offsetY = Double(processedPieces.count / 5) * 120.0 - 240.0
        
        let piece = GamePiece(
            imageData: backData,
            name: "Card \(processedPieces.count + 1)",
            position: CGPoint(x: 2000 + offsetX, y: 2000 + offsetY),
            type: .card,
            backImageData: frontData
        )
        
        processedPieces.append(piece)
    }
    
    private func addDicePiece(_ image: UIImage, sides: Int) {
        guard let imageData = image.pngData() else { return }
        
        let offsetX = Double(processedPieces.count % 5) * 120.0 - 240.0
        let offsetY = Double(processedPieces.count / 5) * 120.0 - 240.0
        
        let piece = GamePiece(
            imageData: imageData,
            name: "Dice \(processedPieces.count + 1)",
            position: CGPoint(x: 2000 + offsetX, y: 2000 + offsetY),
            type: .dice,
            diceSides: sides
        )
        
        processedPieces.append(piece)
    }
}

// MARK: - Image Picker
struct ImagePicker: UIViewControllerRepresentable {
    let onImagePicked: (UIImage) -> Void
    @Environment(\.presentationMode) var presentationMode
    
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        picker.sourceType = .camera
        picker.allowsEditing = false
        return picker
    }
    
    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: ImagePicker
        
        init(_ parent: ImagePicker) {
            self.parent = parent
        }
        
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            if let image = info[.originalImage] as? UIImage {
                parent.onImagePicked(image)
            }
            parent.presentationMode.wrappedValue.dismiss()
        }
        
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.presentationMode.wrappedValue.dismiss()
        }
    }
}

// MARK: - Image Preview
struct ImagePreviewView: View {
    let originalImage: UIImage
    let processedImage: UIImage
    let onContinue: () -> Void
    let onRetake: () -> Void
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                Text("Preview Processed Image")
                    .font(.title2)
                    .fontWeight(.bold)
                    .padding(.top)
                
                ScrollView {
                    VStack(spacing: 20) {
                        VStack {
                            Text("Original")
                                .font(.headline)
                            Image(uiImage: originalImage)
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(maxHeight: 200)
                                .cornerRadius(10)
                        }
                        
                        VStack {
                            Text("Processed")
                                .font(.headline)
                            Image(uiImage: processedImage)
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(maxHeight: 200)
                                .cornerRadius(10)
                        }
                    }
                    .padding()
                }
                
                HStack(spacing: 20) {
                    Button("Retake") {
                        onRetake()
                    }
                    .foregroundColor(.red)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.red.opacity(0.1))
                    .cornerRadius(10)
                    
                    Button("Continue") {
                        onContinue()
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.green)
                    .cornerRadius(10)
                }
                .padding(.horizontal)
                .padding(.bottom)
            }
            .navigationBarHidden(true)
        }
    }
}

#Preview {
    CameraView { _ in }
}
