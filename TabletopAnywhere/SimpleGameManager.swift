import Foundation
import UIKit

// MARK: - Simple Test Game Manager
class SimpleGameManager: ObservableObject {
    @Published var gameCount: Int = 0
    
    init() {
        print("SimpleGameManager: Initializing...")
        gameCount = 0
        print("SimpleGameManager: Initialized with gameCount: \(gameCount)")
    }
    
    func addGame() {
        gameCount += 1
        print("SimpleGameManager: Added game, total: \(gameCount)")
    }
}
