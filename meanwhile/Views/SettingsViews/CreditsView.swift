import SwiftUI

struct CreditsView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @State private var iconTapCount = 0
    @State private var showingPinEntry = false
    @State private var enteredPin = ""
    @State private var navigateToDevSettings = false
    @State private var pinError = false // Optional: To show an error

    // Define the developer PIN here
    private let developerPin = "549969" // CHANGE THIS PIN if desired

    // Computed property to get the app icon (Updated with fallback logic)
    private var appIcon: UIImage? {
        // Attempt 0: Try loading the icon by the name of the app
        if let icon = UIImage(named: "meanwhile") {
            print("✅ Loaded icon via app name: meanwhile")
            return icon
        }
        
        // Try loading the icon by the name used in the project settings
        if let icon = UIImage(named: "DisplayAppIcon") {
            print("✅ Loaded icon via DisplayAppIcon")
            return icon
        }
        
        // Attempt 1: Check CFBundleIconFiles (Array)
        if let icons = Bundle.main.infoDictionary?["CFBundleIcons"] as? [String: Any],
           let primaryIcon = icons["CFBundlePrimaryIcon"] as? [String: Any],
           let iconFiles = primaryIcon["CFBundleIconFiles"] as? [String],
           let lastIconName = iconFiles.last,
           let icon = UIImage(named: lastIconName) {
            print("✅ Loaded icon via CFBundleIconFiles: \(lastIconName)")
            return icon
        }

        // Attempt 2: Check CFBundleIconName (String)
        if let icons = Bundle.main.infoDictionary?["CFBundleIcons"] as? [String: Any],
           let primaryIcon = icons["CFBundlePrimaryIcon"] as? [String: Any],
           let iconName = primaryIcon["CFBundleIconName"] as? String,
           let icon = UIImage(named: iconName) {
             print("✅ Loaded icon via CFBundleIconName: \(iconName)")
             return icon
        }
        
        // Attempt 3: Try loading from Assets directly
        if let icon = UIImage(named: "meanwhile_logo_2") {
            print("✅ Loaded icon directly from assets: meanwhile_logo_2")
            return icon
        }

        // Debug info about the app icon
        if let icons = Bundle.main.infoDictionary?["CFBundleIcons"] as? [String: Any] {
            print("📱 CFBundleIcons found: \(icons)")
            if let primaryIcon = icons["CFBundlePrimaryIcon"] as? [String: Any] {
                print("📱 Primary icon info: \(primaryIcon)")
            }
        } else {
            print("❌ No CFBundleIcons found in Info.plist")
        }
        
        // If all attempts fail
        print("❌ Error: Could not find/load app icon via any method")
        return nil
    }

    var body: some View {
        // Ensure NavigationStack or NavigationView exists in the parent hierarchy
        // Add hidden NavigationLink for programmatic navigation
        NavigationLink(
            destination: DevelopmentSettingsView().environmentObject(themeManager),
            isActive: $navigateToDevSettings
        ) { EmptyView() }.hidden().frame(width: 0, height: 0)

        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Credits")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundColor(themeManager.effectiveTheme.title)
                    .padding(.bottom)

                // Created and Developed By
                Text("Created and Developed by")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundColor(themeManager.effectiveTheme.title)
                Text("Infinity Trigger")
                    .foregroundColor(themeManager.effectiveTheme.text)
                    .padding(.bottom)

                // Development Team
                Text("Development Team")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundColor(themeManager.effectiveTheme.title)
                VStack(alignment: .leading) {
                    Text("Tracy Lavizzo")
                    Text("Design Consultant")
                        .font(.caption)
                        .foregroundColor(themeManager.effectiveTheme.subtitle)
                    Text("Joe Reeve")
                        .padding(.top, 4)
                    Text("Technical Consultant")
                        .font(.caption)
                        .foregroundColor(themeManager.effectiveTheme.subtitle)
                    Text("Jésus Rivera")
                        .padding(.top, 4)
                    Text("Technical Consultant")
                        .font(.caption)
                        .foregroundColor(themeManager.effectiveTheme.subtitle)
                }
                .foregroundColor(themeManager.effectiveTheme.text)
                .padding(.bottom)

                // Special Thanks
                Text("Special Thanks")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundColor(themeManager.effectiveTheme.title)
                VStack(alignment: .leading) {
                    Text("William Brammer")
                    Text("Alpha Testing / Feature Ideation")
                        .font(.caption)
                        .foregroundColor(themeManager.effectiveTheme.subtitle)
                    Text("Kayleigh O'Neill")
                         .padding(.top, 4)
                    Text("Alpha Testing / Feature Ideation")
                        .font(.caption)
                        .foregroundColor(themeManager.effectiveTheme.subtitle)
                }
                .foregroundColor(themeManager.effectiveTheme.text)
                .padding(.bottom)

                Spacer()

                // App Icon Tappable Area
                // Use the computed property appIcon
                Group {
                    if let icon = appIcon {
                        Image(uiImage: icon)
                            .resizable()
                    } else {
                        // Fallback system image if icon loading fails
                        Image(systemName: "app.dashed") // Placeholder icon
                            .resizable()
                            .foregroundColor(themeManager.effectiveTheme.subtitle) // Style the placeholder
                    }
                }
                .scaledToFit()
                .frame(width: 50, height: 50) // Adjust size as needed
                .cornerRadius(8)
                .onTapGesture {
                    iconTapCount += 1
                    if iconTapCount >= 7 {
                        iconTapCount = 0 // Reset count
                        pinError = false // Reset error state
                        enteredPin = "" // Clear previous entry
                        showingPinEntry = true // Show PIN sheet
                    }
                }
                .padding(.vertical) // Add some space around the icon
                .frame(maxWidth: .infinity, alignment: .center) // Center the icon

                // Copyright Notice
                Text("© 2025 Trigger Infinity. All Rights Reserved.")
                     .font(.footnote)
                     .foregroundColor(themeManager.effectiveTheme.subtitle)
                     .padding(.top)
            }
            .padding()
        }
        .background(themeManager.effectiveTheme.background.ignoresSafeArea())
        .navigationTitle("Credits")
        .navigationBarTitleDisplayMode(.inline)
        // PIN Entry Sheet
        .sheet(isPresented: $showingPinEntry) {
            pinEntrySheetView()
        }
    }

    // Extracted view for the PIN entry sheet content
    @ViewBuilder
    private func pinEntrySheetView() -> some View {
        NavigationView { // Embed in NavigationView for Title/BarItems
            VStack(spacing: 20) {
                Text("Developer Access")
                    .font(.headline)

                if pinError {
                     Text("Incorrect PIN. Try again.")
                         .foregroundColor(.red)
                         .font(.footnote)
                 }

                SecureField("Enter PIN", text: $enteredPin)
                    .keyboardType(.numberPad)
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
                    .multilineTextAlignment(.center)

                HStack {
                    Button("Cancel") {
                        showingPinEntry = false
                        pinError = false
                    }
                    .padding()
                    .buttonStyle(.bordered)

                    Button("Submit") {
                        if enteredPin == developerPin {
                            showingPinEntry = false
                            pinError = false
                            // Trigger navigation AFTER sheet dismisses slightly
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                                navigateToDevSettings = true
                            }
                        } else {
                            // Handle incorrect PIN
                            pinError = true
                            enteredPin = "" // Clear incorrect PIN
                        }
                    }
                    .padding()
                    .buttonStyle(.borderedProminent)
                    .disabled(enteredPin.isEmpty) // Disable if no PIN entered
                }
            }
            .padding()
            .navigationTitle("Enter PIN")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        showingPinEntry = false
                        pinError = false
                    }
                }
            }
        }
        // Set presentation detents if desired (iOS 15+)
        // .presentationDetents([.medium])
    }
}

#Preview {
    NavigationView {
        CreditsView()
            .environmentObject(ThemeManager.shared)
    }
} 