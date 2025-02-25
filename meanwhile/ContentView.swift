import SwiftUI

struct ContentView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @StateObject private var viewModel = WritingViewModel()
    @State private var showingWritingView = false
    @State private var showingAlreadyWrittenAlert = false
    
    init() {
        // sets title font
        if let customFont = UIFont(name: "OldStandardTT-Bold", size: 20) {
            UINavigationBar.appearance().largeTitleTextAttributes = [.font: customFont]
        }
    }
    
    var body: some View {
        

        NavigationStack {
            // TODO if there are entries displayed, hide guidance text
            VStack(alignment: .leading, spacing: 16) {
                Text("To start writing, tap the Today's Writing button above on the right.")
                Text("If you'd like to set a minium word count or change your maximum word count, tap on the Settings button above on the left.")
            }
            .padding(.all)
            .foregroundColor(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            
            List {
                ForEach(viewModel.entries) { entry in
                    NavigationLink(destination: EntryDetailView(entry: entry)) {
                        VStack(alignment: .leading) {
                            Text(entry.date.formatted(date: .long, time: .omitted))
                                .font(.headline)
                            Text(entry.prompt)
                                .lineLimit(1)
                                .foregroundColor(.secondary)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationBarTitle(Text("Meanwhile..."))
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    NavigationLink(destination: SettingsView()) {
                        Image(systemName: "gear")
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        if viewModel.hasWrittenToday {
                            showingAlreadyWrittenAlert = true
                        } else {
                            showingWritingView = true
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "pencil.line")
                            Text("Write")
                        }
                    }
                }
            }
            .alert("Already Written", isPresented: $showingAlreadyWrittenAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("You've already written your entry for today.\nI'll see you again in 24 hours.")
            }
            .sheet(isPresented: $showingWritingView) {
                WritingView(viewModel: viewModel)
            }
        }
    }
}

extension View {
    func applyTheme() -> some View {
        let selectedTheme = UserDefaults.standard.integer(forKey: "selectedTheme")
        
        return self.preferredColorScheme(
            selectedTheme == 0 ? nil :    // System default
            selectedTheme == 1 ? .light : // Light mode
            .dark                         // Dark mode
        )
    }
}

struct MainAppView: View {
    var body: some View {
        NavigationStack {
            ContentView()
        }
        .applyTheme() // Apply the user's theme preference
    }
}

#Preview {
    ContentView()
        .environmentObject(ThemeManager())
}
