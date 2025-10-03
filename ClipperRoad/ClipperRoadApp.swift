
import SwiftUI

@main
struct ClipperRoadApp: App {
    
    @StateObject private var dependencyContainer = DependencyContainer.shared
    
    var body: some Scene {
        WindowGroup {
            PrismMainMenuView(
                viewModel: dependencyContainer.mainMenuViewModel
            )
            .environmentObject(dependencyContainer)
        }
    }
    
    // MARK: - Scene Lifecycle
    
    func applicationWillTerminate() {
        dependencyContainer.saveContext()
    }
}
