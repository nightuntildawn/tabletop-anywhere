import SwiftUI

struct EditGamePiecesView: View {
    @EnvironmentObject var gameManager: GameManager
    @Environment(\.presentationMode) var presentationMode
    @State private var game: Game
    @State private var pieceToDelete: GamePiece?
    @State private var showingDeleteConfirmation = false
    
    init(game: Game) {
        _game = State(initialValue: game)
    }
    
    var body: some View {
        NavigationView {
            VStack {
                if game.pieces.isEmpty {
                    // Empty state
                    VStack(spacing: 20) {
                        Image(systemName: "tray")
                            .font(.system(size: 60))
                            .foregroundColor(.gray)
                        Text("No pieces in this game")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        Text("Add pieces using the camera")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .padding()
                } else {
                    ScrollView {
                        LazyVGrid(columns: [
                            GridItem(.adaptive(minimum: 100), spacing: 16)
                        ], spacing: 16) {
                            ForEach(game.pieces) { piece in
                                PieceEditCard(
                                    piece: piece,
                                    onDelete: {
                                        pieceToDelete = piece
                                        showingDeleteConfirmation = true
                                    }
                                )
                            }
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle("Edit Game Pieces")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
            }
            .alert("Delete Piece", isPresented: $showingDeleteConfirmation) {
                Button("Cancel", role: .cancel) {}
                Button("Delete", role: .destructive) {
                    if let piece = pieceToDelete {
                        deletePiece(piece)
                    }
                }
            } message: {
                Text("Are you sure you want to delete this piece? This action cannot be undone.")
            }
            .onDisappear {
                // Save changes when view dismisses
                gameManager.updateGame(game)
            }
        }
    }
    
    private func deletePiece(_ piece: GamePiece) {
        withAnimation {
            game.pieces.removeAll { $0.id == piece.id }
        }
        gameManager.updateGame(game)
    }
}

// MARK: - Piece Edit Card
struct PieceEditCard: View {
    let piece: GamePiece
    let onDelete: () -> Void
    
    var body: some View {
        ZStack(alignment: .topTrailing) {
            VStack(spacing: 8) {
                if let image = piece.image {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 80, height: 80)
                        .cornerRadius(8)
                } else {
                    Rectangle()
                        .fill(Color.gray.opacity(0.3))
                        .frame(width: 80, height: 80)
                        .cornerRadius(8)
                }
                
                Text(piece.name)
                    .font(.caption)
                    .lineLimit(1)
                    .foregroundColor(.primary)
                
                // Show piece type badge
                HStack(spacing: 4) {
                    Image(systemName: pieceIcon)
                        .font(.system(size: 10))
                    Text(pieceTypeText)
                        .font(.system(size: 10))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .background(pieceColor)
                .cornerRadius(4)
            }
            .frame(width: 100, height: 140)
            .background(Color.secondary.opacity(0.1))
            .cornerRadius(12)
            
            // Delete button (X)
            Button(action: onDelete) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 24))
                    .foregroundColor(.white)
                    .background(Circle().fill(Color.red))
            }
            .offset(x: 8, y: -8)
        }
    }
    
    private var pieceIcon: String {
        switch piece.type {
        case .regular:
            return "circle.fill"
        case .card:
            return "rectangle.on.rectangle"
        case .dice:
            return "die.face.5"
        }
    }
    
    private var pieceTypeText: String {
        switch piece.type {
        case .regular:
            return "Piece"
        case .card:
            return "Card"
        case .dice:
            return "Dice"
        }
    }
    
    private var pieceColor: Color {
        switch piece.type {
        case .regular:
            return .blue
        case .card:
            return .purple
        case .dice:
            return .green
        }
    }
}

#Preview {
    EditGamePiecesView(game: Game(name: "Test Game", pieces: []))
        .environmentObject(GameManager())
}

