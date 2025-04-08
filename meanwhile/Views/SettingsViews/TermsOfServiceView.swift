import SwiftUI

struct TermsOfServiceView: View {
    @EnvironmentObject var themeManager: ThemeManager

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Terms of Service")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundColor(themeManager.effectiveTheme.title)

                Text("Last updated: April 2, 2025")
                    .font(.caption)
                    .foregroundColor(themeManager.effectiveTheme.subtitle)
                    .padding(.bottom)

                Group {
                    Text("1. Agreement to Terms")
                        .font(.headline)
                        .foregroundColor(themeManager.effectiveTheme.title)
                        .padding(.bottom, 2)
                    Text("These Terms of Service (\"Terms\") constitute a legally binding agreement between you and Infinity Trigger (\"we,\" \"our,\" or \"us\") regarding your access to and use of our website and services (collectively, the \"Services\").")
                        .foregroundColor(themeManager.effectiveTheme.text)
                    Text("By accessing or using our Services, you agree to be bound by these Terms. If you do not agree to these Terms, you may not access or use the Services.")
                        .foregroundColor(themeManager.effectiveTheme.text)
                        .padding(.top, 1)

                    Text("2. Services Description")
                        .font(.headline)
                        .foregroundColor(themeManager.effectiveTheme.title)
                        .padding(.vertical, 2)
                    Text("Infinity Trigger provides web and mobile application development services, including but not limited to website design, application development, maintenance, and related consulting services.")
                        .foregroundColor(themeManager.effectiveTheme.text)
                    Text("We reserve the right to modify, suspend, or discontinue any aspect of our Services at any time, with or without notice.")
                        .foregroundColor(themeManager.effectiveTheme.text)
                        .padding(.top, 1)

                    Text("3. User Accounts")
                        .font(.headline)
                        .foregroundColor(themeManager.effectiveTheme.title)
                        .padding(.vertical, 2)
                    Text("Some of our Services may require you to create an account. You agree to provide accurate, current, and complete information during the registration process and to update such information to keep it accurate, current, and complete.")
                         .foregroundColor(themeManager.effectiveTheme.text)
                    Text("You are responsible for safeguarding your account credentials and for all activities that occur under your account. You agree to notify us immediately of any unauthorized use of your account.")
                        .foregroundColor(themeManager.effectiveTheme.text)
                        .padding(.top, 1)

                    Text("4. Client Responsibilities")
                        .font(.headline)
                        .foregroundColor(themeManager.effectiveTheme.title)
                        .padding(.vertical, 2)
                    Text("If you engage our development services, you agree to:")
                        .foregroundColor(themeManager.effectiveTheme.text)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("• Provide accurate and complete information necessary for the completion of the project")
                        Text("• Review and provide feedback on deliverables in a timely manner")
                        Text("• Pay all fees as agreed upon in the project proposal or contract")
                        Text("• Obtain all necessary permissions and rights for materials provided to us")
                    }
                    .foregroundColor(themeManager.effectiveTheme.text)
                    .padding(.leading, 15)

                    Text("5. Intellectual Property")
                        .font(.headline)
                        .foregroundColor(themeManager.effectiveTheme.title)
                        .padding(.vertical, 2)
                    Text("5.1 Our Intellectual Property")
                        .font(.subheadline)
                        .foregroundColor(themeManager.effectiveTheme.title)
                        .padding(.bottom, 1)
                    Text("The Services, including all content, features, and functionality, are owned by Infinity Trigger or our licensors and are protected by copyright, trademark, and other intellectual property laws.")
                        .foregroundColor(themeManager.effectiveTheme.text)
                    Text("5.2 Client Materials")
                        .font(.subheadline)
                        .foregroundColor(themeManager.effectiveTheme.title)
                        .padding(.vertical, 1)
                    Text("You retain ownership of all materials you provide to us. By providing materials to us, you grant us a non-exclusive, worldwide, royalty-free license to use, reproduce, modify, and display such materials solely for the purpose of providing the Services to you.")
                        .foregroundColor(themeManager.effectiveTheme.text)
                    Text("5.3 Deliverables")
                         .font(.subheadline)
                        .foregroundColor(themeManager.effectiveTheme.title)
                        .padding(.vertical, 1)
                    Text("Upon full payment of all applicable fees, we will assign to you all rights, title, and interest in the deliverables specifically created for you, except for:")
                        .foregroundColor(themeManager.effectiveTheme.text)
                     VStack(alignment: .leading, spacing: 4) {
                        Text("• Third-party materials incorporated into the deliverables")
                        Text("• Our pre-existing intellectual property")
                        Text("• General programming techniques, algorithms, methods, or processes")
                    }
                    .foregroundColor(themeManager.effectiveTheme.text)
                    .padding(.leading, 15)

                    Text("6. Payment Terms")
                        .font(.headline)
                        .foregroundColor(themeManager.effectiveTheme.title)
                        .padding(.vertical, 2)
                    Text("Payment terms will be specified in the project proposal or contract. Unless otherwise agreed upon:")
                        .foregroundColor(themeManager.effectiveTheme.text)
                    VStack(alignment: .leading, spacing: 4) {
                         Text("• A deposit may be required before work begins")
                         Text("• Invoices are due upon receipt")
                         Text("• Late payments may incur additional fees")
                         Text("• We reserve the right to suspend work on projects with outstanding payments")
                    }
                    .foregroundColor(themeManager.effectiveTheme.text)
                    .padding(.leading, 15)
                }

                Group {
                    Text("7. Limitation of Liability")
                        .font(.headline)
                        .foregroundColor(themeManager.effectiveTheme.title)
                        .padding(.vertical, 2)
                    Text("To the maximum extent permitted by law, in no event shall Infinity Trigger be liable for any indirect, incidental, special, consequential, or punitive damages, including without limitation, loss of profits, data, use, goodwill, or other intangible losses, resulting from:")
                        .foregroundColor(themeManager.effectiveTheme.text)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("• Your access to or use of or inability to access or use the Services")
                        Text("• Any conduct or content of any third party on the Services")
                        Text("• Any content obtained from the Services")
                        Text("• Unauthorized access, use, or alteration of your transmissions or content")
                    }
                    .foregroundColor(themeManager.effectiveTheme.text)
                    .padding(.leading, 15)

                    Text("8. Indemnification")
                        .font(.headline)
                        .foregroundColor(themeManager.effectiveTheme.title)
                        .padding(.vertical, 2)
                    Text("You agree to defend, indemnify, and hold harmless Infinity Trigger and our officers, directors, employees, and agents from and against any claims, liabilities, damages, judgments, awards, losses, costs, expenses, or fees (including reasonable attorneys\\' fees) arising out of or relating to your violation of these Terms or your use of the Services.")
                        .foregroundColor(themeManager.effectiveTheme.text)

                    Text("9. Termination")
                        .font(.headline)
                        .foregroundColor(themeManager.effectiveTheme.title)
                        .padding(.vertical, 2)
                    Text("We may terminate or suspend your access to the Services immediately, without prior notice or liability, for any reason whatsoever, including without limitation if you breach these Terms.")
                        .foregroundColor(themeManager.effectiveTheme.text)
                    Text("Upon termination, your right to use the Services will immediately cease. All provisions of these Terms which by their nature should survive termination shall survive termination.")
                        .foregroundColor(themeManager.effectiveTheme.text)
                        .padding(.top, 1)

                    Text("10. Changes to Terms")
                        .font(.headline)
                        .foregroundColor(themeManager.effectiveTheme.title)
                        .padding(.vertical, 2)
                    Text("We reserve the right to modify or replace these Terms at any time. If a revision is material, we will provide at least 30 days\\' notice prior to any new terms taking effect. What constitutes a material change will be determined at our sole discretion.")
                        .foregroundColor(themeManager.effectiveTheme.text)
                    Text("By continuing to access or use our Services after any revisions become effective, you agree to be bound by the revised terms.")
                         .foregroundColor(themeManager.effectiveTheme.text)
                         .padding(.top, 1)

                     Text("11. Governing Law")
                        .font(.headline)
                        .foregroundColor(themeManager.effectiveTheme.title)
                        .padding(.vertical, 2)
                    Text("These Terms shall be governed by and construed in accordance with the laws of Japan, without regard to its conflict of law provisions.")
                        .foregroundColor(themeManager.effectiveTheme.text)

                    Text("12. Contact Us")
                        .font(.headline)
                        .foregroundColor(themeManager.effectiveTheme.title)
                        .padding(.vertical, 2)
                    Text("If you have any questions about these Terms, please contact us at:")
                        .foregroundColor(themeManager.effectiveTheme.text)
                    VStack(alignment: .leading) {
                         Text("Infinity Trigger")
                         Text("Nagano City, Nagano Prefecture, Japan")
                         Text("Email: legal@infinitytrigger.com")
                         Text("Phone: +81 (0) 123-456-789")
                    }
                    .foregroundColor(themeManager.effectiveTheme.text)
                    .padding(.top, 1)
                }

                Spacer()
            }
            .padding()
        }
        .background(themeManager.effectiveTheme.background.ignoresSafeArea())
        .navigationTitle("Terms of Service")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationView {
        TermsOfServiceView()
            .environmentObject(ThemeManager.shared)
    }
} 
