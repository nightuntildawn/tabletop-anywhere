import Foundation
import UIKit
import Vision
import CoreImage

// MARK: - Image Processor
class ImageProcessor: ObservableObject {
    
    func processImage(_ image: UIImage, completion: @escaping (UIImage?) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async {
            // Optimize: Downscale very large images before processing
            let maxDimension: CGFloat = 2048
            let processImage: UIImage
            
            if image.size.width > maxDimension || image.size.height > maxDimension {
                let scale = min(maxDimension / image.size.width, maxDimension / image.size.height)
                let newSize = CGSize(width: image.size.width * scale, height: image.size.height * scale)
                
                UIGraphicsBeginImageContextWithOptions(newSize, false, 1.0)
                image.draw(in: CGRect(origin: .zero, size: newSize))
                processImage = UIGraphicsGetImageFromCurrentImageContext() ?? image
                UIGraphicsEndImageContext()
            } else {
                processImage = image
            }
            
            // Try to remove background using Vision framework
            if let processedImage = self.removeBackground(from: processImage) {
                DispatchQueue.main.async {
                    completion(processedImage)
                }
            } else {
                // Fallback to simple crop if background removal fails
                let fallbackImage = self.simpleCropAndProcess(processImage)
                DispatchQueue.main.async {
                    completion(fallbackImage)
                }
            }
        }
    }
    
    private func removeBackground(from image: UIImage) -> UIImage? {
        guard let inputImage = CIImage(image: image) else { return nil }
        
        // Create a request to perform subject segmentation
        let request = VNGenerateForegroundInstanceMaskRequest()
        
        let handler = VNImageRequestHandler(ciImage: inputImage, options: [:])
        
        do {
            try handler.perform([request])
            
            guard let result = request.results?.first else {
                print("No subject detected in image")
                return nil
            }
            
            // Get the mask for the detected subject
            let mask = try result.generateScaledMaskForImage(forInstances: result.allInstances, from: handler)
            
            // Apply the mask to isolate the subject
            return applyMask(mask, to: inputImage)
            
        } catch {
            print("Failed to perform subject segmentation: \(error)")
            return nil
        }
    }
    
    private func applyMask(_ mask: CVPixelBuffer, to image: CIImage) -> UIImage? {
        let maskImage = CIImage(cvPixelBuffer: mask)
        
        // Scale mask to match image size
        let scaleX = image.extent.width / maskImage.extent.width
        let scaleY = image.extent.height / maskImage.extent.height
        let scaledMask = maskImage.transformed(by: CGAffineTransform(scaleX: scaleX, y: scaleY))
        
        // Create a blend filter to apply the mask
        guard let blendFilter = CIFilter(name: "CIBlendWithMask") else { return nil }
        blendFilter.setValue(image, forKey: kCIInputImageKey)
        blendFilter.setValue(CIImage(color: .clear).cropped(to: image.extent), forKey: kCIInputBackgroundImageKey)
        blendFilter.setValue(scaledMask, forKey: kCIInputMaskImageKey)
        
        guard let outputImage = blendFilter.outputImage else { return nil }
        
        // Crop to the actual subject bounds
        let croppedImage = cropToContent(outputImage)
        
        // Convert to UIImage
        let context = CIContext()
        guard let cgImage = context.createCGImage(croppedImage, from: croppedImage.extent) else { return nil }
        
        return UIImage(cgImage: cgImage)
    }
    
    private func cropToContent(_ image: CIImage) -> CIImage {
        // Find the bounding box of non-transparent pixels
        let extent = image.extent
        
        // For now, return the full image
        // In a more advanced version, we could detect the actual content bounds
        return image
    }
    
    private func simpleCropAndProcess(_ image: UIImage) -> UIImage? {
        // Fallback: Simple center crop
        let size = min(image.size.width, image.size.height)
        let x = (image.size.width - size) / 2
        let y = (image.size.height - size) / 2
        
        let cropRect = CGRect(x: x, y: y, width: size, height: size)
        
        guard let cgImage = image.cgImage?.cropping(to: cropRect) else { return nil }
        
        return UIImage(cgImage: cgImage)
    }
}
