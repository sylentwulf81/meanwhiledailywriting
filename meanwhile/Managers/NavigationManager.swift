import SwiftUI

// Remove the enum or keep if used elsewhere
/*
enum TabIdentifier: Hashable {
    case writing
    case history 
    case settings
    // Add other tabs if you have them
}
*/

class NavigationManager: ObservableObject {
    // Dictionary to hold the NavigationPath for each tab, using Int indices
    @Published var paths: [Int: NavigationPath]

    init() {
        // Initialize paths for all tabs using integer indices
        paths = [:]
        // Ensure paths are created for all tabs you have (e.g., 0, 1, 2...)
        paths[0] = NavigationPath() // Assuming 0 is Writing
        paths[1] = NavigationPath() // Assuming 1 is History
        paths[2] = NavigationPath() // Assuming 2 is Settings
        // Initialize paths for other tabs by index...
    }

    // Function to pop a specific tab's navigation stack to root using Int index
    func popToRoot(for tabIndex: Int) {
        // Check if the path exists and clear it
        if paths[tabIndex] != nil {
            paths[tabIndex] = NavigationPath() // Resetting the path pops to root
        }
    }
} 