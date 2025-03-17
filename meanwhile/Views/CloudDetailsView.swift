import SwiftUI

struct CloudDetailsView: View {
    @EnvironmentObject var themeManager: ThemeManager
    var entries: [WritingEntry]
    
    var body: some View {
        List {
            Section(header: Text("iCloud Status")) {
                HStack {
                    Text("Total Entries Synced")
                    Spacer()
                    Text("\(entries.count)")
                        .foregroundColor(.secondary)
                }
                
                HStack {
                    Text("Last Sync")
                    Spacer()
                    Text("Just now")
                        .foregroundColor(.secondary)
                }
            }
            
            Section(header: Text("Entry Details")) {
                ForEach(entries) { entry in
                    VStack(alignment: .leading) {
                        Text(entry.date.formatted(date: .abbreviated, time: .shortened))
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        Text(entry.content.prefix(50) + (entry.content.count > 50 ? "..." : ""))
                            .lineLimit(1)
                    }
                }
            }
        }
        .navigationTitle("iCloud Details")
        .background(themeManager.currentTheme.background)
    }
} 