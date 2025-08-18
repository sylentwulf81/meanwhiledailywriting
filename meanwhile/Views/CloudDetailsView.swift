import SwiftUI

struct CloudDetailsView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @EnvironmentObject var viewModel: WritingViewModel
    
    var body: some View {
        ZStack {
            themeManager.currentTheme.background.ignoresSafeArea()
            List {
                Section(header: Text("Cloud Storage Details")) {
                    HStack {
                        Text("Total Entries")
                        Spacer()
                        Text("\(viewModel.entries.count)")
                            .foregroundColor(themeManager.currentTheme.subtitle)
                    }
                    
                    HStack {
                        Text("Daily Habit Entries")
                        Spacer()
                        Text("\(viewModel.entries.filter { $0.writingMode == .dailyHabit }.count)")
                            .foregroundColor(themeManager.currentTheme.subtitle)
                    }
                    
                    HStack {
                        Text("Storyteller Entries")
                        Spacer()
                        Text("\(viewModel.entries.filter { $0.writingMode == .storyteller }.count)")
                            .foregroundColor(themeManager.currentTheme.subtitle)
                    }

                    HStack {
                        Text("Freewriting Entries")
                        Spacer()
                        Text("\(viewModel.entries.filter { $0.writingMode == .freewrite }.count)")
                            .foregroundColor(themeManager.currentTheme.subtitle)
                    }
                }
                .listRowBackground(themeManager.currentTheme.elementBackground)
                
                Section(header: Text("iCloud Status")) {
                    HStack {
                        Text("Last Sync")
                        Spacer()
                        Text("Just now")
                            .foregroundColor(.secondary)
                    }
                }
                .listRowBackground(themeManager.currentTheme.elementBackground)
                
                Section(header: Text("Entry Details")) {
                    ForEach(viewModel.entries) { entry in
                        VStack(alignment: .leading) {
                            Text(entry.date.formatted(date: .abbreviated, time: .shortened))
                                .font(.caption)
                                .foregroundColor(.secondary)
                            
                            Text(entry.content.prefix(50) + (entry.content.count > 50 ? "..." : ""))
                                .lineLimit(1)
                        }
                    }
                }
                .listRowBackground(themeManager.currentTheme.elementBackground)
            }
            .scrollContentBackground(.hidden)
        }
        .navigationTitle("iCloud Details")
        .navigationBarTitleDisplayMode(.inline)
    }
} 