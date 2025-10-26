import SwiftUI

struct GamePiecesView: View {
    @EnvironmentObject var gameManager: GameManager
    @Environment(\.presentationMode) var presentationMode
    @State private var game: Game
    @State private var scale: CGFloat = 1.0
    @State private var lastScale: CGFloat = 1.0
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero
    
    // Dice roll display
    @State private var diceRollResult: String?
    @State private var showDiceRoll = false
    
    // Canvas dimensions - reduced for better performance
    private let canvasSize: CGFloat = 4000
    private let canvasCenter: CGFloat = 2000
    
    init(game: Game) {
        _game = State(initialValue: game)
    }
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Optimized canvas for better performance
                Color.gray.opacity(0.1)
                    .frame(width: canvasSize, height: canvasSize)
                
                // Game pieces (sorted by zIndex for layering)
                ForEach(game.pieces.sorted(by: { $0.zIndex < $1.zIndex })) { piece in
                    if let image = piece.image {
                        DraggablePieceView(
                            image: image,
                            piece: piece,
                            onUpdate: { updatedPiece in
                                updatePiece(updatedPiece)
                            },
                            onSendToBack: {
                                sendPieceToBack(piece)
                            },
                            onFlip: {
                                flipCard(piece)
                            },
                            onRoll: { result in
                                showDiceRollResult(result)
                            }
                        )
                        .id(piece.id) // Optimize updates by giving SwiftUI stable identity
                    }
                }
            }
            .frame(width: canvasSize, height: canvasSize)
            .position(x: geometry.size.width / 2, y: geometry.size.height / 2)
            .scaleEffect(scale)
            .offset(offset)
            .gesture(
                SimultaneousGesture(
                    // Pinch to zoom - optimized for performance
                    MagnificationGesture()
                        .onChanged { value in
                            scale = lastScale * value
                        }
                        .onEnded { value in
                            lastScale = scale
                            // Limit zoom range
                            if scale < 0.1 {
                                withAnimation(.easeOut(duration: 0.2)) {
                                    scale = 0.1
                                    lastScale = 0.1
                                }
                            } else if scale > 8.0 {
                                withAnimation(.easeOut(duration: 0.2)) {
                                    scale = 8.0
                                    lastScale = 8.0
                                }
                            }
                        },
                    
                    // Pan to move view - no animation for better performance
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            offset = CGSize(
                                width: lastOffset.width + value.translation.width,
                                height: lastOffset.height + value.translation.height
                            )
                        }
                        .onEnded { value in
                            lastOffset = offset
                        }
                )
            )
            .onAppear {
                // Center view on first appearance
                resetViewToCenter()
            }
            
            // Dice roll result overlay - bottom center
            if showDiceRoll, let result = diceRollResult {
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        Text(result)
                            .font(.system(size: 32, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 24)
                            .padding(.vertical, 16)
                            .background(Color.black.opacity(0.85))
                            .cornerRadius(12)
                            .shadow(radius: 10)
                        Spacer()
                    }
                    .padding(.bottom, 50)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .background(Color.black)
        .navigationBarTitleDisplayMode(.inline)
        .navigationTitle("Game Board")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Reset View") {
                    resetViewToCenter()
                }
            }
        }
        .onDisappear {
            // Save the game when leaving the view
            gameManager.updateGame(game)
        }
    }
    
    private func updatePiece(_ updatedPiece: GamePiece) {
        if let index = game.pieces.firstIndex(where: { $0.id == updatedPiece.id }) {
            game.pieces[index] = updatedPiece
        }
    }
    
    private func sendPieceToBack(_ piece: GamePiece) {
        if let index = game.pieces.firstIndex(where: { $0.id == piece.id }) {
            // Set this piece's zIndex to the minimum - 1
            let minZIndex = game.pieces.map({ $0.zIndex }).min() ?? 0
            game.pieces[index].zIndex = minZIndex - 1
        }
    }
    
    private func flipCard(_ piece: GamePiece) {
        if let index = game.pieces.firstIndex(where: { $0.id == piece.id }) {
            game.pieces[index].isShowingFront.toggle()
        }
    }
    
    private func showDiceRollResult(_ result: String) {
        diceRollResult = result
        withAnimation(.easeOut(duration: 0.3)) {
            showDiceRoll = true
        }
        
        // Auto-hide after 10 seconds
        DispatchQueue.main.asyncAfter(deadline: .now() + 10.0) {
            withAnimation(.easeIn(duration: 0.3)) {
                showDiceRoll = false
            }
        }
    }
    
    private func resetViewToCenter() {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
            // Reset view position and zoom
            scale = 1.0
            lastScale = 1.0
            offset = .zero
            lastOffset = .zero
            
            // Reset all pieces to their original spawned positions
            for index in game.pieces.indices {
                game.pieces[index].positionX = game.pieces[index].originalPositionX
                game.pieces[index].positionY = game.pieces[index].originalPositionY
                game.pieces[index].rotation = 0.0
                game.pieces[index].scale = 1.0
                game.pieces[index].isLocked = false
            }
        }
    }
}

// MARK: - Draggable Piece View
struct DraggablePieceView: View {
    let image: UIImage
    let piece: GamePiece
    let onUpdate: (GamePiece) -> Void
    let onSendToBack: () -> Void
    let onFlip: () -> Void
    let onRoll: (String) -> Void
    
    @State private var currentPiece: GamePiece
    @State private var dragOffset: CGSize = .zero
    @State private var isDragging = false
    @State private var showingContextMenu = false
    @State private var isFlipping = false
    
    init(image: UIImage, piece: GamePiece, onUpdate: @escaping (GamePiece) -> Void, onSendToBack: @escaping () -> Void, onFlip: @escaping () -> Void, onRoll: @escaping (String) -> Void) {
        self.image = image
        self.piece = piece
        self.onUpdate = onUpdate
        self.onSendToBack = onSendToBack
        self.onFlip = onFlip
        self.onRoll = onRoll
        _currentPiece = State(initialValue: piece)
    }
    
    // Performance optimization: Cache equality checks
    static func == (lhs: DraggablePieceView, rhs: DraggablePieceView) -> Bool {
        lhs.piece == rhs.piece && lhs.image === rhs.image
    }
    
    var body: some View {
        pieceImageView
            .offset(dragOffset)
            .position(currentPiece.position)
            .gesture(currentPiece.isLocked ? nil : combinedGesture)
            .onLongPressGesture(minimumDuration: 0.5) {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                    showingContextMenu = true
                }
            }
            .onAppear {
                // Initialize currentPiece from piece on appear
                currentPiece = piece
            }
            .id("\(piece.id)-\(piece.isShowingFront)")
            .confirmationDialog("Piece Options", isPresented: $showingContextMenu, titleVisibility: .hidden) {
                Button("Send to Back") {
                    onSendToBack()
                }
                
                // Card-specific: Flip option
                if currentPiece.type == .card {
                    Button("Flip") {
                        withAnimation(.easeInOut(duration: 0.3)) {
                            isFlipping = true
                        }
                        // Call flip after a brief delay for animation
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                            onFlip()
                            withAnimation(.easeInOut(duration: 0.15)) {
                                isFlipping = false
                            }
                        }
                    }
                }
                
                // Dice-specific: Roll option
                if currentPiece.type == .dice, let sides = currentPiece.diceSides {
                    Button("Roll") {
                        let result = Int.random(in: 1...sides)
                        onRoll("Rolled: \(result)")
                    }
                }
                
                Button(currentPiece.isLocked ? "Unlock" : "Lock in Place") {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        currentPiece.isLocked.toggle()
                        onUpdate(currentPiece)
                    }
                }
                
                Button("Cancel", role: .cancel) {}
            }
            .animation(.easeOut(duration: 0.15), value: isDragging)
    }
    
    private var combinedGesture: some Gesture {
        SimultaneousGesture(
            SimultaneousGesture(dragGestureActual, magnificationGestureActual),
            rotationGestureActual
        )
    }
    
    // MARK: - Subviews
    private var pieceImageView: some View {
        let imageSize = CGSize(width: image.size.width, height: image.size.height)
        let aspectRatio = imageSize.width / imageSize.height
        
        // Calculate actual rendered size
        let maxDimension: CGFloat = 150 * currentPiece.scale
        let actualWidth = aspectRatio >= 1 ? maxDimension : maxDimension * aspectRatio
        let actualHeight = aspectRatio >= 1 ? maxDimension / aspectRatio : maxDimension
        
        return Image(uiImage: image)
            .resizable()
            .aspectRatio(contentMode: .fit)
            .frame(width: maxDimension, height: maxDimension)
            .rotation3DEffect(
                .degrees(isFlipping ? 90 : 0),
                axis: (x: 0, y: 1, z: 0)
            )
            .rotationEffect(.degrees(currentPiece.rotation))
            .shadow(color: .black.opacity(0.3), radius: isDragging ? 10 : 3)
            .scaleEffect(isDragging ? 1.05 : 1.0)
            .opacity(currentPiece.isLocked ? 0.7 : 1.0)
            .overlay(lockIcon)
            .contentShape(
                // Tight hitbox that matches actual image dimensions
                Rectangle()
                    .size(width: actualWidth * 0.85, height: actualHeight * 0.85)
                    .offset(x: (maxDimension - actualWidth * 0.85) / 2, 
                           y: (maxDimension - actualHeight * 0.85) / 2)
            )
            .drawingGroup(opaque: false, colorMode: .linear)
    }
    
    @ViewBuilder
    private var lockIcon: some View {
        if currentPiece.isLocked {
            Image(systemName: "lock.fill")
                .foregroundColor(.red)
                .padding(4)
                .background(Color.white.opacity(0.8))
                .clipShape(Circle())
                .offset(x: 40, y: -40)
        }
    }
    
    // MARK: - Gestures
    private var dragGestureActual: some Gesture {
        DragGesture()
            .onChanged { value in
                isDragging = true
                dragOffset = value.translation
            }
            .onEnded { value in
                isDragging = false
                currentPiece.position = CGPoint(
                    x: currentPiece.position.x + value.translation.width,
                    y: currentPiece.position.y + value.translation.height
                )
                onUpdate(currentPiece)
                dragOffset = .zero
            }
    }
    
    private var magnificationGestureActual: some Gesture {
        MagnificationGesture()
            .onChanged { value in
                currentPiece.scale = max(0.1, min(50.0, piece.scale * value))
            }
            .onEnded { value in
                currentPiece.scale = max(0.1, min(50.0, piece.scale * value))
                onUpdate(currentPiece)
            }
    }
    
    private var rotationGestureActual: some Gesture {
        RotationGesture()
            .onChanged { angle in
                currentPiece.rotation = piece.rotation + angle.degrees
            }
            .onEnded { angle in
                currentPiece.rotation = piece.rotation + angle.degrees
                onUpdate(currentPiece)
            }
    }
}

#Preview {
    let sampleGame = Game(
        name: "Sample Game",
        pieces: [
            GamePiece(
                imageData: UIImage(systemName: "gamecontroller.fill")?.pngData() ?? Data(),
                name: "Piece 1",
                position: CGPoint(x: 100, y: 100)
            ),
            GamePiece(
                imageData: UIImage(systemName: "dice.fill")?.pngData() ?? Data(),
                name: "Piece 2",
                position: CGPoint(x: 200, y: 200)
            )
        ]
    )
    
    GamePiecesView(game: sampleGame)
        .environmentObject(GameManager())
}
