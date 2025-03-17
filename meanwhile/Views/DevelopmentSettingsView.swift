import SwiftUI
import UserNotifications

struct PromptTesterView: View {
    @State private var selectedGenre: PromptGenre = .basic
    @State private var prompt: String = ""
    @State private var isGenerating = false
    @State private var errorMessage: String? = nil
    @State private var showCopyConfirmation = false
    @State private var promptHistory: [String] = []
    @EnvironmentObject var themeManager: ThemeManager
    
    private let localGenerator = LocalPromptGenerator.shared
    
    var body: some View {
        Form {
            Section(header: Text("Prompt Generator Test")) {
                Picker("Genre", selection: $selectedGenre) {
                    ForEach(PromptGenre.allCases, id: \.self) { genre in
                        Text(genre.rawValue).tag(genre)
                    }
                }
                .pickerStyle(.menu)
                
                Button(action: { Task { await generatePrompt() } }) {
                    HStack {
                        if isGenerating {
                            ProgressView()
                                .progressViewStyle(.circular)
                        } else {
                            Image(systemName: "wand.and.stars")
                            Text("Generate New Prompt")
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(themeManager.currentTheme.accent)
                    .foregroundColor(.white)
                    .cornerRadius(10)
                }
                .disabled(isGenerating)
                .buttonStyle(.plain)
                
                if let error = errorMessage {
                    Text(error)
                        .foregroundColor(.red)
                        .font(.caption)
                }
                
                if !prompt.isEmpty {
                    PromptView(prompt: $prompt, showCopyConfirmation: $showCopyConfirmation)
                }
                
                GenreContextView(selectedGenre: selectedGenre)
            }
            
            if !promptHistory.isEmpty {
                Section(header: Text("Recent Prompts")) {
                    LazyVStack(alignment: .leading, spacing: 8) {
                        ForEach(promptHistory, id: \.self) { historicalPrompt in
                            Text(historicalPrompt)
                                .font(.caption)
                                .padding()
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.secondary.opacity(0.1))
                                .cornerRadius(8)
                        }
                    }
                }
            }
        }
        .navigationTitle("Prompt Tester")
    }
    
    private func generatePrompt() async {
        await MainActor.run {
            isGenerating = true
            errorMessage = nil
            prompt = ""
        }
        
        do {
            let generatedPrompt = await localGenerator.generatePrompt(for: selectedGenre)
            
            await MainActor.run {
                if !generatedPrompt.isEmpty {
                    prompt = generatedPrompt
                    promptHistory.insert(generatedPrompt, at: 0)
                    if promptHistory.count > 10 {
                        promptHistory.removeLast()
                    }
                }
                isGenerating = false
            }
        } catch {
            await MainActor.run {
                errorMessage = "Failed to generate prompt: \(error.localizedDescription)"
                isGenerating = false
            }
        }
    }
}

struct PromptView: View {
    @Binding var prompt: String
    @Binding var showCopyConfirmation: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Generated Prompt:")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Spacer()
                    Button(action: copyPrompt) {
                        Image(systemName: showCopyConfirmation ? "checkmark.circle.fill" : "doc.on.doc")
                            .foregroundColor(showCopyConfirmation ? .green : .secondary)
                    }
                }
                
                Text(prompt)
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.secondary.opacity(0.1))
                    .cornerRadius(8)
            }
        }
    }
    
    private func copyPrompt() {
        UIPasteboard.general.string = prompt
        showCopyConfirmation = true
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            showCopyConfirmation = false
        }
    }
}

struct GenreContextView: View {
    let selectedGenre: PromptGenre
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Genre Context:")
                .font(.caption)
                .foregroundColor(.secondary)
            
            Text(selectedGenre.promptContext)
                .font(.caption)
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.secondary.opacity(0.1))
                .cornerRadius(8)
        }
    }
}

// MARK: - Timer Section
struct TimerSection: View {
    let nextWritingTime: Date?
    let disableWritingLockout: Bool
    
    @State private var formattedNextWritingTime: String = "Now"
    
    var body: some View {
        Section(header: Text("Timers")) {
            HStack {
                Text("Next Writing Available")
                Spacer()
                Text(formattedNextWritingTime)
                    .foregroundColor(.secondary)
            }
        }
        .onChange(of: nextWritingTime) { _, newValue in
            formattedNextWritingTime = disableWritingLockout ? "Now" : formatNextWritingTime(nextWritingTime)
        }
        .onChange(of: disableWritingLockout) { _, newValue in
            formattedNextWritingTime = disableWritingLockout ? "Now" : formatNextWritingTime(nextWritingTime)
        }
        .onAppear {
            formattedNextWritingTime = disableWritingLockout ? "Now" : formatNextWritingTime(nextWritingTime)
        }
    }
    
    private func formatNextWritingTime(_ date: Date?) -> String {
        guard let date = date else { return "Now" }
        
        let now = Date()
        let timeInterval = date.timeIntervalSince(now)
        
        guard timeInterval > 0 else { return "Now" }
        
        let minutes = Int(timeInterval / 60)
        let hours = Int(timeInterval / 3600)
        
        switch timeInterval {
        case 0..<3600: // Less than an hour
            return minutes == 1 ? "In 1 minute" : "In \(minutes) minutes"
        default: // Hours
            return hours == 1 ? "In 1 hour" : "In \(hours) hours"
        }
    }
}

// MARK: - Development Settings View
struct DevelopmentSettingsView: View {
    @AppStorage("isPreviewMode") private var isPreviewMode: Bool = false
    @AppStorage("isPreviewModeEnabled") private var isPreviewModeEnabled: Bool = false
    @State private var debugDateOverride: Date? = UserDefaults.standard.object(forKey: "debugDateOverride") as? Date
    @AppStorage("disableWritingLockout") private var disableWritingLockout = false
    @State private var showingDatePicker = false
    @State private var showingResetConfirmation = false
    @State private var showResetPromptsExplanation = false
    @State private var showResetSuccess = false
    @State private var nextWritingTime: Date? = nil
    @ObservedObject var viewModel: WritingViewModel
    
    // State for cleanup operation
    @State private var isCleaningUp = false
    @State private var showCleanupSuccess = false
    @State private var cleanupSuccessMessage = ""
    
    // Add these state variables with the other @State variables
    @State private var showTestNotificationAlert = false
    @State private var testNotificationMessage = ""
    @State private var showHabitsResetAlert = false
    @State private var showNotificationTestMenu = false
    
    private let promptManager = PromptManager.shared
    
    var body: some View {
        Form {
            TimerSection(
                nextWritingTime: nextWritingTime,
                disableWritingLockout: disableWritingLockout
            )
            
            Section(header: Text("Preview Mode")) {
                // Preview Mode Toggle
                PreviewModeToggle(viewModel: viewModel)
                
                if isPreviewMode || isPreviewModeEnabled {
                    Button(action: { showingDatePicker = true }) {
                        HStack {
                            Text("Debug Date Override")
                            Spacer()
                            Text(debugDateOverride?.formatted(.dateTime.day().month().year()) ?? "None")
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
            
            Section(header: Text("Writing Controls")) {
                Toggle("Disable Writing Lockout", isOn: $disableWritingLockout)
                if disableWritingLockout {
                    Text("Users can write multiple entries per day")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Section(header: Text("Development Tools")) {
                NavigationLink(destination: PromptTesterView()) {
                    Label("Prompt Tester", systemImage: "text.bubble")
                }
                
                Button(action: { showResetPromptsExplanation = true }) {
                    Label("Reset Daily Prompts", systemImage: "arrow.clockwise")
                }
                
                // Demo entry cleanup button
                Button(action: {
                    Task {
                        await cleanupSeedDataFromCloud()
                    }
                }) {
                    HStack {
                        Image(systemName: "trash.fill")
                        Text("Remove Demo Entries from iCloud")
                    }
                    .foregroundColor(isCleaningUp ? .gray : .red)
                }
                .disabled(isCleaningUp)
                
                // Add Fix Duplicate Entries button
                Button(action: {
                    Task {
                        await removeDuplicateEntries()
                    }
                }) {
                    HStack {
                        Image(systemName: "exclamationmark.triangle")
                        Text("Fix Duplicate Entries")
                    }
                    .foregroundColor(isCleaningUp ? .gray : .orange)
                }
                .disabled(isCleaningUp)
            }
            
            Section(header: Text("Notification Settings")) {
                Button(action: {
                    showNotificationTestMenu = true
                }) {
                    HStack {
                        Image(systemName: "bell.badge")
                        Text("Test Notifications")
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                }
                .sheet(isPresented: $showNotificationTestMenu) {
                    NotificationTestView(
                        showTestNotificationAlert: $showTestNotificationAlert,
                        testNotificationMessage: $testNotificationMessage
                    )
                }
                
                Button(action: {
                    checkNotificationPermissions()
                }) {
                    HStack {
                        Image(systemName: "checkmark.shield.fill")
                        Text("Check Notification Permissions")
                    }
                }
                
                Button(action: {
                    requestNotificationPermissions()
                }) {
                    HStack {
                        Image(systemName: "shield.fill")
                        Text("Request Notification Permissions")
                    }
                }
            }
            
            Section(header: Text("Data Management")) {
                Button(role: .destructive, action: { 
                    Task { 
                        await resetAppData()
                    }
                }) {
                    Text("Reset App Data")
                }
            }
            
            Section(header: Text("Habit Testing")) {
                Button(role: .destructive, action: {
                    showHabitsResetAlert = true
                }) {
                    Label("Reset Habit Data", systemImage: "arrow.counterclockwise")
                }
            }
            
            Section(header: Text("Test Features")) {
                NavigationLink(destination: MicroCelebrationTesterView()) {
                    Label("Test Micro-Celebrations", systemImage: "party.popper.fill")
                }
                
                NavigationLink(destination: AchievementToastTesterView()) {
                    Label("Test Achievement Toasts", systemImage: "bell.badge.fill")
                }
                
                NavigationLink(destination: NotificationTestView(showTestNotificationAlert: $showTestNotificationAlert, testNotificationMessage: $testNotificationMessage)) {
                    Label("Test Notifications", systemImage: "bell.fill")
                }
            }
        }
        .navigationTitle("Development")
        .alert("Reset Daily Prompts?", isPresented: $showingResetConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Reset", role: .destructive) {
                Task {
                    await promptManager.clearPrompts()
                }
            }
        } message: {
            Text("This will clear all cached prompts and force new ones to be generated.")
        }
        .alert("About Reset Daily Prompts", isPresented: $showResetPromptsExplanation) {
            Button("Cancel", role: .cancel) { }
            Button("Reset Prompts", role: .destructive) {
                showingResetConfirmation = true
            }
        } message: {
            Text("This feature clears all cached writing prompts from the app, forcing it to generate new ones. Use this when:\n\n• You want to see fresh prompts\n• You're testing prompt generation\n• You've encountered problems with prompts not updating\n\nThis won't affect any of your existing writing entries.")
        }
        .alert("Data Reset Complete", isPresented: $showResetSuccess) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("All app data has been reset successfully.")
        }
        .alert("Cleanup Complete", isPresented: $showCleanupSuccess) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(cleanupSuccessMessage)
        }
        .alert("Notification Test", isPresented: $showTestNotificationAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(testNotificationMessage)
        }
        .alert("Reset Habit Data", isPresented: $showHabitsResetAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Reset", role: .destructive) {
                Task {
                    HabitsManager.shared.resetAllData()
                }
            }
        } message: {
            Text("This will reset all your habit tracking data including streaks and history. This action cannot be undone.")
        }
        .sheet(isPresented: $showingDatePicker) {
            DatePickerView(debugDateOverride: $debugDateOverride, showingDatePicker: $showingDatePicker)
        }
        .task {
            await updateTimes()
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("WritingTimeUpdated"))) { _ in
            Task {
                await updateTimes()
            }
        }
    }
    
    private func cleanupSeedDataFromCloud() async {
        isCleaningUp = true
        var removedCount = 0
        
        // Define patterns that identify seed/demo entries
        let seedContentPatterns = [
            "I found it when the floorboard creaked",
            "mysterious object you found",
            "Last night's dream felt more real",
            "I was replacing the carpet when my crowbar slipped",
            "My earliest memory is sitting in my grandmother's garden",
            "The first time I thought it was a power surge",
            "The watch was half-buried beneath the rosebushes",
            "Mr. Chen, it's been quite some time",
            "I knew immediately it was me—not a twin or a doppelgänger"
        ]
        
        // Find all entries that match seed data patterns
        let seedEntries = viewModel.entries.filter { entry in
            for pattern in seedContentPatterns {
                if entry.content.contains(pattern) {
                    return true
                }
            }
            return false
        }
        
        if seedEntries.isEmpty {
            await MainActor.run {
                cleanupSuccessMessage = "No demo entries found to remove."
                showCleanupSuccess = true
                isCleaningUp = false
            }
            return
        }
        
        // Remove each seed entry from both local storage and iCloud
        for entry in seedEntries {
            do {
                // Remove from iCloud
                try await CloudKitManager.shared.deleteEntry(entry)
                // Remove from local store
                await viewModel.deleteEntry(entry)
                removedCount += 1
            } catch {
                print("Error removing seed entry \(entry.id): \(error.localizedDescription)")
            }
        }
        
        await MainActor.run {
            cleanupSuccessMessage = "Successfully removed \(removedCount) demo entries from both local storage and iCloud."
            showCleanupSuccess = true
            isCleaningUp = false
        }
    }
    
    private func updateTimes() async {
        let nextTime = await getNextWritingTime()
        print("Debug: nextWritingTime = \(String(describing: nextTime))")
        
        await MainActor.run {
            nextWritingTime = nextTime
        }
    }
    
    private func getNextWritingTime() async -> Date? {
        if disableWritingLockout { return nil }
        
        let hasEntry = viewModel.accessEntryStore.hasDailyHabitEntryForToday()
        if !hasEntry {
            // If the user hasn't written today, they can write now
            return nil
        }
        
        // If they've already written today, the next writing time is tomorrow at midnight
        let calendar = Calendar.current
        let now = Date()
        guard let tomorrow = calendar.date(byAdding: .day, value: 1, to: now),
              let nextMidnight = calendar.date(bySettingHour: 0, minute: 0, second: 0, of: tomorrow) else {
            return nil
        }
        return nextMidnight
    }
    
    private func resetAppData() async {
        await MainActor.run {
            NotificationCenter.default.post(name: Notification.Name("AppDataReset"), object: nil)
        }
        await promptManager.clearPrompts()
        await MainActor.run {
            showResetSuccess = true
        }
    }
    
    private func removeDuplicateEntries() async {
        isCleaningUp = true
        
        // Group entries by content to find duplicates
        var contentGroups: [String: [WritingEntry]] = [:]
        let calendarCache = Calendar.current
        
        // Find duplicate entries
        for entry in viewModel.entries {
            // Create a composite key from content, prompt and date
            let dateString = calendarCache.dateComponents([.year, .month, .day], from: entry.date).description
            let compositeKey = "\(entry.content)_\(entry.prompt)_\(dateString)"
            
            if contentGroups[compositeKey] == nil {
                contentGroups[compositeKey] = [entry]
            } else {
                contentGroups[compositeKey]!.append(entry)
            }
        }
        
        // Find groups with duplicates
        let duplicateGroups = contentGroups.filter { $0.value.count > 1 }
        
        if duplicateGroups.isEmpty {
            await MainActor.run {
                cleanupSuccessMessage = "No duplicate entries found."
                showCleanupSuccess = true
                isCleaningUp = false
            }
            return
        }
        
        // Keep only one entry from each duplicate group
        var removedCount = 0
        for (_, group) in duplicateGroups {
            // Keep the first entry, remove the rest
            for i in 1..<group.count {
                // Remove from iCloud
                do {
                    try await CloudKitManager.shared.deleteEntry(group[i])
                    // Remove from local store
                    await viewModel.deleteEntry(group[i])
                    removedCount += 1
                } catch {
                    print("Error removing duplicate entry \(group[i].id): \(error.localizedDescription)")
                }
            }
        }
        
        await MainActor.run {
            cleanupSuccessMessage = "Successfully removed \(removedCount) duplicate entries."
            showCleanupSuccess = true
            isCleaningUp = false
        }
    }
    
    private func sendTestNotification(in seconds: Int) {
        let content = UNMutableNotificationContent()
        content.title = "Test Notification"
        content.body = "This is a test notification from Meanwhile. If you see this, notifications are working!"
        content.sound = .default
        
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(seconds), repeats: false)
        // Use a unique identifier for each test notification based on the time
        let identifier = "testNotification-\(seconds)-\(Date().timeIntervalSince1970)"
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
        
        UNUserNotificationCenter.current().add(request) { error in
            DispatchQueue.main.async {
                if let error = error {
                    self.testNotificationMessage = "Error scheduling notification: \(error.localizedDescription)"
                } else {
                    self.testNotificationMessage = "Test notification scheduled successfully! You should receive it in \(seconds) seconds. Please ensure your app is in the background or lock your screen to see the notification."
                }
                self.showTestNotificationAlert = true
            }
        }
    }
    
    private func testDailyReminder() {
        // For testing, create a notification that will show after 10 seconds
        // but using the same format as the daily reminder
        
        let content = UNMutableNotificationContent()
        content.title = "It's Writing Time!"
        content.body = "Remember to take a moment to write in your journal today."
        content.sound = .default
        
        // Use time interval trigger for immediate testing
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 10, repeats: false)
        let request = UNNotificationRequest(
            identifier: "dailyWritingReminderTest",
            content: content,
            trigger: trigger
        )
        
        // Cancel any existing daily reminders first to avoid confusion
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["dailyWritingReminder"])
        
        // Schedule the test notification
        UNUserNotificationCenter.current().add(request) { error in
            DispatchQueue.main.async {
                if let error = error {
                    self.testNotificationMessage = "Error scheduling daily reminder test: \(error.localizedDescription)"
                } else {
                    self.testNotificationMessage = "Daily reminder test scheduled for 10 seconds from now. Please ensure your app is in the background to see the notification."
                }
                self.showTestNotificationAlert = true
            }
        }
        
        // Reset the actual reminder after 15 seconds
        DispatchQueue.main.asyncAfter(deadline: .now() + 15) {
            // Restore the original reminder settings
            if let reminderTimeString = UserDefaults.standard.string(forKey: "reminderTime"),
               let reminderEnabled = UserDefaults.standard.object(forKey: "reminderEnabled") as? Bool {
                // Create formatter
                let formatter = DateFormatter()
                formatter.dateFormat = "HH:mm"
                
                if let reminderTime = formatter.date(from: reminderTimeString) {
                    NotificationManager.shared.scheduleDailyReminder(at: reminderTime, enabled: reminderEnabled)
                }
            }
        }
    }
    
    private func checkNotificationPermissions() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                var statusMessage = "Unknown"
                
                switch settings.authorizationStatus {
                case .authorized:
                    statusMessage = "Authorized"
                case .denied:
                    statusMessage = "Denied"
                case .notDetermined:
                    statusMessage = "Not Determined"
                case .provisional:
                    statusMessage = "Provisional"
                case .ephemeral:
                    statusMessage = "Ephemeral"
                @unknown default:
                    statusMessage = "Unknown"
                }
                
                let alert = UIAlertController(
                    title: "Notification Status",
                    message: "Authorization: \(statusMessage)\nAlert: \(settings.alertSetting.rawValue)\nSound: \(settings.soundSetting.rawValue)\nBadge: \(settings.badgeSetting.rawValue)",
                    preferredStyle: .alert
                )
                alert.addAction(UIAlertAction(title: "OK", style: .default))
                
                if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                   let rootViewController = windowScene.windows.first?.rootViewController {
                    rootViewController.present(alert, animated: true)
                }
            }
        }
    }
    
    private func requestNotificationPermissions() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, error in
            DispatchQueue.main.async {
                let status = granted ? "granted" : "denied"
                let errorMsg = error?.localizedDescription ?? "None"
                
                let alert = UIAlertController(
                    title: "Permission \(status)",
                    message: "Error: \(errorMsg)",
                    preferredStyle: .alert
                )
                alert.addAction(UIAlertAction(title: "OK", style: .default))
                
                if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                   let rootViewController = windowScene.windows.first?.rootViewController {
                    rootViewController.present(alert, animated: true)
                }
            }
        }
    }
    
    private func listPendingNotifications() {
        UNUserNotificationCenter.current().getPendingNotificationRequests { requests in
            DispatchQueue.main.async {
                if requests.isEmpty {
                    self.testNotificationMessage = "No pending notifications found."
                } else {
                    var message = "Pending Notifications:\n"
                    for (index, request) in requests.enumerated() {
                        let triggerInfo: String
                        
                        if let trigger = request.trigger as? UNTimeIntervalNotificationTrigger {
                            let nextTriggerDate = trigger.nextTriggerDate()?.description ?? "unknown"
                            triggerInfo = "Time Interval: \(trigger.timeInterval) sec, Next: \(nextTriggerDate)"
                        } else if let trigger = request.trigger as? UNCalendarNotificationTrigger {
                            let nextTriggerDate = trigger.nextTriggerDate()?.description ?? "unknown"
                            triggerInfo = "Calendar: \(trigger.dateComponents), Next: \(nextTriggerDate)"
                        } else {
                            triggerInfo = "Unknown trigger type"
                        }
                        
                        message += "\n\(index+1). ID: \(request.identifier)\nTitle: \(request.content.title)\nTrigger: \(triggerInfo)\n"
                    }
                    self.testNotificationMessage = message
                }
                self.showTestNotificationAlert = true
            }
        }
    }
}

struct DatePickerView: View {
    @Binding var debugDateOverride: Date?
    @Binding var showingDatePicker: Bool
    
    var body: some View {
        NavigationView {
            DatePicker(
                "Select Date",
                selection: Binding(
                    get: { debugDateOverride ?? Date() },
                    set: { newValue in
                        debugDateOverride = newValue
                        UserDefaults.standard.set(newValue, forKey: "debugDateOverride")
                    }
                ),
                displayedComponents: .date
            )
            .datePickerStyle(.graphical)
            .navigationTitle("Select Debug Date")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        showingDatePicker = false
                    }
                }
            }
        }
    }
}

struct DevelopmentSettingsView_Previews: PreviewProvider {
    static var previews: some View {
        DevelopmentSettingsView(viewModel: WritingViewModel())
    }
}

// MARK: - Notification Test View
struct NotificationTestView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var showTestNotificationAlert: Bool
    @Binding var testNotificationMessage: String
    @EnvironmentObject var themeManager: ThemeManager
    
    var body: some View {
        NavigationView {
            List {
                Section(header: Text("Quick Tests")) {
                    Button(action: {
                        sendTestNotification(in: 5)
                        dismiss()
                    }) {
                        HStack {
                            Image(systemName: "bell.badge.fill")
                            Text("Test Notification (5 sec)")
                        }
                    }
                    
                    Button(action: {
                        sendTestNotification(in: 30)
                        dismiss()
                    }) {
                        HStack {
                            Image(systemName: "bell.fill")
                            Text("Test Notification (30 sec)")
                        }
                    }
                }
                
                Section(header: Text("Daily Reminder Tests")) {
                    Button(action: {
                        testDailyReminder()
                        dismiss()
                    }) {
                        HStack {
                            Image(systemName: "calendar.badge.clock")
                            Text("Test Daily Reminder (10 sec)")
                        }
                    }
                }
                
                Section(header: Text("Notification Management")) {
                    Button(action: {
                        listPendingNotifications()
                        dismiss()
                    }) {
                        HStack {
                            Image(systemName: "list.bullet")
                            Text("List Pending Notifications")
                        }
                    }
                }
            }
            .navigationTitle("Test Notifications")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    private func sendTestNotification(in seconds: TimeInterval) {
        let content = UNMutableNotificationContent()
        content.title = "Test Notification"
        content.body = "This is a test notification from Meanwhile (after \(Int(seconds)) seconds)"
        content.sound = .default
        
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)
        let request = UNNotificationRequest(identifier: "testNotification", content: content, trigger: trigger)
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                testNotificationMessage = "Error scheduling notification: \(error.localizedDescription)"
                showTestNotificationAlert = true
            } else {
                testNotificationMessage = "Test notification scheduled for \(Int(seconds)) seconds from now"
                showTestNotificationAlert = true
            }
        }
    }
    
    private func testDailyReminder() {
        let content = UNMutableNotificationContent()
        content.title = "Daily Writing Reminder"
        content.body = "Don't forget to write today! Test reminder (10 sec delay)"
        content.sound = .default
        
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 10, repeats: false)
        let request = UNNotificationRequest(identifier: "testDailyReminder", content: content, trigger: trigger)
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                testNotificationMessage = "Error scheduling reminder: \(error.localizedDescription)"
                showTestNotificationAlert = true
            } else {
                testNotificationMessage = "Test daily reminder scheduled for 10 seconds from now"
                showTestNotificationAlert = true
            }
        }
    }
    
    private func listPendingNotifications() {
        UNUserNotificationCenter.current().getPendingNotificationRequests { requests in
            let notificationsList = requests.map { "• \($0.identifier)" }.joined(separator: "\n")
            let message = requests.isEmpty ? 
                "No pending notifications found." : 
                "Pending notifications:\n\(notificationsList)"
            
            testNotificationMessage = message
            showTestNotificationAlert = true
        }
    }
}

// MARK: - Micro-Celebration Tester View
struct MicroCelebrationTesterView: View {
    @State private var selectedWordCount: Int = 100
    @State private var showCelebration: Bool = false
    @State private var celebrationWordCount: Int = 100
    @EnvironmentObject var themeManager: ThemeManager
    
    let milestones = [100, 250, 500, 750, 1000]
    
    var body: some View {
        ZStack {
            themeManager.currentTheme.background.ignoresSafeArea()
            
            VStack(spacing: 20) {
                Text("Test Micro-Celebrations")
                    .font(.headline)
                    .padding(.top)
                
                // Word count selection
                Picker("Select Word Count", selection: $selectedWordCount) {
                    ForEach(milestones, id: \.self) { count in
                        Text("\(count) words").tag(count)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                
                // Button to trigger celebration
                Button(action: {
                    celebrationWordCount = selectedWordCount
                    showCelebration.toggle()
                }) {
                    Text("Show Celebration")
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(themeManager.currentTheme.accent)
                        .foregroundColor(.white)
                        .cornerRadius(10)
                        .padding(.horizontal)
                }
                
                Spacer()
                
                // Preview area
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(themeManager.currentTheme.callout)
                        .frame(height: 300)
                        .shadow(radius: 5)
                    
                    if !showCelebration {
                        Text("Press the button to see the celebration")
                            .foregroundColor(themeManager.currentTheme.subtitle)
                    }
                    
                    // This is a trick - we create a new MicroCelebration each time
                    // the showCelebration state changes, forcing it to animate
                    if showCelebration {
                        MicroCelebration(wordCount: celebrationWordCount)
                            .id(UUID()) // Force a new instance each time
                    }
                }
                .padding()
                
                Spacer()
                
                // Explanation
                VStack(alignment: .leading, spacing: 8) {
                    Text("About Micro-Celebrations")
                        .font(.headline)
                        .foregroundColor(themeManager.currentTheme.title)
                    
                    Text("Micro-celebrations appear automatically when you reach certain word count milestones (100, 250, 500, 750, and 1000 words) while writing. You should see colorful particles and a congratulatory message.")
                        .font(.caption)
                        .foregroundColor(themeManager.currentTheme.subtitle)
                    
                    Text("If you don't see anything, try selecting a different word count or viewing this in light mode.")
                        .font(.caption)
                        .foregroundColor(themeManager.currentTheme.subtitle)
                        .padding(.top, 4)
                }
                .padding()
                .background(themeManager.currentTheme.callout)
                .cornerRadius(10)
                .padding(.horizontal)
                .padding(.bottom)
            }
        }
        .navigationTitle("Micro-Celebrations")
        .preferredColorScheme(themeManager.currentTheme.preferredColorScheme) // Match app theme
    }
}

// MARK: - Achievement Toast Tester View
struct AchievementToastTesterView: View {
    @EnvironmentObject var themeManager: ThemeManager
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Text("Test Achievement Toasts")
                    .font(.headline)
                    .padding(.top)
                
                // Test multiple toasts at once
                Button(action: {
                    // Show multiple achievement toasts at once
                    showMultipleToasts()
                }) {
                    Text("Test Multiple Toasts")
                        .font(.headline)
                        .foregroundColor(.white)
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(themeManager.currentTheme.accent)
                        .cornerRadius(10)
                }
                .padding(.horizontal)
                
                // Streak Milestones
                Section {
                    Text("Streak Milestones")
                        .font(.title3)
                        .foregroundColor(themeManager.currentTheme.text)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        ForEach(WritingMilestone.streakMilestones) { milestone in
                            achievementButton(milestone)
                        }
                    }
                }
                .padding()
                
                // Lifetime Milestones
                Section {
                    Text("Lifetime Milestones")
                        .font(.title3)
                        .foregroundColor(themeManager.currentTheme.text)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        ForEach(WritingMilestone.lifetimeMilestones) { milestone in
                            achievementButton(milestone)
                        }
                    }
                }
                .padding()
                
                // Special Achievements
                Section {
                    Text("Special Achievements")
                        .font(.title3)
                        .foregroundColor(themeManager.currentTheme.text)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        ForEach(AchievementsManager.specialAchievements) { milestone in
                            achievementButton(milestone)
                        }
                    }
                }
                .padding()
            }
            .padding(.bottom)
        }
        .background(themeManager.currentTheme.background)
        .navigationTitle("Test Achievement Toasts")
    }
    
    private func showMultipleToasts() {
        // Show 5 different achievement toasts in succession
        let achievements = [
            WritingMilestone.streakMilestones.first!,
            WritingMilestone.lifetimeMilestones.first!,
            AchievementsManager.specialAchievements.first!,
            WritingMilestone.streakMilestones[1],
            WritingMilestone.lifetimeMilestones[1]
        ]
        
        // Show them with a slight delay between each
        for (index, achievement) in achievements.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(index) * 0.5) {
                ToastManager.shared.showAchievementToast(milestone: achievement)
            }
        }
    }
    
    private func achievementButton(_ milestone: WritingMilestone) -> some View {
        Button(action: {
            ToastManager.shared.showAchievementToast(milestone: milestone)
        }) {
            HStack {
                Image(systemName: milestone.iconName)
                    .foregroundColor(themeManager.currentTheme.accent)
                
                VStack(alignment: .leading) {
                    Text(milestone.name)
                        .font(.headline)
                        .foregroundColor(themeManager.currentTheme.text)
                    
                    Text(milestone.description)
                        .font(.caption)
                        .foregroundColor(themeManager.currentTheme.subtitle)
                        .lineLimit(1)
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(themeManager.currentTheme.elementBackground)
            .cornerRadius(8)
        }
    }
}
