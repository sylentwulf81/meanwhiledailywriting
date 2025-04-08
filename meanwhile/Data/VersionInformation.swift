import SwiftUI

// Define a struct to hold version information
struct VersionInfo: Identifiable, Equatable {
    let id = UUID()
    let version: String      // Version number (e.g., "1.0.2")
    let buildNumber: String  // Build number (e.g., "104")
    let name: String?        // Optional code name (e.g., "Big Sur", "Magnolia")
    let releaseDate: Date    // Release date
    
    // New structured approach with arrays
    let generalFeatures: [String]  // General features not in any specific category
    let userFeatures: [String]     // Features for end-users
    let developerFeatures: [String] // Features for developers
    
    // Add Equatable conformance
    static func == (lhs: VersionInfo, rhs: VersionInfo) -> Bool {
        return lhs.version == rhs.version && lhs.buildNumber == rhs.buildNumber
    }
    
    // Legacy support for existing code
    var description: AttributedString {
        // Generate a description from the arrays for backward compatibility
        var descText = ""
        
        // Add general features
        if !generalFeatures.isEmpty {
            for feature in generalFeatures {
                descText += "- \(feature)\n"
            }
            descText += "\n"
        }
        
        // Add user features
        if !userFeatures.isEmpty {
            descText += "-- User --\n"
            for feature in userFeatures {
                descText += "- \(feature)\n"
            }
            descText += "\n"
        }
        
        // Add developer features
        if !developerFeatures.isEmpty {
            descText += "-- Developer --\n"
            for feature in developerFeatures {
                descText += "- \(feature)\n"
            }
        }
        
        return Self.createDescription(descText)
    }
    
    // Factory method to create AttributedString with formatting
    static func createDescription(_ text: String) -> AttributedString {
        do {
            return try AttributedString(markdown: text)
        } catch {
            print("Error creating formatted description: \(error)")
            return AttributedString(text)
        }
    }
}

// Group for organizing versions in the history
struct VersionGroup: Identifiable {
    let id = UUID()
    let title: String
    let versions: [VersionInfo]
}

// Static repository of all app versions
struct AppVersionHistory {
    
    // Get current version info from the bundle
    static var currentAppVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "Unknown"
    }
    
    static var currentBuildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "Unknown"
    }
    
    // Array of all versions, newest first
    static let versions: [VersionInfo] = [
        // Version 1.0.7 - Current Release
        VersionInfo(
            version: "1.0.7",
            buildNumber: "14",
            name: "Mulholland",
            releaseDate: createDate(year: 2025, month: 4, day: 5),
            generalFeatures: [
                "UI improvements and restored functionality"
            ],
            userFeatures: [
                "Restored daily reminder functionality for writing sessions",
                "Improved Settings organization with dedicated sections",
                "Fixed version history display to show proper categorization",
                "Enhanced iCloud backup and restore in settings"
            ],
            developerFeatures: [
                "Fixed issue with duplicate version displays in version history",
                "Restored developer tools in settings for debugging",
                "Improved settings architecture with better state management",
                "Enhanced code organization in settings components"
            ]
        ),
        
        // Version 1.0.6 - Mulholland Release
        VersionInfo(
            version: "1.0.6",
            buildNumber: "13",
            name: "Mulholland",
            releaseDate: createDate(year: 2025, month: 4, day: 4),
            generalFeatures: [
                "UI refinements and bug fixes related to settings and entry display."
            ],
            userFeatures: [
                "Fixed journal entry sorting to show newest months first.",
                "Improved settings layout, removing visual artifacts.",
                "Word count limit setting now defaults to 100 words and is opt-out.",
                "Added one-time explanation sheet when switching to Storyteller mode.",
                "Smoothed toast notification animations in settings."
            ],
            developerFeatures: [
                "Refactored Development Settings view into subviews to fix compiler performance issues.",
                "Moved iCloud management tools (including details view) to Development Settings.",
                "Corrected state management for cache reset alert.",
                "Improved CloudKit error logging during entry save.",
                "Clarified local storage mechanism (UserDefaults)."
            ]
        ),
        
        // Version 1.0.2 - Mulholland Release
        VersionInfo(
            version: "1.0.2",
            buildNumber: "12",
            name: "Mulholland",
            releaseDate: createDate(year: 2025, month: 4, day: 1),
            generalFeatures: [
                "Performance improvements and bug fixes",
                "Enhanced prompt generation system",
                "Improved achievement system reliability"
            ],
            userFeatures: [
                "Added 'Explore Premium' button in Settings for easier access",
                "Improved shared prompt quality by only sharing AI-generated prompts",
                "Fixed achievement unlocking delays",
                "Removed ability to accidentally un-subscribe outside of Apple's system"
            ],
            developerFeatures: [
                "Optimized achievement system performance",
                "Improved CloudKit operations for shared prompts",
                "Corrected tap gesture handling in WritingView",
                "Optimized app init and load times",
                "Enhanced state management for premium features",
                "Fixed async/await usage in achievement system"
            ]
        ),
        
        // Version 1.0 - Mulholland Release
        VersionInfo(
            version: "1.0",
            buildNumber: "30",
            name: "Mulholland",
            releaseDate: createDate(year: 2025, month: 4, day: 1),
            generalFeatures: [
                "First official release",
                "Major stability improvements",
                "Enhanced performance across all features"
            ],
            userFeatures: [
                "Streamlined writing interface",
                "Further improves prompt generation system",
                "Enhanced cloud sync reliability",
                "Beta tester recognition and rewards"
            ],
            developerFeatures: [
                "Optimized state management",
                "Launch and tap interaction improvements",
                "Enhanced error handling",
                "Improved testing infrastructure"
            ]
        ),
        
        // Beta Release 0.5.5
        VersionInfo(
            version: "0.5.5", 
            buildNumber: "27", 
            name: "beta", 
            releaseDate: createDate(year: 2025, month: 3, day: 28), 
            generalFeatures: [
                "Enhanced prompt generation system",
                "Improved user feedback and transparency"
            ], 
            userFeatures: [
                "Added visual indicator for AI-generated prompts",
                "Improved prompt source tracking for better user feedback",
                "Enhanced writing interface with optimized state management",
                "Fixed multiple state update warnings in writing view"
            ], 
            developerFeatures: [
                "Optimized prompt generation and caching system",
                "Improved state management in WritingView",
                "Enhanced error handling for prompt generation",
                "Added proper debouncing for draft content saves"
            ]
        ),
        
        // Beta Release 0.5.1
        VersionInfo(
            version: "0.5.1", 
            buildNumber: "26", 
            name: "beta", 
            releaseDate: createDate(year: 2025, month: 3, day: 27), 
            generalFeatures: [
                "Improved grammar checking for prompts",
                "Enhanced iCloud sync reliability"
            ], 
            userFeatures: [
                "Added new achievements for seasonal writing and double sessions",
                "Improved streak tracking with better cloud sync",
                "Enhanced daily reminder system with more reliable notifications",
                "Fixed date indicator styling in Journal view"
            ], 
            developerFeatures: [
                "Improved prompt grammar checker with better article handling",
                "Enhanced error handling for cloud operations",
                "Optimized performance for large entry lists",
                "Fixed preview mode data handling"
            ]
        ),
        
        // Previous version - Beta Release 0.5.0
        VersionInfo(
            version: "0.5.0", 
            buildNumber: currentBuildNumber, 
            name: "beta", 
            releaseDate: createDate(year: 2025, month: 3, day: 26), 
            generalFeatures: [
                "First Beta release",
                "Major performance improvements"
            ], 
            userFeatures: [
                "Added achievements and milestones system to track writing progress",
                "Added 'streak' tracking to help build a daily writing habit",
                "Added micro-celebrations when reaching word count goals",
                "Added insights view to track writing patterns and habits",
                "Added nested settings categories for better organization",
                "Improved appearance options with new themes",
                "Enhanced quote display with context-sensitive quotes for achievements"
            ], 
            developerFeatures: [
                "Significantly improved Preview Mode with realistic data patterns",
                "Reorganized Development settings for easier testing and debugging",
                "Fixed SF Symbol display issues",
                "Optimized database interactions for better performance",
                "Enhanced error handling and user feedback"
            ]
        ),
        
        // Previous version - Alpha 0.4.9
        VersionInfo(
            version: "0.4.9",
            buildNumber: "42",
            name: "alpha",
            releaseDate: createDate(year: 2025, month: 3, day: 20),
            generalFeatures: ["Greatly expands prompt system", "Adds reminders"],
            userFeatures: [
                "Reminders have been added. Enable them in Settings so you never miss a writing session.",
                "Adds handler to prevent duplicate iCloud entries"
            ],
            developerFeatures: [
                "Corrects tap gesture handling in the 'Daily Habit' mode",
                "Optimizes theme loading",
                "App-wide performance improvements",
                "Preview Mode should now correctly unload seed data and restore user data"
            ]
        ),
        
        // Previous versions - older versions in the alpha phase
        VersionInfo(
            version: "0.4.8",
            buildNumber: "36",
            name: "alpha",
            releaseDate: createDate(year: 2025, month: 3, day: 15),
            generalFeatures: ["Adds iPad version"],
            userFeatures: [
                "Simplifies the UI for the 'Daily Habit' and 'Storyteller' modes",
                "Adds new 'Dreamy' genre for surrealist prompts. Go dreamy!",
                "Improves prompt generation system with dynamic templates",
                "Restores navigation title in Settings view",
                "Enhances the visual design of the writing view",
                "Enhances user feedback for data reset operations",
                "\"Inland Empire\" theme should feel more desert-y. Stay hydrated.",
                "Adds \"Burbank\" theme"
            ],
            developerFeatures: [
                "Fixes a bug where \"Reset App Data\" returned no response",
                "Restructures ContentView to improve performance and load times",
                "Updates prompt generation system to use LocalPromptGenerator",
                "Fixes type mismatch in version build number",
                "Removes legacy promptArray system",
                "Expands local prompt library and fixes most (not all) syntax / grammar errors"
            ]
        ),
        VersionInfo(
            version: "0.4.6",
            buildNumber: "7",
            name: "alpha",
            releaseDate: createDate(year: 2025, month: 3, day: 9),
            generalFeatures: [],
            userFeatures: [
                "Adds iCloud storage and restore for user entries",
                "Adds 'Daily Habit' and 'Storyteller' modes",
                "Writing entries should now persist locally until saved, even if the text field is accidentally closed",
                "Simplifies color theme options"
            ],
            developerFeatures: [
                "Adds prompt previews and reset for testing",
                "Adds date override",
                "Restores Preview Mode functionality"
            ]
        ),
        
        VersionInfo(
            version: "0.4.1",
            buildNumber: "7",
            name: "alpha",
            releaseDate: createDate(year: 2025, month: 3, day: 2),
            generalFeatures: [],
            userFeatures: [
                "Adds 'search' feature to Entries - users can now search through Entries for specific words or phrases",
                "Refinements to version display and credits",
                "Redesigned and expanded Guides section"
            ],
            developerFeatures: []
        ),
        
        VersionInfo(
            version: "0.3",
            buildNumber: "7",
            name: "alpha",
            releaseDate: createDate(year: 2025, month: 3, day: 1),
            generalFeatures: [],
            userFeatures: [
                "Adds Writing Guides - educational content for new and growing writers"
            ],
            developerFeatures: [
                "Adds preview mode to developer menu to provide testing and development content"
            ]
        ),
        
        VersionInfo(
            version: "0.2.0",
            buildNumber: "106",
            name: "alpha",
            releaseDate: createDate(year: 2025, month: 2, day: 25),
            generalFeatures: [],
            userFeatures: [
                "Adds new UI design with more intuitive controls",
                "Adds support for landscape mode",
                "Adds the ability to favorite, share, or delete entries",
                "Adds new prompt system for basic text editing"
            ],
            developerFeatures: []
        ),
        
        VersionInfo(
            version: "0.1",
            buildNumber: "1",
            name: "alpha",
            releaseDate: createDate(year: 2025, month: 2, day: 1),
            generalFeatures: [],
            userFeatures: [
                "Initial alpha release with basic writing features",
                "Writing input with daily lockout",
                "Entry collection and favorites",
                "Custom appearance settings",
                "Framework for writing guides and tips"
            ],
            developerFeatures: []
        )
    ]
    
    // Version groups for organizing history
    static let versionGroups: [VersionGroup] = [
        VersionGroup(
            title: "Current Release",
            versions: [versions.first!]  // Current version (1.0.7)
        ),
        VersionGroup(
            title: "Beta Releases",
            versions: versions.filter { 
                $0.version.starts(with: "0.5") && $0.version != versions.first?.version
            }
        ),
        VersionGroup(
            title: "Alpha Releases",
            versions: versions.filter { 
                ($0.version.starts(with: "0.4") || 
                $0.version.starts(with: "0.3") || 
                $0.version.starts(with: "0.2") || 
                $0.version.starts(with: "0.1")) && 
                $0.version != versions.first?.version
            }
        )
    ]
    
    // Helper to create dates easily
    private static func createDate(year: Int, month: Int, day: Int) -> Date {
        var dateComponents = DateComponents()
        dateComponents.year = year
        dateComponents.month = month
        dateComponents.day = day
        
        return Calendar.current.date(from: dateComponents) ?? Date()
    }
    
    // Get the current version
    static var currentVersion: VersionInfo {
        versions.first ?? VersionInfo(
            version: "0.0",
            buildNumber: "0",
            name: nil,
            releaseDate: Date(),
            generalFeatures: [],
            userFeatures: [],
            developerFeatures: []
        )
    }
    
    // Get formatted version string (including code name if available)
    static var formattedCurrentVersion: String {
        let version = currentVersion
        if let name = version.name {
            return "Version \(version.version) (\(version.buildNumber)) - \(name)"
        } else {
            return "Version \(version.version) (\(version.buildNumber))"
        }
    }
    
    // Get formatted release date
    static var formattedReleaseDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: currentVersion.releaseDate)
    }
} 
