import SwiftUI

struct PrivacyPolicyView: View {
    @EnvironmentObject var themeManager: ThemeManager

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Privacy Policy")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundColor(themeManager.effectiveTheme.title)

                Text("Last updated: April 2, 2025")
                    .font(.caption)
                    .foregroundColor(themeManager.effectiveTheme.subtitle)
                    .padding(.bottom)

                Group {
                    Text("1. Introduction")
                        .font(.headline)
                        .foregroundColor(themeManager.effectiveTheme.title)
                        .padding(.bottom, 2)
                    Text("Infinity Trigger (\"we,\" \"our,\" or \"us\") is committed to protecting your privacy. This Privacy Policy explains how we collect, use, disclose, and safeguard your information when you visit our website or use our web and mobile applications (collectively, the \"Services\").")
                        .foregroundColor(themeManager.effectiveTheme.text)
                    Text("Please read this Privacy Policy carefully. By accessing or using our Services, you acknowledge that you have read, understood, and agree to be bound by all the terms of this Privacy Policy.")
                        .foregroundColor(themeManager.effectiveTheme.text)
                        .padding(.top, 1)

                    Text("2. Information We Collect")
                        .font(.headline)
                        .foregroundColor(themeManager.effectiveTheme.title)
                        .padding(.vertical, 2)
                    Text("2.1 Personal Information")
                        .font(.subheadline)
                        .foregroundColor(themeManager.effectiveTheme.title)
                        .padding(.bottom, 1)
                    Text("We may collect personal information that you voluntarily provide to us when you:")
                        .foregroundColor(themeManager.effectiveTheme.text)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("• Fill out forms on our website")
                        Text("• Create an account")
                        Text("• Contact us via email, phone, or other communication channels")
                        Text("• Subscribe to our newsletter")
                        Text("• Request customer support")
                    }
                    .foregroundColor(themeManager.effectiveTheme.text)
                    .padding(.leading, 15)
                    Text("The personal information we collect may include:")
                        .foregroundColor(themeManager.effectiveTheme.text)
                        .padding(.top, 1)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("• Name")
                        Text("• Email address")
                        Text("• Phone number")
                        Text("• Company name")
                        Text("• Job title")
                        Text("• Billing information")
                    }
                    .foregroundColor(themeManager.effectiveTheme.text)
                    .padding(.leading, 15)

                    Text("2.2 Automatically Collected Information")
                        .font(.subheadline)
                        .foregroundColor(themeManager.effectiveTheme.title)
                        .padding(.vertical, 1)
                    Text("When you access our Services, we may automatically collect certain information, including:")
                        .foregroundColor(themeManager.effectiveTheme.text)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("• Device information (e.g., device type, operating system)")
                        Text("• IP address")
                        Text("• Browser type and version")
                        Text("• Pages visited and time spent on those pages")
                        Text("• Referring website addresses")
                        Text("• Geographic location")
                    }
                    .foregroundColor(themeManager.effectiveTheme.text)
                    .padding(.leading, 15)

                    Text("3. How We Use Your Information")
                        .font(.headline)
                        .foregroundColor(themeManager.effectiveTheme.title)
                        .padding(.vertical, 2)
                    Text("We may use the information we collect for various purposes, including to:")
                        .foregroundColor(themeManager.effectiveTheme.text)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("• Provide, maintain, and improve our Services")
                        Text("• Process transactions and send related information")
                        Text("• Respond to your comments, questions, and requests")
                        Text("• Send you technical notices, updates, security alerts, and support messages")
                        Text("• Communicate with you about products, services, offers, and events")
                        Text("• Monitor and analyze trends, usage, and activities in connection with our Services")
                        Text("• Detect, investigate, and prevent fraudulent transactions and other illegal activities")
                        Text("• Personalize and improve your experience with our Services")
                    }
                    .foregroundColor(themeManager.effectiveTheme.text)
                    .padding(.leading, 15)

                    Text("4. Disclosure of Your Information")
                        .font(.headline)
                        .foregroundColor(themeManager.effectiveTheme.title)
                        .padding(.vertical, 2)
                    Text("We may share your information in the following situations:")
                        .foregroundColor(themeManager.effectiveTheme.text)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("• Service Providers: We may share your information with third-party vendors, service providers, contractors, or agents who perform services for us.")
                        Text("• Business Transfers: We may share or transfer your information in connection with, or during negotiations of, any merger, sale of company assets, financing, or acquisition of all or a portion of our business.")
                        Text("• Legal Obligations: We may disclose your information where required to do so by law or in response to valid requests by public authorities.")
                        Text("• With Your Consent: We may disclose your information for any other purpose with your consent.")
                    }
                    .foregroundColor(themeManager.effectiveTheme.text)
                    .padding(.leading, 15)

                    Text("5. Data Security")
                        .font(.headline)
                        .foregroundColor(themeManager.effectiveTheme.title)
                        .padding(.vertical, 2)
                    Text("We implement appropriate technical and organizational measures to protect the security of your personal information. However, please be aware that no method of transmission over the Internet or method of electronic storage is 100% secure.")
                        .foregroundColor(themeManager.effectiveTheme.text)
                }

                Group {
                    Text("6. Third-Party Services")
                        .font(.headline)
                        .foregroundColor(themeManager.effectiveTheme.title)
                        .padding(.vertical, 2)
                    Text("Our Services may contain links to third-party websites and services that are not owned or controlled by us. We have no control over, and assume no responsibility for, the content, privacy policies, or practices of any third-party websites or services.")
                        .foregroundColor(themeManager.effectiveTheme.text)

                    Text("7. Your Rights")
                        .font(.headline)
                        .foregroundColor(themeManager.effectiveTheme.title)
                        .padding(.vertical, 2)
                    Text("Depending on your location, you may have certain rights regarding your personal information, including:")
                        .foregroundColor(themeManager.effectiveTheme.text)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("• The right to access your personal information")
                        Text("• The right to rectify inaccurate personal information")
                        Text("• The right to request the deletion of your personal information")
                        Text("• The right to restrict the processing of your personal information")
                        Text("• The right to data portability")
                        Text("• The right to object to the processing of your personal information")
                    }
                    .foregroundColor(themeManager.effectiveTheme.text)
                    .padding(.leading, 15)
                    Text("To exercise these rights, please contact us using the information provided in the \"Contact Us\" section below.")
                        .foregroundColor(themeManager.effectiveTheme.text)
                        .padding(.top, 1)

                    Text("8. Children's Privacy")
                        .font(.headline)
                        .foregroundColor(themeManager.effectiveTheme.title)
                        .padding(.vertical, 2)
                    Text("Our Services are not intended for individuals under the age of 16. We do not knowingly collect personal information from children under 16. If you are a parent or guardian and believe that your child has provided us with personal information, please contact us.")
                        .foregroundColor(themeManager.effectiveTheme.text)

                    Text("9. Changes to This Privacy Policy")
                        .font(.headline)
                        .foregroundColor(themeManager.effectiveTheme.title)
                        .padding(.vertical, 2)
                    Text("We may update our Privacy Policy from time to time. We will notify you of any changes by posting the new Privacy Policy on this page and updating the \"Last updated\" date at the top of this Privacy Policy.")
                        .foregroundColor(themeManager.effectiveTheme.text)
                    Text("You are advised to review this Privacy Policy periodically for any changes. Changes to this Privacy Policy are effective when they are posted on this page.")
                        .foregroundColor(themeManager.effectiveTheme.text)
                        .padding(.top, 1)

                    Text("10. Contact Us")
                        .font(.headline)
                        .foregroundColor(themeManager.effectiveTheme.title)
                        .padding(.vertical, 2)
                    Text("If you have any questions about this Privacy Policy, please contact us at:")
                        .foregroundColor(themeManager.effectiveTheme.text)
                    VStack(alignment: .leading) {
                        Text("Infinity Trigger")
                        Text("Nagano City, Nagano Prefecture, Japan")
                        Text("Email: privacy@infinitytrigger.com")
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
        .navigationTitle("Privacy Policy")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationView {
        PrivacyPolicyView()
            .environmentObject(ThemeManager.shared)
    }
} 