import Foundation
import UIKit

// MARK: - Game Manager
class GameManager: ObservableObject {
    @Published var games: [Game] = []
    private let userDefaults = UserDefaults.standard
    private let gamesKey = "SavedGames"
    private var saveWorkItem: DispatchWorkItem?
    
    init() {
        print("GameManager: Initializing...")
        loadGames()
        print("GameManager: Initialized with \(games.count) games")
    }
    
    func addGame(_ game: Game) {
        games.append(game)
        debouncedSave()
        print("GameManager: Added game, total: \(games.count)")
    }
    
    func updateGame(_ game: Game) {
        if let index = games.firstIndex(where: { $0.id == game.id }) {
            games[index] = game
            debouncedSave()
            print("GameManager: Updated game")
        }
    }
    
    func deleteGame(_ game: Game) {
        games.removeAll { $0.id == game.id }
        saveGames() // Save immediately for deletions
        print("GameManager: Deleted game, total: \(games.count)")
    }
    
    // Performance optimization: Debounce save operations to avoid excessive disk writes
    private func debouncedSave() {
        saveWorkItem?.cancel()
        let workItem = DispatchWorkItem { [weak self] in
            self?.saveGames()
        }
        saveWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: workItem)
    }
    
    private func saveGames() {
        do {
            let encoder = JSONEncoder()
            let data = try encoder.encode(games)
            userDefaults.set(data, forKey: gamesKey)
            // Force immediate synchronization to disk
            userDefaults.synchronize()
            print("GameManager: Saved \(games.count) games - synchronized to disk")
        } catch {
            print("GameManager: Failed to save games: \(error)")
        }
    }
    
    private func loadGames() {
        guard let data = userDefaults.data(forKey: gamesKey) else { 
            print("GameManager: No saved games found")
            return 
        }
        
        do {
            games = try JSONDecoder().decode([Game].self, from: data)
            print("GameManager: Successfully loaded \(games.count) games")
        } catch {
            print("GameManager: Failed to load games: \(error)")
            games = []
        }
    }
}
