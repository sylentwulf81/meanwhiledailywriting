import SwiftUI
import UserNotifications
import CloudKit

struct PromptTesterView: View {
    @State private var selectedGenre: PromptGenre = .basic
    @State private var prompt: String = ""
    @State private var isGenerating = false
    @State private var errorMessage: String? = nil
    @State private var showCopyConfirmation = false
    @State private var promptHistory: [(text: String, source: PromptSource)] = []
    @State private var promptSource: PromptSource = .local
    @State private var isLoadingShared = false
    @State private var sharedPrompts: [String] = []
    @State private var lastGenerationTime: Date?
    @State private var remainingCooldown: TimeInterval = 0
    @State private var showLimitAlert = false
    @State private var canUseAI: Bool = true
    @State private var aiUsageString: String = "0/5"
    private let generationCooldown: TimeInterval = 300 // 5 minutes cooldown
    @EnvironmentObject var themeManager: ThemeManager
    @ObservedObject private var limitManager = DeepSeekLimitManager.shared
    
    private let localGenerator = LocalPromptGenerator.shared
    private let cloudKitManager = CloudKitManager.shared
    
    var body: some View {
        Form {
            Section(header: Text("Prompt Generator Test")) {
                Picker("Genre", selection: $selectedGenre) {
                    ForEach(PromptGenre.allCases, id: \.self) { genre in
                        Text(genre.rawValue).tag(genre)
                    }
                }
                .pickerStyle(.menu)
                
                // AI Prompt Usage Counter
                if selectedGenre == .dreamy {
                    HStack {
                        Image(systemName: "bolt.fill")
                            .foregroundColor(canUseAI ? .blue : .red)
                        Text("AI Prompts: \(aiUsageString)")
                            .foregroundColor(.secondary)
                        Spacer()
                        Text(canUseAI ? "Available" : "Limit Reached")
                            .font(.caption)
                            .foregroundColor(canUseAI ? .green : .red)
                    }
                    .padding(.vertical, 4)
                }
                
                // Simplified condition: Check if lastGenerationTime is non-nil and cooldown > 0
                if lastGenerationTime != nil && remainingCooldown > 0 {
                    HStack {
                        Image(systemName: "timer")
                        Text("Next generation available in: \(Int(remainingCooldown))s")
                            .foregroundColor(.secondary)
                    }
                }
                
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
                    .background(canGenerate ? themeManager.currentTheme.accent : Color.gray)
                    .foregroundColor(.white)
                    .cornerRadius(10)
                }
                .disabled(!canGenerate)
                .buttonStyle(.plain)
                
                if let error = errorMessage {
                    Text(error)
                        .foregroundColor(.red)
                        .font(.caption)
                }
            }
            
            Section(header: Text("Shared Prompts")) {
                Button(action: { Task { await loadSharedPrompts() } }) {
                    HStack {
                        if isLoadingShared {
                            ProgressView()
                                .progressViewStyle(.circular)
                        } else {
                            Image(systemName: "arrow.triangle.2.circlepath")
                            Text("Load Shared Prompts")
                        }
                    }
                }
                
                ForEach(sharedPrompts, id: \.self) { sharedPrompt in
                    VStack(alignment: .leading) {
                        Text(sharedPrompt)
                            .font(.body)
                        Button("Use This Prompt") {
                            Task {
                                await useSharedPrompt(sharedPrompt)
                            }
                        }
                        .font(.caption)
                        .foregroundColor(themeManager.currentTheme.accent)
                    }
                    .padding(.vertical, 4)
                }
            }
            
            if !prompt.isEmpty {
                Section(header: Text("Current Prompt")) {
                    PromptView(prompt: $prompt,
                             showCopyConfirmation: $showCopyConfirmation,
                             promptSource: promptSource)
                }
            }
            
            if !promptHistory.isEmpty {
                Section(header: Text("History")) {
                    ForEach(promptHistory, id: \.text) { historyItem in
                        VStack(alignment: .leading) {
                            Text(historyItem.text)
                                .padding()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.secondary.opacity(0.1))
                            .cornerRadius(8)
                            
                            // Show prompt source
                            Text(historyItem.source == .ai ? "(AI Generated)" : "(Local Library)")
                                .font(.caption)
                                .foregroundColor(historyItem.source == .ai ? .blue : .secondary)
                                .padding(.leading)
                        }
                    }
                }
            }
        }
        .onAppear {
            startCooldownTimer()
            updateAIState()
        }
        .onChange(of: selectedGenre) { _, _ in
            updateAIState()
        }
        .alert("AI Prompt Limit Reached", isPresented: $showLimitAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("You've reached the daily limit of 5 AI-generated prompts. The system will now use locally generated prompts to prevent API overuse. Your limit will reset tomorrow.")
        }
    }
    
    private func updateAIState() {
        Task {
            // Get values from the limitManager
            var canGenerate: Bool = false
            var usageString: String = "0/0"
            
            // Execute this on the main actor to avoid concurrency issues
            await MainActor.run {
                canGenerate = limitManager.canGenerateAIPrompt()
                usageString = limitManager.getUsageString()
            }
            
            // Update UI state on main actor
            await MainActor.run {
                self.canUseAI = canGenerate
                self.aiUsageString = usageString
                
                // Force view update - sometimes SwiftUI needs a nudge
                if selectedGenre == .dreamy {
                    // This creates a small state change to ensure view refresh
                    let temp = self.prompt
                    self.prompt = ""
                    // Display back immediately to avoid flicker
                    self.prompt = temp
                }
            }
        }
    }
    
    private var canGenerate: Bool {
        guard let lastGen = lastGenerationTime else { return true }
        return Date().timeIntervalSince(lastGen) >= generationCooldown
    }
    
    private func startCooldownTimer() {
        Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            if let lastGen = lastGenerationTime {
                let elapsed = Date().timeIntervalSince(lastGen)
                if elapsed < generationCooldown {
                    remainingCooldown = generationCooldown - elapsed
                } else {
                    remainingCooldown = 0
                }
            }
        }
    }
    
    private func generatePrompt() async {
        guard canGenerate else {
            errorMessage = "Please wait for the cooldown period to end"
            return
        }
        
        await MainActor.run {
            isGenerating = true
            errorMessage = nil
            prompt = ""
        }
        
        do {
            // Special handling for Dreamy genre - prioritize AI generation for testing
            if selectedGenre == .dreamy {
                // Check AI availability outside of view update cycle
                let localCanUseAI = limitManager.canGenerateAIPrompt()
                
                // Cache the result for UI display
                await MainActor.run {
                    canUseAI = localCanUseAI
                }
                
                if localCanUseAI {
                    // Try to generate a new AI prompt directly
                    let generatedPrompt = await localGenerator.generatePrompt(for: selectedGenre)
                    
                    await MainActor.run {
                        if !generatedPrompt.text.isEmpty {
                            prompt = generatedPrompt.text
                            promptSource = generatedPrompt.source
                            promptHistory.insert((text: generatedPrompt.text, source: generatedPrompt.source), at: 0)
                            if promptHistory.count > 10 {
                                promptHistory.removeLast()
                            }
                            lastGenerationTime = Date()
                        }
                        isGenerating = false
                    }
                    
                    // Update AI state after generation
                    updateAIState()
                    
                    // Share AI-generated prompt to help build the database
                    if generatedPrompt.source == .ai {
                        do {
                            try await cloudKitManager.saveSharedPrompt(generatedPrompt.text, genre: selectedGenre)
                        } catch {
                            print("Failed to share AI prompt: \(error.localizedDescription)")
                        }
                    }
                    
                    return
                } else {
                    // If AI limit reached, use local fallback
                    await generateLocalFallbackPrompt()
                    return
                }
            }
            
            // For non-Dreamy genres, try to get a shared prompt first 
            let sharedPrompt: String?
            do {
                sharedPrompt = try await cloudKitManager.fetchSharedPrompts(for: selectedGenre, limit: 1).first
            } catch {
                sharedPrompt = nil
            }
            
            if let sharedPrompt = sharedPrompt {
                await MainActor.run {
                    prompt = sharedPrompt
                    promptSource = .local
                    promptHistory.insert((text: sharedPrompt, source: .local), at: 0)
                    if promptHistory.count > 10 {
                        promptHistory.removeLast()
                    }
                    isGenerating = false
                }
                
                // Increment usage count
                do {
                    try await cloudKitManager.incrementPromptUsage(sharedPrompt)
                } catch {
                    // Log error but continue - this is a non-critical operation
                    print("Failed to increment prompt usage: \(error.localizedDescription)")
                    // Don't show error to user as getting the prompt still succeeded
                }
                return
            }
            
            // If no shared prompt available, generate new one
            let generatedPrompt = await localGenerator.generatePrompt(for: selectedGenre)
            
            await MainActor.run {
                if !generatedPrompt.text.isEmpty {
                    prompt = generatedPrompt.text
                    promptSource = generatedPrompt.source
                    promptHistory.insert((text: generatedPrompt.text, source: generatedPrompt.source), at: 0)
                    if promptHistory.count > 10 {
                        promptHistory.removeLast()
                    }
                    lastGenerationTime = Date()
                }
                isGenerating = false
            }
            
            // Update AI state after generation
            updateAIState()
            
            // Only share AI-generated prompts
            if generatedPrompt.source == .ai {
                do {
                    try await cloudKitManager.saveSharedPrompt(generatedPrompt.text, genre: selectedGenre)
                } catch {
                    print("Failed to share AI prompt: \(error.localizedDescription)")
                    // This is non-critical - the prompt was still generated
                    // Optionally show a non-intrusive message that sharing failed
                }
            }
            
        } catch {
            await MainActor.run {
                let errorStr = error.localizedDescription
                
                // Special handling for AI limit reached
                if errorStr.contains("Daily API limit reached") {
                    // Try again with local prompt
                    Task {
                        await generateLocalFallbackPrompt()
                    }
                } else {
                    errorMessage = "Failed to generate prompt: \(errorStr)"
                    isGenerating = false
                }
            }
            
            // Update AI state after error
            updateAIState()
        }
    }
    
    private func generateLocalFallbackPrompt() async {
        // This is called when the AI limit is reached to fallback to local prompts
        if let localPrompt = await localGenerator.generateLocalPromptFallback(for: selectedGenre) {
            await MainActor.run {
                prompt = localPrompt.text
                promptSource = .local
                promptHistory.insert((text: localPrompt.text, source: .local), at: 0)
                if promptHistory.count > 10 {
                    promptHistory.removeLast()
                }
                lastGenerationTime = Date()
                
                // Always show the limit alert when using local fallback for Dreamy
                if selectedGenre == .dreamy {
                    showLimitAlert = true
                }
                
                isGenerating = false
                // Ensure UI state reflects AI limit reached
                canUseAI = false
            }
            
            // Update AI state to ensure it's current
            updateAIState()
            
            // Don't share local fallback prompts
        } else {
            await MainActor.run {
                errorMessage = "Failed to generate a fallback prompt"
                isGenerating = false
            }
        }
    }
    
    private func loadSharedPrompts() async {
        await MainActor.run {
            isLoadingShared = true
            errorMessage = nil
        }
        
        do {
            let prompts = try await cloudKitManager.fetchSharedPrompts(for: selectedGenre, limit: 5)
            await MainActor.run {
                sharedPrompts = prompts
                isLoadingShared = false
            }
        } catch {
            await MainActor.run {
                errorMessage = "Failed to load shared prompts: \(error.localizedDescription)"
                isLoadingShared = false
            }
        }
    }
    
    private func useSharedPrompt(_ sharedPrompt: String) async {
        await MainActor.run {
            prompt = sharedPrompt
            promptSource = .local
            promptHistory.insert((text: sharedPrompt, source: .local), at: 0)
            if promptHistory.count > 10 {
                promptHistory.removeLast()
            }
        }
        
        // Increment usage count
        do {
            try await cloudKitManager.incrementPromptUsage(sharedPrompt)
        } catch {
            // Log error but continue - this is non-critical
            print("Failed to increment prompt usage: \(error.localizedDescription)")
        }
    }
}

struct PromptView: View {
    @Binding var prompt: String
    @Binding var showCopyConfirmation: Bool
    let promptSource: PromptSource
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Generated Prompt:")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    switch promptSource {
                    case .ai:
                        Text("(AI Generated)")
                            .font(.caption)
                            .foregroundColor(.blue)
                    case .local:
                        Text("(Local Library)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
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

// MARK: - Habit Testing Section
struct HabitTestingSection: View {
    @Binding var showHabitsResetAlert: Bool
    
    var body: some View {
        Section(header: Text("Habit Testing")) {
            Button(role: .destructive, action: {
                showHabitsResetAlert = true
            }) {
                Label("Reset Habit Data", systemImage: "arrow.counterclockwise")
            }
        }
    }
}

// MARK: - Development Settings View
struct DevelopmentSettingsView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @EnvironmentObject var viewModel: WritingViewModel
    
    // Add AppStorage property wrapper to access the flag
    @AppStorage("developerSettingsEnabled") private var developerSettingsEnabled = false
    
    // Preview mode removed
    @State private var debugDateOverride: Date? = UserDefaults.standard.object(forKey: "debugDateOverride") as? Date
    @AppStorage("disableWritingLockout") private var disableWritingLockout = false
    @State private var showingDatePicker = false
    @State private var showingResetConfirmation = false
    @State private var showResetPromptsExplanation = false
    @State private var showResetSuccess = false
    @State private var nextWritingTime: Date? = nil
    
    // State for cleanup operation
    @State private var isCleaningUp = false
    @State private var showCleanupSuccess = false
    @State private var cleanupSuccessMessage = ""
    
    // Add these state variables with the other @State variables
    @State private var showTestNotificationAlert = false
    @State private var testNotificationMessage = ""
    @State private var showHabitsResetAlert = false
    @State private var showNotificationTestMenu = false
    @State private var showPromptGenerationError = false
    @State private var promptGenerationErrorMessage = ""
    @State private var isSyncingHabits = false
    @State private var showHabitSyncSuccess = false
    @State private var showHabitSyncError = false
    @State private var habitSyncErrorMessage = ""
    
    private let promptManager = PromptManager.shared
    
    var body: some View {
        Form {
            TimerSection(
                nextWritingTime: nextWritingTime,
                disableWritingLockout: disableWritingLockout
            )
            
            // Preview Mode section removed
            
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
                
                Button("Clean Up Duplicate Entries") {
                    Task {
                        await cleanupDuplicateEntries()
                    }
                }
                .disabled(isCleaningUp)
            }
            
            Section(header: Text("Test Features")) {
                NavigationLink(destination: NotificationTestView(showTestNotificationAlert: $showTestNotificationAlert, testNotificationMessage: $testNotificationMessage)) {
                    Label("Test Notifications", systemImage: "bell.fill")
                }
            }
        
            
            Section(header: Text("Data Management")) {
                Button(action: {
                    Task {
                        await syncHabitsData()
                    }
                }) {
                    HStack {
                        Image(systemName: "arrow.triangle.2.circlepath")
                        Text("Force Sync Habit Data")
                        if isSyncingHabits {
                            Spacer()
                            SwiftUI.ProgressView()
                        }
                    }
                }
                .disabled(isSyncingHabits)
            }
            
            HabitTestingSection(showHabitsResetAlert: $showHabitsResetAlert)
        }
        .navigationTitle("Development")
        // Add the onDisappear modifier
        .onDisappear {
            // Hide the developer settings when navigating away
            // Use Task to defer state changes outside of view update cycle
            Task {
                await MainActor.run {
                    developerSettingsEnabled = false
                }
            }
        }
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
            Button("OK") { }
        } message: {
            Text(testNotificationMessage)
        }
        .alert("Reset Habit Data", isPresented: $showHabitsResetAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Reset", role: .destructive) {
                Task {
                    try await HabitsManager.resetAllData()
                }
            }
        } message: {
            Text("This will reset all your habit tracking data including streaks and history. This action cannot be undone.")
        }
        .alert("Sync Complete", isPresented: $showHabitSyncSuccess) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("Habit data has been synchronized successfully.")
        }
        .alert("Sync Error", isPresented: $showHabitSyncError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(habitSyncErrorMessage)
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
        .confirmationDialog("Test Notification", isPresented: $showNotificationTestMenu) {
            Button("Send in 5 seconds") {
                sendTestNotification(in: 5)
            }
            Button("Send in 10 seconds") {
                sendTestNotification(in: 10)
            }
            Button("Send in 30 seconds") {
                sendTestNotification(in: 30)
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("When would you like to receive the test notification?")
        }
    }
    
    // cleanupSeedDataFromCloud function removed
    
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
    
    private func cleanupDuplicateEntries() async {
        isCleaningUp = true
        
        // Group entries by date to find duplicates
        let entries = viewModel.entries
        let entriesByDate = Dictionary(grouping: entries) { entry in
            Calendar.current.startOfDay(for: entry.date)
        }
        
        // Find groups with multiple entries
        let duplicateGroups = entriesByDate.filter { $0.value.count > 1 }
        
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
        var errorCount = 0
        for (_, group) in duplicateGroups {
            // Keep the first entry, remove the rest
            for i in 1..<group.count {
                // Remove from iCloud
                do {
                    try await CloudKitManager.shared.deleteEntry(group[i])
                    // Remove from local store
                    try await viewModel.deleteEntry(group[i])
                    removedCount += 1
                } catch let error as CKError {
                    print("CloudKit error removing duplicate entry \(group[i].id): \(error.localizedDescription)")
                    errorCount += 1
                } catch {
                    print("Error removing duplicate entry \(group[i].id): \(error.localizedDescription)")
                    errorCount += 1
                }
            }
        }
        
        await MainActor.run {
            if errorCount > 0 {
                cleanupSuccessMessage = "Removed \(removedCount) duplicate entries with \(errorCount) errors."
            } else {
                cleanupSuccessMessage = "Successfully removed \(removedCount) duplicate entries."
            }
            showCleanupSuccess = true
            isCleaningUp = false
        }
    }
    
    private func checkAndRequestNotificationPermissions() async {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        
        switch settings.authorizationStatus {
        case .notDetermined:
            do {
                let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
                if granted {
                    await showNotificationOptions()
                } else {
                    testNotificationMessage = "Notification permission denied"
                    showTestNotificationAlert = true
                }
            } catch {
                testNotificationMessage = "Error requesting notification permission: \(error.localizedDescription)"
                showTestNotificationAlert = true
            }
            
        case .denied:
            testNotificationMessage = "Please enable notifications in Settings"
            showTestNotificationAlert = true
            
        case .authorized, .provisional, .ephemeral:
            await showNotificationOptions()
            
        @unknown default:
            testNotificationMessage = "Unknown notification authorization status"
            showTestNotificationAlert = true
        }
    }
    
    private func showNotificationOptions() async {
        await MainActor.run {
            showNotificationTestMenu = true
        }
    }
    
    private func sendTestNotification(in seconds: Int) {
        let content = UNMutableNotificationContent()
        content.title = "Test Notification"
        content.body = "This is a test notification from Meanwhile. If you see this, notifications are working!"
        content.sound = .default
        
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(seconds), repeats: false)
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: trigger)
        
        Task {
            do {
                try await UNUserNotificationCenter.current().add(request)
                await MainActor.run {
                    testNotificationMessage = "Test notification scheduled for \(seconds) seconds from now"
                    showTestNotificationAlert = true
                }
            } catch {
                await MainActor.run {
                    testNotificationMessage = "Error scheduling notification: \(error.localizedDescription)"
                    showTestNotificationAlert = true
                }
            }
        }
    }
    
    private func syncHabitsData() async {
        await MainActor.run {
            isSyncingHabits = true
        }
        
        do {
            try await HabitsManager.forceFullSync()
            await MainActor.run {
                showHabitSyncSuccess = true
            }
        } catch {
            await MainActor.run {
                habitSyncErrorMessage = error.localizedDescription
                showHabitSyncError = true
            }
        }
        
        await MainActor.run {
            isSyncingHabits = false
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
        NavigationStack {
            DevelopmentSettingsView()
                .environmentObject(ThemeManager.shared)
                .environmentObject(WritingViewModel())
        }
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

