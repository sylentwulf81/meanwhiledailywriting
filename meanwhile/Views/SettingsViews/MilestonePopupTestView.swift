import SwiftUI

struct MilestonePopupTestView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @State private var showAlert = false
    @State private var showSheet = false
    @State private var showToast = false
    @State private var selectedMilestone: WritingMilestone?
    @State private var alertMessage = ""
    @State private var toastMessage = ""
    
    var body: some View {
        Form {
            Section(header: Text("Milestone Selection")) {
                Picker("Select Milestone", selection: $selectedMilestone) {
                    Text("Choose a milestone...").tag(nil as WritingMilestone?)
                    ForEach(WritingMilestone.allMilestones) { milestone in
                        Text(milestone.name).tag(milestone as WritingMilestone?)
                    }
                }
                .pickerStyle(.menu)
            }
            
            Section(header: Text("Popup/Alert Testing")) {
                Button("Test Alert Popup") {
                    if let milestone = selectedMilestone {
                        alertMessage = "🎉 Congratulations! You've unlocked: \(milestone.name)"
                        showAlert = true
                    }
                }
                .disabled(selectedMilestone == nil)
                
                Button("Test Sheet Modal") {
                    if let milestone = selectedMilestone {
                        showSheet = true
                    }
                }
                .disabled(selectedMilestone == nil)
                
                Button("Test Toast Notification") {
                    if let milestone = selectedMilestone {
                        toastMessage = "🏆 \(milestone.name) unlocked!"
                        showToast = true
                    }
                }
                .disabled(selectedMilestone == nil)
                
                Button("Test All Popup Types") {
                    if let milestone = selectedMilestone {
                        // Test alert
                        alertMessage = "🎉 Congratulations! You've unlocked: \(milestone.name)"
                        showAlert = true
                        
                        // Test toast after a delay
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                            toastMessage = "🏆 \(milestone.name) unlocked!"
                            showToast = true
                        }
                        
                        // Test sheet after another delay
                        DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
                            showSheet = true
                        }
                    }
                }
                .disabled(selectedMilestone == nil)
            }
            
            Section(header: Text("Quick Test Milestones")) {
                ForEach(WritingMilestone.allMilestones.prefix(5)) { milestone in
                    Button("Test \(milestone.name)") {
                        selectedMilestone = milestone
                        alertMessage = "🎉 Congratulations! You've unlocked: \(milestone.name)"
                        showAlert = true
                    }
                }
            }
            
            if let milestone = selectedMilestone {
                Section(header: Text("Selected Milestone Details")) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Image(systemName: milestone.iconName)
                                .foregroundColor(themeManager.effectiveTheme.accent)
                            Text(milestone.name)
                                .font(.headline)
                        }
                        
                        Text(milestone.description)
                            .font(.subheadline)
                            .foregroundColor(themeManager.effectiveTheme.subtitle)
                        
                        Text("Category: \(milestone.category.rawValue)")
                            .font(.caption)
                            .foregroundColor(themeManager.effectiveTheme.subtitle)
                        
                        if milestone.requirement > 0 {
                            Text("Requirement: \(milestone.requirement)")
                                .font(.caption)
                                .foregroundColor(themeManager.effectiveTheme.subtitle)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .navigationTitle("Milestone Popup Testing")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Milestone Unlocked!", isPresented: $showAlert) {
            Button("OK") { }
        } message: {
            Text(alertMessage)
        }
        .sheet(isPresented: $showSheet) {
            if let milestone = selectedMilestone {
                MilestoneUnlockSheet(milestone: milestone)
            }
        }
        .overlay(
            // Toast notification
            Group {
                if showToast {
                    VStack {
                        Spacer()
                        ToastNotification(message: toastMessage) {
                            withAnimation(.easeInOut(duration: 0.3)) {
                                showToast = false
                            }
                        }
                        .padding(.bottom, 100)
                    }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .animation(.easeInOut(duration: 0.3), value: showToast)
                }
            }
        )
        .onAppear {
            // Set a default milestone if none selected
            if selectedMilestone == nil {
                selectedMilestone = WritingMilestone.allMilestones.first
            }
        }
    }
}

// MARK: - Milestone Unlock Sheet

struct MilestoneUnlockSheet: View {
    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.dismiss) var dismiss
    let milestone: WritingMilestone
    @State private var showConfetti = false
    
    var body: some View {
        ZStack {
            // Background
            themeManager.effectiveTheme.background
                .ignoresSafeArea()
            
            VStack(spacing: 24) {
                // Close button
                HStack {
                    Spacer()
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title2)
                            .foregroundColor(themeManager.effectiveTheme.subtitle)
                    }
                }
                .padding(.horizontal)
                
                Spacer()
                
                // Milestone icon with animation
                Image(systemName: milestone.iconName)
                    .font(.system(size: 80))
                    .foregroundColor(themeManager.effectiveTheme.accent)
                    .scaleEffect(showConfetti ? 1.2 : 1.0)
                    .animation(.spring(response: 0.6, dampingFraction: 0.6), value: showConfetti)
                
                // Title
                Text("🎉 Congratulations! 🎉")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundColor(themeManager.effectiveTheme.text)
                
                Text("You've unlocked:")
                    .font(.title2)
                    .foregroundColor(themeManager.effectiveTheme.subtitle)
                
                Text(milestone.name)
                    .font(.title)
                    .fontWeight(.semibold)
                    .foregroundColor(themeManager.effectiveTheme.accent)
                    .multilineTextAlignment(.center)
                
                Text(milestone.description)
                    .font(.body)
                    .foregroundColor(themeManager.effectiveTheme.subtitle)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                
                // Category badge
                Text(milestone.category.rawValue)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(themeManager.effectiveTheme.accent)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(
                        Capsule()
                            .fill(themeManager.effectiveTheme.accent.opacity(0.1))
                    )
                
                Spacer()
                
                // Action button
                Button("Continue Writing") {
                    dismiss()
                }
                .font(.headline)
                .foregroundColor(.white)
                .padding(.horizontal, 32)
                .padding(.vertical, 16)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(themeManager.effectiveTheme.accent)
                )
                .padding(.bottom, 50)
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.5)) {
                showConfetti = true
            }
        }
    }
}

// MARK: - Toast Notification

struct ToastNotification: View {
    @EnvironmentObject var themeManager: ThemeManager
    let message: String
    let onDismiss: () -> Void
    @State private var isVisible = false
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "trophy.fill")
                .foregroundColor(.yellow)
            
            Text(message)
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(.white)
            
            Spacer()
            
            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .foregroundColor(.white.opacity(0.8))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.black.opacity(0.8))
        )
        .padding(.horizontal)
        .opacity(isVisible ? 1 : 0)
        .offset(y: isVisible ? 0 : 50)
        .onAppear {
            withAnimation(.easeOut(duration: 0.3)) {
                isVisible = true
            }
            
            // Auto-dismiss after 3 seconds
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                withAnimation(.easeIn(duration: 0.3)) {
                    isVisible = false
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    onDismiss()
                }
            }
        }
    }
}

#Preview {
    NavigationView {
        MilestonePopupTestView()
            .environmentObject(ThemeManager())
    }
} 