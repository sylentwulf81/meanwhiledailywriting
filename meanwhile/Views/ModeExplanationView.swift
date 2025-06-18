import SwiftUI

struct ModeExplanationView: View {
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Image(systemName: "book.closed")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 64, height: 64)
                        .padding(.top, 32)
                        .foregroundColor(.accentColor)

                    Text("Storyteller Mode")
                        .font(.largeTitle)
                        .bold()
                        .padding(.top)

                    Text("In Storyteller Mode, you can write as much or as little as you wish each day—no minimums, no daily lockout. This mode is perfect for longer stories, fiction, or free-form writing.")

                    Text("\u{2022} Unlimited word count.")
                    Text("\u{2022} No daily lockout or minimum.")
                    Text("\u{2022} Your entries are sorted by date, just like Daily Habit mode")

                    Text("Switch back to Daily Habit mode any time in Settings. Your writing is always saved.")
                        .font(.callout)
                        .foregroundColor(.secondary)
                        .padding(.top, 8)

                    Spacer()
                }
                .padding()
            }
            .navigationTitle("About Storyteller")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}

#Preview {
    ModeExplanationView()
}
