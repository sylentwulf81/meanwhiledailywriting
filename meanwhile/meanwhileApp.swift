//
//  meanwhileApp.swift
//  meanwhile
//
//  Created by Damien Lavizzo on 2/22/25.
//

import SwiftUI
/*
 Apple "strongly recommends" (read: requires) Apps to explicitly prompt the user for notification
 permissions before allowing notifications. Apple guidelines also suggest allowing the user to toggle
 notifications at the app level along with the built-in, system-level toggles.
 */


@main
struct meanwhileApp: App {
    
    @StateObject private var themeManager = ThemeManager()
    
    init() {
        if let storedDate = UserDefaults.standard.object(forKey: "todaysPromptDate") as? Date {
            // if we have a date stored, proceed
            if !Calendar.current.isDateInToday(storedDate) {
                // if its a new day, generate new prompt and date
                UserDefaults.standard.set(promptArray.randomElement() ?? "Placeholder", forKey: "todaysPrompt")
                UserDefaults.standard.set(Date(), forKey: "todaysPromptDate")
            }
            // if prompt date is today, no generation
        } else {
            // if there is no value in UserDefaults, assume onboarding
            UserDefaults.standard.set(promptArray.randomElement() ?? "Placeholder", forKey: "todaysPrompt")
            UserDefaults.standard.set(Date(), forKey: "todaysPromptDate")
        }
        
    }
    
    var body: some Scene {
        
        WindowGroup {
            ContentView()
                .environmentObject(themeManager)
                .preferredColorScheme(themeManager.colorScheme)
        }
    }
    
}

