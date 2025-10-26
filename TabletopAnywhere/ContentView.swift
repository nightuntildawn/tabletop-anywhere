import SwiftUI

struct ContentView: View {
    @EnvironmentObject var gameManager: GameManager
    
    var body: some View {
        MainMenuView()
            .environmentObject(gameManager)
    }
}

#Preview {
    ContentView()
        .environmentObject(GameManager())
}
