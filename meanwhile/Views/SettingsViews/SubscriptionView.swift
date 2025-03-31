import SwiftUI
import StoreKit

struct SubscriptionView: View {
    @StateObject private var storeKitManager = StoreKitManager.shared
    @Environment(\.dismiss) private var dismiss
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showError = false
    @EnvironmentObject var themeManager: ThemeManager
    
    private let benefits = [
        "Access to all premium themes",
        "More premium themes coming soon",
        "Access to AI powered writing prompts",
        "Advanced meditation & creativity guides",
        "Advanced fiction writing techniques",
        "Premium writing guidance content",
        "Unlocks all premium guide sections"
    ]
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Header
                    VStack(spacing: 12) {
                        Image(systemName: "star.fill")
                            .font(.system(size: 44))
                            .foregroundColor(themeManager.currentTheme.accent)
                        
                        Text("Meanwhile Premium")
                            .font(.title2)
                            .bold()
                            .foregroundColor(themeManager.currentTheme.title)
                            
                        Text("Support future development")
                            .font(.subheadline)
                            .foregroundColor(themeManager.currentTheme.subtitle)
                    }
                    .padding(.top)
                    
                    // Core message
                    VStack(alignment: .leading, spacing: 12) {
                        Text("All core writing functionality is free and will always remain free. Premium subscriptions help us develop new features and content.")
                            .multilineTextAlignment(.center)
                            .foregroundColor(themeManager.currentTheme.text)
                            .padding(.horizontal)
                    }
                    
                    // Benefits
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Premium Features")
                            .font(.headline)
                            .foregroundColor(themeManager.currentTheme.title)
                        
                        ForEach(benefits, id: \.self) { benefit in
                            HStack(spacing: 12) {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(themeManager.currentTheme.accent)
                                
                                Text(benefit)
                                    .foregroundColor(themeManager.currentTheme.text)
                            }
                        }
                    }
                    .padding()
                    .background(themeManager.currentTheme.elementBackground)
                    .cornerRadius(12)
                    
                    // Subscription Options
                    VStack(spacing: 16) {
                        if storeKitManager.subscriptions.isEmpty {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle())
                                .scaleEffect(1.5)
                                .padding()
                        } else {
                            ForEach(storeKitManager.subscriptions) { product in
                                SubscriptionOptionButton(
                                    product: product,
                                    isLoading: isLoading,
                                    action: { await subscribe(to: product) }
                                )
                            }
                        }
                    }
                    .padding(.horizontal)
                    
                    // Restore button
                    Button {
                        Task {
                            await restorePurchases()
                        }
                    } label: {
                        Text("Restore Purchases")
                            .foregroundColor(themeManager.currentTheme.accent)
                    }
                    .disabled(isLoading)
                }
                .padding()
            }
            .navigationTitle("Premium")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .alert("Error", isPresented: $showError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "An unknown error occurred")
            }
        }
        .preferredColorScheme(themeManager.colorScheme)
    }
    
    private func subscribe(to product: Product) async {
        isLoading = true
        do {
            try await storeKitManager.purchase(product)
            if storeKitManager.isPremium {
                dismiss()
            }
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
        isLoading = false
    }
    
    private func restorePurchases() async {
        isLoading = true
        do {
            try await storeKitManager.restorePurchases()
            if storeKitManager.isPremium {
                dismiss()
            }
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
        isLoading = false
    }
}

struct SubscriptionOptionButton: View {
    let product: Product
    let isLoading: Bool
    let action: () async -> Void
    @EnvironmentObject var themeManager: ThemeManager
    
    var body: some View {
        Button {
            Task {
                await action()
            }
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(product.displayName)
                        .font(.headline)
                        .foregroundColor(themeManager.currentTheme.title)
                    Text(product.description)
                        .font(.subheadline)
                        .foregroundColor(themeManager.currentTheme.subtitle)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text(product.displayPrice)
                        .font(.headline)
                        .foregroundColor(themeManager.currentTheme.accent)
                    if let subscription = product.subscription {
                        Text("per \(subscription.subscriptionPeriod.unit.localizedDescription)")
                            .font(.caption)
                            .foregroundColor(themeManager.currentTheme.subtitle)
                    }
                }
            }
            .padding()
            .background(themeManager.currentTheme.elementBackground)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(themeManager.currentTheme.accent.opacity(0.3), lineWidth: 1)
            )
            .opacity(isLoading ? 0.6 : 1.0)
            .overlay(
                Group {
                    if isLoading {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle())
                            .tint(themeManager.currentTheme.accent)
                    }
                }
            )
        }
        .buttonStyle(.plain)
        .disabled(isLoading)
    }
}

// Helper extension for subscription period unit
extension Product.SubscriptionPeriod.Unit {
    var localizedDescription: String {
        switch self {
        case .day: return "day"
        case .week: return "week"
        case .month: return "month"
        case .year: return "year"
        @unknown default: return "period"
        }
    }
} 