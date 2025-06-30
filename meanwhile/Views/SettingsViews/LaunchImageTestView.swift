import SwiftUI

struct LaunchImageTestView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @State private var showLaunchImage = false
    @State private var imageScale: CGFloat = 1.0
    @State private var imageOpacity: Double = 1.0
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Header
                Text("Launch Image Test")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(themeManager.effectiveTheme.title)
                    .padding(.top)
                
                // Description
                Text("This tool helps you verify that your launch image is loading correctly. Use it to test different display scenarios.")
                    .foregroundColor(themeManager.effectiveTheme.text)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                
                // Launch Image Display
                VStack(spacing: 16) {
                    Text("Launch Image Preview")
                        .font(.headline)
                        .foregroundColor(themeManager.effectiveTheme.title)
                    
                    if showLaunchImage {
                        Image("LaunchImage")
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(maxWidth: 300, maxHeight: 300)
                            .scaleEffect(imageScale)
                            .opacity(imageOpacity)
                            .animation(.easeInOut(duration: 0.3), value: imageScale)
                            .animation(.easeInOut(duration: 0.3), value: imageOpacity)
                            .background(Color.black)
                            .cornerRadius(12)
                            .shadow(color: .black.opacity(0.3), radius: 8, y: 4)
                    } else {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(themeManager.effectiveTheme.elementBackground)
                            .frame(height: 200)
                            .overlay(
                                Text("Launch image will appear here")
                                    .foregroundColor(themeManager.effectiveTheme.subtitle)
                            )
                    }
                }
                .padding()
                .background(themeManager.effectiveTheme.elementBackground)
                .cornerRadius(12)
                .shadow(color: .black.opacity(0.05), radius: 3, y: 2)
                
                // Controls
                VStack(spacing: 16) {
                    Text("Controls")
                        .font(.headline)
                        .foregroundColor(themeManager.effectiveTheme.title)
                    
                    // Toggle Launch Image
                    Button(action: {
                        withAnimation(.easeInOut(duration: 0.3)) {
                            showLaunchImage.toggle()
                        }
                    }) {
                        HStack {
                            Image(systemName: showLaunchImage ? "eye.slash" : "eye")
                            Text(showLaunchImage ? "Hide Launch Image" : "Show Launch Image")
                        }
                        .foregroundColor(themeManager.effectiveTheme.accent)
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(themeManager.effectiveTheme.elementBackground)
                        .cornerRadius(8)
                    }
                    
                    // Scale Slider
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Scale: \(String(format: "%.1f", imageScale))")
                            .foregroundColor(themeManager.effectiveTheme.text)
                            .font(.caption)
                        
                        Slider(value: $imageScale, in: 0.1...3.0, step: 0.1)
                            .accentColor(themeManager.effectiveTheme.accent)
                    }
                    .padding()
                    .background(themeManager.effectiveTheme.elementBackground)
                    .cornerRadius(8)
                    
                    // Opacity Slider
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Opacity: \(String(format: "%.1f", imageOpacity))")
                            .foregroundColor(themeManager.effectiveTheme.text)
                            .font(.caption)
                        
                        Slider(value: $imageOpacity, in: 0.0...1.0, step: 0.1)
                            .accentColor(themeManager.effectiveTheme.accent)
                    }
                    .padding()
                    .background(themeManager.effectiveTheme.elementBackground)
                    .cornerRadius(8)
                    
                    // Reset Button
                    Button(action: {
                        withAnimation(.easeInOut(duration: 0.3)) {
                            imageScale = 1.0
                            imageOpacity = 1.0
                        }
                    }) {
                        HStack {
                            Image(systemName: "arrow.clockwise")
                            Text("Reset to Default")
                        }
                        .foregroundColor(themeManager.effectiveTheme.accent)
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(themeManager.effectiveTheme.elementBackground)
                        .cornerRadius(8)
                    }
                }
                .padding()
                .background(themeManager.effectiveTheme.elementBackground)
                .cornerRadius(12)
                .shadow(color: .black.opacity(0.05), radius: 3, y: 2)
                
                // Debug Information
                VStack(spacing: 16) {
                    Text("Debug Information")
                        .font(.headline)
                        .foregroundColor(themeManager.effectiveTheme.title)
                    
                    VStack(alignment: .leading, spacing: 8) {
                        DebugInfoRow(label: "Image Name", value: "LaunchImage")
                        DebugInfoRow(label: "Bundle Path", value: Bundle.main.path(forResource: "LaunchImage", ofType: nil) ?? "Not found")
                        DebugInfoRow(label: "Asset Catalog", value: "Assets.xcassets/LaunchImage.imageset")
                        DebugInfoRow(label: "Current Scale", value: String(format: "%.1f", imageScale))
                        DebugInfoRow(label: "Current Opacity", value: String(format: "%.1f", imageOpacity))
                    }
                }
                .padding()
                .background(themeManager.effectiveTheme.elementBackground)
                .cornerRadius(12)
                .shadow(color: .black.opacity(0.05), radius: 3, y: 2)
            }
            .padding()
        }
        .background(themeManager.effectiveTheme.background.ignoresSafeArea())
        .navigationTitle("Launch Image Test")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct DebugInfoRow: View {
    let label: String
    let value: String
    @EnvironmentObject var themeManager: ThemeManager
    
    var body: some View {
        HStack {
            Text(label)
                .foregroundColor(themeManager.effectiveTheme.subtitle)
                .font(.caption)
            Spacer()
            Text(value)
                .foregroundColor(themeManager.effectiveTheme.text)
                .font(.caption)
                .multilineTextAlignment(.trailing)
        }
    }
}

#Preview {
    LaunchImageTestView()
        .environmentObject(ThemeManager())
} 