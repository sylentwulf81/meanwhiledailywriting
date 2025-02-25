import SwiftUI
import UIKit

struct SettingsView: View {
    // add the environment object for theme management
    // must be passed to each View that needs styling
    
    @EnvironmentObject var themeManager: ThemeManager
    @StateObject private var viewModel = WritingViewModel()
    
    @AppStorage("minimumWordCountEnabled") var isMinimumWordCountEnabled = false
    @AppStorage("minimumWordCountValue") var minimumWordCountValue: Int = 100
    
    // sets states for user actions / decisions
    @State private var darkModeEnabled = false;
    @State private var useSystemDefaultsEnabled = false;
    @State private var developerSettingsEnabled = false;
    @State private var developerMenuDisplay = false;
    @State private var showDeveloperModeAlert = false;
    
    // sets states for developer actions
    @State private var showAdvanceDateAlert = false
    @State private var showResetDateAlert = false
    @State private var showResetDataAlert = false
    @State private var showMinimumWordCountInfo = false
    @State private var dateAdvanceMessage = ""
    
    // initializes daily word count
    @State private var selectedWordCountOption: Int = UserDefaults.standard.integer(forKey: "dailyWordCountOption") == 0 ? 1 : UserDefaults.standard.integer(forKey: "dailyWordCountOption")
    
    var darkModeImage: String {
        switch themeManager.currentTheme {
        case .system: return "sun.max"
        case .light: return "sun.fill"
        case .dark: return "moon.fill"
        }
    }
    
    let wordCountOptions: [Int: Int] = [
        1: 100,
        2: 250,
        3: 500,
        4: 1000
    ]
    
    var body: some View {
        Form {
            Section(header: Text("Display Settings"), footer: Text("This will override the default system behaviour.")) {
                Picker("Color Scheme", selection: Binding(
                    get: { self.themeManager.currentTheme.rawValue },
                    set: { newValue in
                        if let theme = AppTheme(rawValue: newValue) {
                            self.themeManager.setTheme(theme)
                        }
                    }
                )) {
                    Text("System Default").tag(AppTheme.system.rawValue)
                    Text("Light").tag(AppTheme.light.rawValue)
                    Text("Dark").tag(AppTheme.dark.rawValue)
                }
            }
            
            
            Section(header: Text("Writing Settings")) {
                Picker(selection: $selectedWordCountOption, label: Text("Daily Word Count")) {
                    Text("100").tag(1)
                    Text("250").tag(2)
                    Text("500").tag(3)
                    Text("1000").tag(4)
                }
                .onChange(of: selectedWordCountOption) { oldValue, newValue in
                    let actualWordCount = wordCountOptions[newValue] ?? 100
                    UserDefaults.standard.set(actualWordCount, forKey: "dailyWordCount")
                    UserDefaults.standard.set(newValue, forKey: "dailyWordCountOption")
                    print("Current word count: \(actualWordCount)")
                }
                Toggle("Enable Minimum Word Count", isOn: $isMinimumWordCountEnabled)
                if (isMinimumWordCountEnabled) {
                    HStack {
                        Text("Minimum Word Count: \(minimumWordCountValue)")
                        Spacer()
                        Button(action: {
                            showMinimumWordCountInfo = true
                        }) {
                            Image(systemName: "info.circle")
                                .foregroundColor(.blue)
                        }
                    }
                    .alert("Minimum Word Count", isPresented: $showMinimumWordCountInfo) {
                        Button("OK", role: .cancel) {}
                    } message: {
                        Text("The minimum word count feature ensures you write at least this many words before completing your daily entry. This can be helpful to establish a baseline writing habit.")
                    }
                }

            }
            
            // developer settings section
            Section(header: Text("Developer Settings"), footer: Text("These settings should only be used for debugging and testing while the app is in Alpha. Do not use in production. Some debugging settings may cause the app to crash or cause system instability.")) {
                Toggle("Enable Developer Settings", isOn: $developerSettingsEnabled)
                    .onChange(of: developerSettingsEnabled) { oldValue, newValue in
                        if newValue {
                            showDeveloperModeAlert = true
                        }
                    }
                    .alert("Developer Mode Enabled", isPresented: $showDeveloperModeAlert) {
                        Button("OK") {}
                    }
            }
            
            if developerSettingsEnabled {
                Section(header: Text("System Developer Settings")) {
                    Button(action: {
                        advanceDate()
                    }) {
                        HStack {
                            Text("Advance Date")
                            Spacer()
                            Image(systemName: "calendar.badge.plus")
                        }
                    }
                    .alert("Date Advanced", isPresented: $showAdvanceDateAlert) {
                        Button("OK", role: .cancel) {}
                    } message: {
                        Text(dateAdvanceMessage)
                    }
                    
                    Button(action: {
                        showResetDateAlert = true
                    }) {
                        HStack {
                            Text("Today")
                            Spacer()
                            Image(systemName: "calendar")
                        }
                    }
                    .alert("Reset Date", isPresented: $showResetDateAlert) {
                        Button("Cancel", role: .cancel) {}
                        Button("Reset", role: .destructive) {
                            resetDateToToday()
                        }
                    } message: { // verbose warning
                        Text("Are you sure you want to reset the date to today? This will reset any date modifications made for testing.")
                    }
                    
                    Button(action: {
                        showResetDataAlert = true
                    }) {
                        HStack {
                            Text("Reset App Data")
                            Spacer()
                            Image(systemName: "trash")
                                .foregroundColor(.red)
                        }
                    }
                    .alert("Reset All Data", isPresented: $showResetDataAlert) {
                        Button("Cancel", role: .cancel) {}
                        Button("Reset Everything", role: .destructive) {
                            resetAllUserData()
                        }
                    } message: { // verbose warning
                        Text("⚠️ WARNING: This will delete ALL app data including entries and settings. This action cannot be undone.")
                    }
                }
                
                Section(header: Text("Display Developer Settings")) {
                    Button("Force Light Mode") {
                        themeManager.setTheme(.light)
                    }
                    Button("Force Dark Mode") {
                        themeManager.setTheme(.dark)
                    }
                }
            }
            
            Section(header: Text("Information")) {
                NavigationLink("About Meanwhile", destination: AboutView())
                NavigationLink("Inspiration", destination: AboutInspirationView())
            }
        }
        .navigationTitle("Settings")
    }
    
    /* ----- begin developer functions ----- */
    
    
    private func advanceDate() {
        // get the current override date or use the current date
        let currentDate = UserDefaults.standard.object(forKey: "debugDateOverride") as? Date ?? Date()
        
        // push date ahead by one day
        // fixes erroneous "tomorrow" date handling
        let calendar = Calendar.current
        if let advancedDate = calendar.date(byAdding: .day, value: 1, to: currentDate) {
            // store new date
            UserDefaults.standard.set(advancedDate, forKey: "debugDateOverride")
            
            let dateFormatter = DateFormatter()
            dateFormatter.dateStyle = .full
            
            let oldDateString = dateFormatter.string(from: currentDate)
            let newDateString = dateFormatter.string(from: advancedDate)
            
            // set feedback message
            dateAdvanceMessage = "Date advanced from \(oldDateString) to \(newDateString)"
            showAdvanceDateAlert = true
            
            // notify the app that the date has changed
            NotificationCenter.default.post(name: Notification.Name("DebugDateChanged"), object: nil)
        }
    }
    
    private func resetDateToToday() {

        UserDefaults.standard.removeObject(forKey: "debugDateOverride")
        
        // notify the app that data has been changed
        NotificationCenter.default.post(name: Notification.Name("DebugDateChanged"), object: nil)
    }
    
    private func resetAllUserData() {
        // clear all entries from UserDefaults for WriteEntry testing
        UserDefaults.standard.removeObject(forKey: "savedEntries")
        
        // reset user preferences while preserving superuser settings
        let developerMode = UserDefaults.standard.bool(forKey: "developerSettingsEnabled")
        
        // return domain name
        let domainName = Bundle.main.bundleIdentifier!
        
        // removes all user defaults
        UserDefaults.standard.removePersistentDomain(forName: domainName)
        
        // if we were in developer mode, return to it after reset
        if developerMode {
            UserDefaults.standard.set(true, forKey: "developerSettingsEnabled")
        }
        
        // stored-in-memory handling
        viewModel.entries = []
        
        // reset all date overrides and set date to today
        UserDefaults.standard.removeObject(forKey: "debugDateOverride")
        
        // set writing settings to defaults
        UserDefaults.standard.set(1, forKey: "dailyWordCountOption")
        UserDefaults.standard.set(100, forKey: "dailyWordCount")
        UserDefaults.standard.set(false, forKey: "minimumWordCountEnabled")
        UserDefaults.standard.set(100, forKey: "minimumWordCountValue")
        
        // verbose notification that data has been reset
        NotificationCenter.default.post(name: Notification.Name("AppDataReset"), object: nil)
    }
}

// preview settings (mode settings currently broken in xcode)
#Preview {
    NavigationStack {
        SettingsView()
            .environmentObject(ThemeManager())
    }
}
