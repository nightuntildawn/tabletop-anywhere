import SwiftUI

struct MainMenuView: View {
    @EnvironmentObject var gameManager: GameManager
    @State private var showingCamera = false
    @State private var renamingGame: Game?
    @State private var gameToDelete: Game?
    @State private var newGameName = ""
    @State private var showingRenameAlert = false
    @State private var showingDeleteConfirmation = false
    
    private let columns = [
        GridItem(.flexible()),
        GridItem(.flexible())
    ]
    
    var body: some View {
        NavigationView {
            VStack(spacing: 30) {
                // Title
                Text("Tabletop Anywhere!")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)
                    .padding(.top, 20)
                
                Spacer()
                
                // Game buttons grid
                LazyVGrid(columns: columns, spacing: 20) {
                    // Create New button
                    Button(action: {
                        showingCamera = true
                    }) {
                        VStack(spacing: 8) {
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 40))
                                .foregroundColor(.white)
                            Text("Create New")
                                .font(.headline)
                                .foregroundColor(.white)
                        }
                        .frame(width: 150, height: 150)
                        .background(Color.blue)
                        .cornerRadius(15)
                        .shadow(radius: 5)
                    }
                    
                    // Existing game buttons
                    ForEach(gameManager.games) { game in
                        GameBlockView(
                            game: game,
                            onRename: {
                                renamingGame = game
                                newGameName = game.name
                                showingRenameAlert = true
                            },
                            onDelete: {
                                gameToDelete = game
                                showingDeleteConfirmation = true
                            }
                        )
                        .environmentObject(gameManager)
                    }
                }
                .padding(.horizontal, 20)
                
                Spacer()
            }
            .navigationBarHidden(true)
        }
        .sheet(isPresented: $showingCamera) {
            CameraView { pieces in
                let gameName = "Game \(gameManager.games.count + 1)"
                let newGame = Game(name: gameName, pieces: pieces)
                gameManager.addGame(newGame)
            }
        }
        .alert("Rename Game", isPresented: $showingRenameAlert) {
            TextField("Game Name", text: $newGameName)
            Button("Cancel", role: .cancel) {}
            Button("Rename") {
                if let game = renamingGame {
                    var updatedGame = game
                    updatedGame.name = newGameName
                    gameManager.updateGame(updatedGame)
                }
            }
        }
        .alert("Delete Game", isPresented: $showingDeleteConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                if let game = gameToDelete {
                    gameManager.deleteGame(game)
                }
            }
        } message: {
            Text("Are you sure you want to delete this game? This action cannot be undone.")
        }
    }
}

// MARK: - Game Block View
struct GameBlockView: View {
    @EnvironmentObject var gameManager: GameManager
    let game: Game
    let onRename: () -> Void
    let onDelete: () -> Void
    @State private var showingMenu = false
    @State private var showingAddPieces = false
    @State private var showingEditPieces = false
    
    var body: some View {
        ZStack(alignment: .topTrailing) {
            NavigationLink(destination: GamePiecesView(game: game).environmentObject(gameManager)) {
                VStack(spacing: 8) {
                    if let firstPiece = game.pieces.first,
                       let image = firstPiece.image {
                        Image(uiImage: image)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: 60, height: 60)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(Color.white, lineWidth: 2))
                    } else {
                        Image(systemName: "gamecontroller.fill")
                            .font(.system(size: 30))
                            .foregroundColor(.white)
                    }
                    
                    Text(game.name)
                        .font(.headline)
                        .foregroundColor(.white)
                        .lineLimit(1)
                }
                .frame(width: 150, height: 150)
                .background(Color.green)
                .cornerRadius(15)
                .shadow(radius: 5)
            }
            
            // Three-dot menu button
            Button(action: {
                showingMenu = true
            }) {
                Image(systemName: "ellipsis")
                    .foregroundColor(.white)
                    .padding(8)
                    .background(Color.black.opacity(0.3))
                    .clipShape(Circle())
            }
            .padding(8)
            .confirmationDialog("Game Options", isPresented: $showingMenu, titleVisibility: .hidden) {
                Button("Add Pieces") {
                    showingAddPieces = true
                }
                
                Button("Edit Game Pieces") {
                    showingEditPieces = true
                }
                
                Button("Rename") {
                    onRename()
                }
                
                Button("Delete", role: .destructive) {
                    onDelete()
                }
                
                Button("Cancel", role: .cancel) {}
            }
            .sheet(isPresented: $showingAddPieces) {
                CameraView { newPieces in
                    // Add the new pieces to the existing game
                    var updatedGame = game
                    updatedGame.pieces.append(contentsOf: newPieces)
                    gameManager.updateGame(updatedGame)
                }
            }
            .sheet(isPresented: $showingEditPieces) {
                EditGamePiecesView(game: game)
                    .environmentObject(gameManager)
            }
        }
    }
}

#Preview {
    MainMenuView()
        .environmentObject(GameManager())
}
