import StoreKit
import SwiftUI

@MainActor
class StoreKitManager: ObservableObject {
    static let shared = StoreKitManager()
    
    @Published private(set) var subscriptions: [Product] = []
    @Published private(set) var purchasedSubscriptions: [Product] = []
    @Published private(set) var isPremium = false
    @Published var showBetaTesterThankYou = false
    
    // Beta tester IDs
    private let betaTesterIds: Set<String> = [
        "luis@luismendo.com",
        "nicholaslockyet@hotmail.com",
        "taemaeshoo@gmail.com",
        "tracyerrett@gmail.com"
    ]
    
    private let productIdentifiers = [
        "marakagk.meanwhile.premium.monthly",
        "marakagk.meanwhile.premium.yearly.new"
    ]
    
    private var updateListenerTask: Task<Void, Error>?
    
    // Centralized logger function to avoid duplicate logging styles
    nonisolated private func log(_ type: String, _ message: String) {
        let icon: String
        switch type {
        case "success": icon = "✅"
        case "error": icon = "❌"
        case "warning": icon = "⚠️"
        case "info": icon = "📝"
        case "debug": icon = "🔍"
        case "purchase": icon = "🛍️"
        case "sub": icon = "🎫"
        case "init": icon = "🏗️"
        case "loading": icon = "📦"
        default: icon = "ℹ️"
        }
        print("\(icon) \(message)")
    }
    
    private init() {
        log("init", "Initializing StoreKitManager")
        
        // Debug StoreKit configuration
        if let storeKitConfigPath = Bundle.main.path(forResource: "StoreKit", ofType: "storekit") {
            log("success", "StoreKit configuration file found at path: \(storeKitConfigPath)")
            
            #if DEBUG
            log("debug", "Running in DEBUG mode")
            #else
            log("warning", "Running in RELEASE mode - StoreKit testing may not be enabled")
            #endif
            
            if let appStoreReceiptURL = Bundle.main.appStoreReceiptURL {
                log("info", "App Store receipt URL: \(appStoreReceiptURL)")
                
                // Check if running in simulation environment
                let isSimulated = appStoreReceiptURL.lastPathComponent == "sandboxReceipt" ||
                                 appStoreReceiptURL.path.contains("CoreSimulator")
                log("info", isSimulated ? "Running in simulated environment" : "Running on real device")
            } else {
                log("warning", "No App Store receipt URL found")
            }
        } else {
            log("warning", "StoreKit configuration file not found in bundle")
        }
        
        // Check if we have a saved premium purchase or if user is a beta tester
        let hasSavedPremium = UserDefaults.standard.bool(forKey: "hasPremiumPurchase")
        let userId = UserDefaults.standard.string(forKey: "userId") ?? ""
        
        if hasSavedPremium || betaTesterIds.contains(userId) {
            self.isPremium = true
            log("success", "User has premium access - Source: \(hasSavedPremium ? "Purchase" : "Beta Tester")")
        }
        
        // Start listening for transactions
        updateListenerTask = listenForTransactions()
        
        // Load products
        Task {
            await loadProducts()
        }
    }
    
    deinit {
        updateListenerTask?.cancel()
    }
    
    private func loadProducts() async {
        do {
            // Check if we can make payments
            if SKPaymentQueue.canMakePayments() {
                log("success", "Device can make payments")
            } else {
                log("error", "Device cannot make payments")
                return
            }
            
            log("loading", "Starting product request for: \(productIdentifiers.joined(separator: ", "))")
            
            // Try to load products - first with the simple API, then fallback to old API if needed
            do {
                // Use the direct Product.products API to load products
                let products = try await Product.products(for: Set(productIdentifiers))
                
                // Store the products
                self.subscriptions = products
                
                if products.isEmpty {
                    log("warning", "No products loaded with modern API, checking SKProductsRequest...")
                    await loadProductsWithSKRequest()
                } else {
                    handleLoadedProducts(products)
                }
            } catch {
                log("error", "Error with Product.products API: \(error.localizedDescription)")
                log("warning", "Falling back to SKProductsRequest...")
                await loadProductsWithSKRequest()
            }
            
            // Check subscription status
            await updateSubscriptionStatus()
            
        } catch {
            log("error", "Error loading products: \(error.localizedDescription)")
            log("debug", "Verify StoreKit configuration and App Store Connect products. Bundle ID: \(Bundle.main.bundleIdentifier ?? "unknown")")
        }
    }
    
    private func loadProductsWithSKRequest() async {
        return await withCheckedContinuation { continuation in
            class RequestDelegate: NSObject, SKProductsRequestDelegate {
                let continuation: CheckedContinuation<Void, Never>
                weak var manager: StoreKitManager?
                
                init(continuation: CheckedContinuation<Void, Never>, manager: StoreKitManager) {
                    self.continuation = continuation
                    self.manager = manager
                    super.init()
                }
                
                func productsRequest(_ request: SKProductsRequest, didReceive response: SKProductsResponse) {
                    self.manager?.log("info", "SKProductsRequest response - Valid: \(response.products.count), Invalid: \(response.invalidProductIdentifiers.count)")
                    
                    if !response.invalidProductIdentifiers.isEmpty {
                        self.manager?.log("warning", "Invalid product identifiers: \(response.invalidProductIdentifiers.joined(separator: ", "))")
                        self.manager?.log("debug", "Verify identifiers match App Store Connect and Bundle ID: \(Bundle.main.bundleIdentifier ?? "unknown")")
                    }
                    
                    // We're now using the old-style SKProducts directly 
                    if !response.products.isEmpty {
                        self.manager?.log("success", "Found \(response.products.count) products via SKProductsRequest")
                        for product in response.products {
                            self.manager?.logProductDetails(skProduct: product)
                        }
                    }
                    
                    // Always resume the continuation
                    continuation.resume()
                }
                
                func request(_ request: SKRequest, didFailWithError error: Error) {
                    self.manager?.log("error", "SKProductsRequest failed: \(error.localizedDescription)")
                    continuation.resume()
                }
            }
            
            let request = SKProductsRequest(productIdentifiers: Set(productIdentifiers))
            let delegate = RequestDelegate(continuation: continuation, manager: self)
            request.delegate = delegate
            
            // Keep a reference to the delegate until the request completes
            objc_setAssociatedObject(request, "delegate", delegate, .OBJC_ASSOCIATION_RETAIN)
            
            request.start()
        }
    }
    
    nonisolated private func logProductDetails(skProduct product: SKProduct) {
        log("info", """
            SKProduct:
            - ID: \(product.productIdentifier)
            - Title: \(product.localizedTitle)
            - Price: \(product.price)
            """)
    }
    
    nonisolated private func logProductDetails(product: Product) {
        log("info", """
            Product:
            - ID: \(product.id)
            - Name: \(product.displayName)
            - Price: \(product.displayPrice)
            """)
    }
    
    private func handleLoadedProducts(_ products: [Product]) {
        if products.isEmpty {
            log("warning", """
                No products were loaded. Possible issues:
                - Incorrect product identifiers
                - StoreKit configuration issues
                - Bundle ID: \(Bundle.main.bundleIdentifier ?? "unknown")
                """)
        } else {
            log("success", "Successfully loaded \(products.count) products")
            products.forEach { logProductDetails(product: $0) }
            
            // Set the subscriptions
            self.subscriptions = products
        }
    }
    
    nonisolated private func listenForTransactions() -> Task<Void, Error> {
        return Task.detached {
            await self.log("info", "Starting transaction listener")
            for await result in StoreKit.Transaction.updates {
                await self.handle(transactionResult: result)
            }
        }
    }
    
    private func handle(transactionResult: VerificationResult<StoreKit.Transaction>) async {
        guard case .verified(let transaction) = transactionResult else {
            log("error", "Transaction verification failed")
            return
        }
        
        log("success", "Verified transaction: \(transaction.productID)")
        
        // For consumable purchases in testing, directly set premium status
        // This is needed because consumables don't appear in currentEntitlements
        if productIdentifiers.contains(transaction.productID) {
            log("purchase", "Setting premium status for product: \(transaction.productID)")
            
            // Save the purchase locally first (doesn't need MainActor)
            UserDefaults.standard.set(true, forKey: "hasPremiumPurchase")
            UserDefaults.standard.set(transaction.productID, forKey: "premiumProductID")
            UserDefaults.standard.synchronize()
            
            // Create a local reference to the log function to use inside MainActor
            let logFunc = self.log
            
            // Then update the published properties on the MainActor
            await MainActor.run {
                self.isPremium = true
                
                // Find the purchased product and add it to purchasedSubscriptions
                if let product = subscriptions.first(where: { $0.id == transaction.productID }),
                   !purchasedSubscriptions.contains(where: { $0.id == product.id }) {
                    purchasedSubscriptions.append(product)
                }
                
                // Log after update is complete on main thread using the local reference
                logFunc("sub", "Updated premium status to: \(self.isPremium)")
            }
        }
        
        // Also update the subscription status normally
        await updateSubscriptionStatus()
        
        // Always finish a transaction
        await transaction.finish()
    }
    
    func purchase(_ product: Product) async throws {
        log("purchase", "Starting purchase for product: \(product.displayName)")
        let result = try await product.purchase()
        
        switch result {
        case .success(let verification):
            log("success", "Purchase successful for \(product.displayName)")
            // Handle the transaction
            await handle(transactionResult: verification)
        case .userCancelled:
            log("warning", "User cancelled the purchase of \(product.displayName)")
            throw SKError(.paymentCancelled)
        case .pending:
            log("warning", "Purchase is pending for \(product.displayName)")
            throw SKError(.paymentNotAllowed)
        @unknown default:
            log("error", "Unknown purchase result for \(product.displayName)")
            throw SKError(.unknown)
        }
    }
    
    func updateSubscriptionStatus() async {
        log("sub", "Updating subscription status...")
        var hasActiveSubscription = false
        var activeSubscriptions: [String] = []
        
        // First check if we have a saved premium purchase
        let hasSavedPremium = UserDefaults.standard.bool(forKey: "hasPremiumPurchase")
        if hasSavedPremium {
            let savedProductID = UserDefaults.standard.string(forKey: "premiumProductID") ?? "unknown"
            log("info", "Found saved premium purchase: \(savedProductID)")
            hasActiveSubscription = true
            activeSubscriptions.append("Saved purchase: \(savedProductID)")
        }
        
        // Then check for subscription entitlements from StoreKit
        for await result in StoreKit.Transaction.currentEntitlements {
            guard case .verified(let transaction) = result else {
                log("warning", "Found unverified transaction")
                continue
            }
            
            log("info", "Found transaction for product: \(transaction.productID)")
            if let product = subscriptions.first(where: { $0.id == transaction.productID }) {
                if !purchasedSubscriptions.contains(where: { $0.id == product.id }) {
                    purchasedSubscriptions.append(product)
                }
                hasActiveSubscription = true
                activeSubscriptions.append(product.displayName)
            }
        }
        
        await MainActor.run {
            self.isPremium = hasActiveSubscription
            log("sub", "Status updated - Premium: \(isPremium), Active: \(activeSubscriptions.isEmpty ? "None" : activeSubscriptions.joined(separator: ", "))")
        }
    }
    
    func restorePurchases() async throws {
        log("purchase", "Starting purchase restoration...")
        
        // Check for locally saved premium status
        if UserDefaults.standard.bool(forKey: "hasPremiumPurchase") {
            log("success", "Restored premium status from local storage")
            await MainActor.run {
                self.isPremium = true
            }
        }
        
        // Also try to sync with AppStore
        try await AppStore.sync()
        await updateSubscriptionStatus()
        log("success", "Purchase restoration completed")
    }
    
    // Get premium status - ensures we always access from the MainActor
    nonisolated func checkPremiumStatus() async -> Bool {
        // Since this is nonisolated, we need to explicitly run on the MainActor
        // to safely access the isPremium property
        return await MainActor.run { 
            return self.isPremium 
        }
    }
    
    // TESTING ONLY: Reset premium status
    #if DEBUG
    func resetPremiumStatus() {
        UserDefaults.standard.set(false, forKey: "hasPremiumPurchase")
        UserDefaults.standard.removeObject(forKey: "premiumProductID")
        UserDefaults.standard.synchronize()
        
        isPremium = false
        purchasedSubscriptions.removeAll()
        log("debug", "Reset premium status for testing")
    }
    #endif
    
    // Function to set user as beta tester
    func setBetaTester(userId: String) {
        if betaTesterIds.contains(userId) {
            // Grant premium access
            UserDefaults.standard.set(true, forKey: "hasPremiumPurchase")
            // Show thank you sheet
            showBetaTesterThankYou = true
            // Unlock beta tester achievement
            AchievementsManager.shared.unlockAchievement("beta_tester")
            print("✨ Beta tester status granted to: \(userId)")
        }
    }
    
    // Function to check if user is a beta tester
    func isBetaTester() -> Bool {
        let userId = UserDefaults.standard.string(forKey: "userId") ?? ""
        return betaTesterIds.contains(userId)
    }
} 