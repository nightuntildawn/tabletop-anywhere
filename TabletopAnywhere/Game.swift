import Foundation
import UIKit

// MARK: - Piece Type Enum
enum PieceType: String, Codable {
    case regular
    case card
    case dice
}

// MARK: - Game Model
struct Game: Codable, Identifiable {
    let id: UUID
    var name: String
    var pieces: [GamePiece]
    var createdAt: Date
    
    init(name: String, pieces: [GamePiece] = []) {
        self.id = UUID()
        self.name = name
        self.pieces = pieces
        self.createdAt = Date()
    }
}

// MARK: - Game Piece Model
struct GamePiece: Codable, Identifiable, Equatable {
    let id: UUID
    var imageData: Data
    var name: String
    var positionX: Double
    var positionY: Double
    let originalPositionX: Double // Store original position for reset
    let originalPositionY: Double
    var scale: Double
    var rotation: Double // In degrees
    var isLocked: Bool
    var zIndex: Int // For layering (send to back/front)
    
    // New properties for Cards and Dice
    var type: PieceType
    var backImageData: Data? // For cards: back side image
    var isShowingFront: Bool // For cards: current side
    var diceSides: Int? // For dice: number of sides
    
    static func == (lhs: GamePiece, rhs: GamePiece) -> Bool {
        lhs.id == rhs.id &&
        lhs.positionX == rhs.positionX &&
        lhs.positionY == rhs.positionY &&
        lhs.scale == rhs.scale &&
        lhs.rotation == rhs.rotation &&
        lhs.isLocked == rhs.isLocked &&
        lhs.zIndex == rhs.zIndex &&
        lhs.isShowingFront == rhs.isShowingFront
    }
    
    init(imageData: Data, name: String = "Piece", position: CGPoint = CGPoint(x: 100, y: 100), scale: Double = 1.0, rotation: Double = 0.0, isLocked: Bool = false, zIndex: Int = 0, type: PieceType = .regular, backImageData: Data? = nil, diceSides: Int? = nil) {
        self.id = UUID()
        self.imageData = imageData
        self.name = name
        self.positionX = position.x
        self.positionY = position.y
        self.originalPositionX = position.x
        self.originalPositionY = position.y
        self.scale = scale
        self.rotation = rotation
        self.isLocked = isLocked
        self.zIndex = zIndex
        self.type = type
        self.backImageData = backImageData
        self.isShowingFront = false // Cards default to showing back side
        self.diceSides = diceSides
    }
    
    var position: CGPoint {
        get { CGPoint(x: positionX, y: positionY) }
        set { 
            positionX = newValue.x
            positionY = newValue.y
        }
    }
    
    var image: UIImage? {
        // For cards, return the appropriate side based on isShowingFront
        if type == .card {
            if isShowingFront, let backData = backImageData {
                return UIImage(data: backData)
            } else {
                return UIImage(data: imageData)
            }
        }
        return UIImage(data: imageData)
    }
}
