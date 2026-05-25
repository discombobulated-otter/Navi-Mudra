//
//  TermsAndConditionsView.swift
//  lms
//
//  Created by AI Agent on 24/05/26.
//

import SwiftUI

struct TermsAndConditionsView: View {
    @Binding var agreeToTerms: Bool
    @Environment(\.dismiss) private var dismiss
    
    @State private var hasScrolledToBottom = false
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        // Header
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 10) {
                                Image(systemName: "building.columns.circle.fill")
                                    .font(.system(size: 32))
                                    .foregroundStyle(AppTheme.Colors.primary)
                                
                                Text("Navi Mudra")
                                    .font(.title2)
                                    .fontWeight(.bold)
                                    .foregroundStyle(AppTheme.Colors.textPrimary)
                            }
                            
                            Text("Last Updated: May 24, 2026")
                                .font(.caption)
                                .foregroundStyle(AppTheme.Colors.textSecondary)
                        }
                        .padding(.bottom, 4)
                        
                        Divider()
                        
                        // MARK: - Terms of Service
                        sectionHeader("Terms of Service")
                        
                        subsectionHeader("1. Acceptance of Terms")
                        bodyText("""
                        By creating an account, accessing, or using the Navi Mudra Loan Management System ("the App", "Service"), you ("Borrower", "User", "you") acknowledge that you have read, understood, and agree to be bound by these Terms of Service ("Terms"), our Privacy Policy, and all applicable laws and regulations. If you do not agree with any part of these Terms, you must not use the Service.
                        """)
                        
                        subsectionHeader("2. Eligibility")
                        bodyText("""
                        To use the Service, you must:
                        • Be at least 18 years of age or the age of legal majority in your jurisdiction.
                        • Be a citizen or legal resident of India with a valid government-issued identification.
                        • Have the legal capacity to enter into binding contracts.
                        • Provide accurate, complete, and current information during registration and throughout your use of the Service.
                        """)
                        
                        subsectionHeader("3. Account Registration & Security")
                        bodyText("""
                        You agree to:
                        • Provide truthful and accurate information during registration, including your full legal name, email address, and phone number.
                        • Maintain the confidentiality of your account credentials, including your password and OTP verification codes.
                        • Immediately notify us of any unauthorized access to or use of your account.
                        • Accept full responsibility for all activities that occur under your account.
                        
                        We reserve the right to suspend or terminate accounts that contain false, misleading, or fraudulent information.
                        """)
                        
                        subsectionHeader("4. Loan Application & Borrower Obligations")
                        bodyText("""
                        As a borrower using Navi Mudra, you agree to the following:
                        
                        a) Accurate Information: All information submitted in loan applications, including but not limited to personal details, financial information, employment details, and KYC (Know Your Customer) documentation, must be accurate, complete, and truthful.
                        
                        b) Repayment Obligation: You are legally obligated to repay any approved loan in accordance with the agreed-upon terms, including principal amount, interest rate, EMI schedule, and any applicable fees or penalties.
                        
                        c) Late Payment & Default: Failure to make timely payments may result in:
                        • Late payment fees as specified in your loan agreement.
                        • Negative impact on your credit score/CIBIL rating.
                        • Collection actions as permitted by law.
                        • Legal proceedings to recover outstanding amounts.
                        
                        d) Prepayment: Subject to the terms of your specific loan agreement, you may prepay your loan in part or in full. Prepayment charges, if applicable, will be disclosed at the time of loan disbursement.
                        
                        e) Communication: You consent to receive loan-related communications including payment reminders, statements, and updates via SMS, email, push notifications, and phone calls to the contact information provided.
                        """)
                        
                        subsectionHeader("5. KYC & Verification")
                        bodyText("""
                        You understand and agree that:
                        • You must complete KYC verification as required by the Reserve Bank of India (RBI) guidelines and applicable laws.
                        • You authorize us to verify your identity, address, and financial information through government databases, credit bureaus (CIBIL, Equifax, Experian, CRIF High Mark), and third-party verification services.
                        • Failure to complete KYC verification may result in the inability to access loan services or the suspension of your account.
                        • You must promptly update your KYC information if any details change.
                        """)
                        
                        subsectionHeader("6. Interest Rates & Fees")
                        bodyText("""
                        • Interest rates are determined based on your creditworthiness, loan type, tenure, and prevailing market conditions.
                        • All applicable fees, including processing fees, late payment fees, prepayment charges, and any other charges, will be clearly disclosed before loan disbursement.
                        • Interest rates may be fixed or floating as specified in your individual loan agreement.
                        • The Annual Percentage Rate (APR) and total cost of borrowing will be provided in your loan sanction letter.
                        """)
                        
                        subsectionHeader("7. Intellectual Property")
                        bodyText("""
                        All content, features, functionality, design, trademarks, logos, and intellectual property of the Navi Mudra app are owned by or licensed to us. You may not copy, modify, distribute, sell, or lease any part of our Service without prior written consent.
                        """)
                        
                        subsectionHeader("8. Prohibited Activities")
                        bodyText("""
                        You agree NOT to:
                        • Use the Service for any unlawful or fraudulent purpose.
                        • Submit false, misleading, or forged documents.
                        • Attempt to gain unauthorized access to the system or other users' accounts.
                        • Use the Service to launder money or finance illegal activities.
                        • Interfere with or disrupt the Service's infrastructure or security measures.
                        • Use automated means (bots, scrapers) to access the Service.
                        • Misrepresent your identity or impersonate another person.
                        """)
                        
                        subsectionHeader("9. Limitation of Liability")
                        bodyText("""
                        To the maximum extent permitted by law:
                        • The Service is provided "AS IS" and "AS AVAILABLE" without warranties of any kind.
                        • We are not liable for any indirect, incidental, special, consequential, or punitive damages arising from your use of the Service.
                        • Our total liability shall not exceed the amount of fees paid by you to us in the preceding twelve (12) months.
                        • We are not responsible for delays or failures caused by circumstances beyond our reasonable control, including but not limited to natural disasters, network failures, or regulatory changes.
                        """)
                        
                        subsectionHeader("10. Dispute Resolution & Governing Law")
                        bodyText("""
                        • These Terms shall be governed by and construed in accordance with the laws of India.
                        • Any disputes arising from these Terms or the use of the Service shall first be attempted to be resolved through mediation.
                        • If mediation fails, disputes shall be subject to the exclusive jurisdiction of the courts in Bengaluru, Karnataka, India.
                        • You waive any right to participate in class-action lawsuits or class-wide arbitration.
                        """)
                        
                        subsectionHeader("11. Termination")
                        bodyText("""
                        • We may suspend or terminate your account at any time for violation of these Terms, fraudulent activity, or as required by law.
                        • Upon termination, all outstanding loan obligations remain in full force and effect.
                        • You may request account closure, subject to the settlement of all pending obligations.
                        """)
                        
                        Divider()
                            .padding(.vertical, 8)
                        
                        // MARK: - Privacy Policy
                        sectionHeader("Privacy Policy")
                        
                        subsectionHeader("1. Information We Collect")
                        bodyText("""
                        We collect the following categories of information:
                        
                        a) Personal Information:
                        • Full name, date of birth, gender
                        • Email address and phone number
                        • Residential and permanent address
                        • PAN card number, Aadhaar number (as required by law)
                        • Photographs and identity documents
                        
                        b) Financial Information:
                        • Bank account details and statements
                        • Income and employment details
                        • Credit score and credit history
                        • Existing loan and liability information
                        
                        c) Device & Usage Information:
                        • Device type, model, operating system version
                        • IP address and approximate location
                        • App usage patterns and interaction data
                        • Crash reports and performance diagnostics
                        
                        d) Communication Data:
                        • Records of customer support interactions
                        • Feedback and survey responses
                        """)
                        
                        subsectionHeader("2. How We Use Your Information")
                        bodyText("""
                        We use your information for the following purposes:
                        • To process and evaluate your loan applications.
                        • To verify your identity and complete KYC requirements.
                        • To assess creditworthiness and determine loan terms.
                        • To manage your loan account, process payments, and send statements.
                        • To communicate with you regarding your account and loans.
                        • To comply with legal and regulatory requirements (RBI, SEBI, etc.).
                        • To detect and prevent fraud, money laundering, and unauthorized activities.
                        • To improve our Service, develop new features, and enhance user experience.
                        • To send promotional communications (with your consent, which you may withdraw at any time).
                        """)
                        
                        subsectionHeader("3. Information Sharing & Disclosure")
                        bodyText("""
                        We may share your information with:
                        • Credit information companies (CIBIL, Equifax, Experian, CRIF High Mark) for credit assessment and reporting.
                        • Partner banks and financial institutions involved in loan processing and disbursement.
                        • Government and regulatory authorities as required by law (RBI, Income Tax Department, etc.).
                        • Third-party service providers who assist us in operating the Service (payment processors, cloud hosting, analytics).
                        • Law enforcement agencies when required by legal process or to protect our rights.
                        
                        We do NOT sell your personal information to third parties for marketing purposes.
                        """)
                        
                        subsectionHeader("4. Data Security")
                        bodyText("""
                        We implement industry-standard security measures including:
                        • AES-256 encryption for data at rest.
                        • TLS 1.3 encryption for data in transit.
                        • Multi-factor authentication for account access.
                        • Regular security audits and penetration testing.
                        • Role-based access controls for our personnel.
                        • Secure data centers with SOC 2 Type II compliance.
                        
                        While we strive to protect your information, no method of electronic transmission or storage is 100% secure, and we cannot guarantee absolute security.
                        """)
                        
                        subsectionHeader("5. Data Retention")
                        bodyText("""
                        • Active account data is retained for the duration of your account and any active loan obligations.
                        • After account closure and settlement of all obligations, personal data is retained for a minimum of 8 years as required by RBI regulations and applicable tax laws.
                        • Anonymized and aggregated data may be retained indefinitely for analytics and research purposes.
                        """)
                        
                        subsectionHeader("6. Your Rights")
                        bodyText("""
                        Subject to applicable law, you have the right to:
                        • Access your personal data held by us.
                        • Correct inaccurate or incomplete personal data.
                        • Request deletion of your personal data (subject to legal retention requirements).
                        • Withdraw consent for marketing communications.
                        • Receive your data in a structured, machine-readable format (data portability).
                        • Lodge a complaint with the relevant data protection authority.
                        
                        To exercise any of these rights, contact us at privacy@navimudra.com.
                        """)
                        
                        subsectionHeader("7. Cookies & Tracking")
                        bodyText("""
                        We may use cookies, analytics SDKs, and similar technologies to:
                        • Maintain your session and authentication state.
                        • Analyze app usage patterns to improve the Service.
                        • Deliver relevant notifications and content.
                        
                        You can manage your notification preferences through the app settings.
                        """)
                        
                        Divider()
                            .padding(.vertical, 8)
                        
                        // MARK: - Borrower's Consent Declaration
                        sectionHeader("Borrower's Consent & Declaration")
                        
                        bodyText("""
                        By checking the "I agree" checkbox and creating an account, I hereby declare and confirm that:
                        
                        ✅ I have read, understood, and agree to be bound by the Terms of Service and Privacy Policy stated above.
                        
                        ✅ I consent to the collection, processing, storage, and sharing of my personal and financial information as described in the Privacy Policy.
                        
                        ✅ I authorize Navi Mudra and its partners to access my credit information from credit bureaus (CIBIL/Equifax/Experian/CRIF High Mark) for the purpose of assessing my loan application.
                        
                        ✅ I understand that providing false or misleading information may result in rejection of my loan application, account termination, and/or legal action.
                        
                        ✅ I consent to receive communications related to my account and loans via SMS, email, push notifications, and phone calls.
                        
                        ✅ I acknowledge that loan approval is subject to verification, credit assessment, and the lending institution's discretion.
                        
                        ✅ I understand that these Terms may be updated from time to time, and continued use of the Service constitutes acceptance of the updated Terms.
                        """)
                        
                        // MARK: - Contact Information
                        Divider()
                            .padding(.vertical, 8)
                        
                        sectionHeader("Contact Us")
                        
                        bodyText("""
                        If you have any questions about these Terms or our Privacy Policy, please contact us:
                        
                        📧 Email: support@navimudra.com
                        📧 Privacy: privacy@navimudra.com
                        📞 Helpline: 1800-XXX-XXXX (Toll Free)
                        🏢 Address: Navi Mudra Financial Services Pvt. Ltd., Bengaluru, Karnataka, India
                        """)
                        
                        // Scroll bottom marker
                        Color.clear
                            .frame(height: 1)
                            .onAppear {
                                withAnimation(.easeInOut(duration: 0.3)) {
                                    hasScrolledToBottom = true
                                }
                            }
                    }
                    .padding()
                }
                
                // Bottom action bar
                VStack(spacing: 12) {
                    Divider()
                    
                    if !hasScrolledToBottom {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.down.circle.fill")
                                .foregroundStyle(AppTheme.Colors.primary)
                            Text("Please scroll to read the full agreement")
                                .font(.caption)
                                .foregroundStyle(AppTheme.Colors.textSecondary)
                        }
                        .transition(.opacity)
                    }
                    
//                    HStack(spacing: 12) {
//                        Button(action: {
//                            agreeToTerms = false
//                            dismiss()
//                        }) {
//                            Text("Decline")
//                                .font(.headline)
//                                .fontWeight(.semibold)
//                                .frame(maxWidth: .infinity)
//                        }
//                        .buttonStyle(.bordered)
//                        .tint(AppTheme.Colors.danger)
//                        .controlSize(.large)
//                        .buttonBorderShape(.roundedRectangle(radius: 12))
//                        
//                        Button(action: {
//                            agreeToTerms = true
//                            dismiss()
//                        }) {
//                            Text("I Accept")
//                                .font(.headline)
//                                .fontWeight(.bold)
//                                .frame(maxWidth: .infinity)
//                        }
//                        .buttonStyle(.borderedProminent)
//                        .tint(AppTheme.Colors.primary)
//                        .controlSize(.large)
//                        .buttonBorderShape(.roundedRectangle(radius: 12))
//                        .disabled(!hasScrolledToBottom)
//                        .opacity(hasScrolledToBottom ? 1.0 : 0.5)
//                    }
//                    .padding(.horizontal)
//                    .padding(.bottom, 8)
                }
                .background(AppTheme.Colors.surface)
            }
            .background(AppTheme.Colors.background.ignoresSafeArea())
            .navigationTitle("Terms & Conditions")
            .navigationBarTitleDisplayMode(.inline)
            .presentationDragIndicator(.visible)
//            .toolbar {
//                ToolbarItem(placement: .topBarTrailing) {
//                    Button(action: { dismiss() }) {
//                        Image(systemName: "xmark.fill")
//                            .foregroundStyle(AppTheme.Colors.textSecondary)
//                    }
//                }
//            }
//            .interactiveDismissDisabled()
        }
    }
    
    // MARK: - Reusable Text Builders
    
    @ViewBuilder
    private func sectionHeader(_ text: String) -> some View {
        Text(text)
            .font(.title3)
            .fontWeight(.bold)
            .foregroundStyle(AppTheme.Colors.primary)
            .padding(.top, 4)
    }
    
    @ViewBuilder
    private func subsectionHeader(_ text: String) -> some View {
        Text(text)
            .font(.subheadline)
            .fontWeight(.bold)
            .foregroundStyle(AppTheme.Colors.textPrimary)
    }
    
    @ViewBuilder
    private func bodyText(_ text: String) -> some View {
        Text(text)
            .font(.footnote)
            .foregroundStyle(AppTheme.Colors.textSecondary)
            .lineSpacing(4)
            .fixedSize(horizontal: false, vertical: true)
    }
}

#Preview {
    TermsAndConditionsView(agreeToTerms: .constant(false))
}
