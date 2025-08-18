import SwiftUI

struct OnboardingView: View {
    @AppStorage("hasSeenOnboarding") private var hasSeenOnboarding = false
    @State private var currentPage = 0
    @State private var showNotificationPrompt = false
    
    private let totalPages = 5
    
    var body: some View {
        VStack {
            TabView(selection: $currentPage) {
                // 1. Welcome
                VStack(spacing: 32) {
                    Spacer()
                    VStack(spacing: 16) {
                        Image(systemName: "pencil.and.outline")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 80, height: 80)
                            .foregroundColor(.accentColor)
                        Text("Welcome to Meanwhile")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        Text("Your daily writing companion.")
                            .font(.title3)
                            .foregroundColor(.secondary)
                    }
                    .padding(32)
                    .frame(maxWidth: 500)
                    .background(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .fill(Color(.secondarySystemBackground))
                            .shadow(radius: 8)
                    )
                    .padding(.horizontal)
                    Spacer()
                }
                .tag(0)
                // 2. Philosophy
                VStack(spacing: 24) {
                    Spacer()
                    VStack(spacing: 16) {
                        Text("Just Write.")
                            .font(.title)
                            .fontWeight(.bold)
                        Text("Meanwhile is designed to help you build a daily writing habit and break through writer's block. \n\nYou'll get one unique prompt per genre, per day. Meanwhile asks you to write 100 words, minimum. No endless scrolling, no prompt overload—just a gentle nudge to write something, every day.\n\nOnce you've written, you're done - no editing, no revisions, no rewrites. Just write.")
                            .multilineTextAlignment(.center)
                    }
                    .padding(32)
                    .frame(maxWidth: 500)
                    .background(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .fill(Color(.secondarySystemBackground))
                            .shadow(radius: 8)
                    )
                    .padding(.horizontal)
                    Spacer()
                }
                .tag(1)
                // 3. Writing Modes
                VStack(spacing: 24) {
                    Spacer()
                    VStack(spacing: 16) {
                        Text("Choose Your Writing Mode")
                            .font(.title2)
                            .fontWeight(.bold)
                        VStack(alignment: .leading, spacing: 16) {
                            Label {
                                Text("New prompts in each genre are available every day. Build your writing streak and develop a daily habit.")
                            } icon: {
                                Image(systemName: "calendar")
                            }
                            .font(.body)
                            .padding(.bottom, 4)
                            Text("**Storyteller:** Feeling like you're in the flow? Want to edit your work later? Enter Storyteller mode. Write longer stories, edit your work, and revisit your drafts. Perfect for creative exploration.")
                            Text("**Free Writing:** No prompts and no restrictions. Just a blank page for your thoughts, ideas, or anything you want to get onto the page.")
                        }
                    }
                    .padding(32)
                    .frame(maxWidth: 500)
                    .background(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .fill(Color(.secondarySystemBackground))
                            .shadow(radius: 8)
                    )
                    .padding(.horizontal)
                    Spacer()
                }
                .tag(2)
                // 4. How It Works
                VStack(spacing: 24) {
                    Spacer()
                    VStack(spacing: 16) {
                        Text("How It Works")
                            .font(.title2)
                            .fontWeight(.bold)
                        Image(systemName: "list.bullet.rectangle.portrait")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 80, height: 80)
                            .foregroundColor(.accentColor)
                        Text("Switch genres to see your daily prompts. Your prompts refresh every day. No more analysis paralysis, no more hunting for 'just the right prompt'. \n\nLock in a genre, get to writing, and build your daily habit.")
                            .multilineTextAlignment(.center)
                    }
                    .padding(32)
                    .frame(maxWidth: 500)
                    .background(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .fill(Color(.secondarySystemBackground))
                            .shadow(radius: 8)
                    )
                    .padding(.horizontal)
                    Spacer()
                }
                .tag(3)
                // 5. Notifications
                VStack(spacing: 24) {
                    Spacer()
                    VStack(spacing: 16) {
                        Text("Daily Reminders")
                            .font(.title2)
                            .fontWeight(.bold)
                        Text("Would you like a daily reminder to write?")
                            .multilineTextAlignment(.center)
                        Button("Enable Notifications") {
                            NotificationManager.shared.requestAuthorization()
                            finishOnboarding()
                        }
                        .buttonStyle(.borderedProminent)
                        .padding(.top)
                        Button("Skip") {
                            finishOnboarding()
                        }
                        .padding(.top, 8)
                    }
                    .padding(32)
                    .frame(maxWidth: 500)
                    .background(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .fill(Color(.secondarySystemBackground))
                            .shadow(radius: 8)
                    )
                    .padding(.horizontal)
                    Spacer()
                }
                .tag(4)
            }
            .tabViewStyle(PageTabViewStyle(indexDisplayMode: .always))
            .animation(.easeInOut, value: currentPage)
            .indexViewStyle(PageIndexViewStyle(backgroundDisplayMode: .always))
            
            HStack {
                if currentPage < totalPages - 1 {
                    Button("Skip") {
                        finishOnboarding()
                    }
                    .padding()
                }
                Spacer()
                if currentPage < totalPages - 1 {
                    Button("Next") {
                        withAnimation { currentPage += 1 }
                    }
                    .padding()
                } else {
                    Button("Start Writing") {
                        finishOnboarding()
                    }
                    .buttonStyle(.borderedProminent)
                    .padding()
                }
            }
        }
        .background(Color(.systemBackground).ignoresSafeArea())
    }
    
    private func finishOnboarding() {
        hasSeenOnboarding = true
    }
}

#Preview {
    OnboardingView()
} 