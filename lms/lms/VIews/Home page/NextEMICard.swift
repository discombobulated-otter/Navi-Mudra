// NextEMICard.swift
// lms

import SwiftUI

struct NextEMICard: View {
    let emi: EMIEntry
    let loanId: UUID
    let viewModel: BorrowerViewModel

    @State private var isPaying = false
    @State private var paymentSheetData: RazorpayPaymentSheetData?
    @State private var paymentErrorMessage: String?

    private struct RazorpayPaymentSheetData: Identifiable {
        let id = UUID()
        let orderResponse: BorrowerViewModel.RazorpayOrderResponse
        let emi: EMIEntry
    }

    private var formattedDate: String {
        let f = DateFormatter(); f.dateFormat = "MMM d"; return f.string(from: emi.dueDate)
    }
    private var daysLeft: Int {
        max(0, Calendar.current.dateComponents([.day], from: Date(), to: emi.dueDate).day ?? 0)
    }
    private var isOverdue: Bool { emi.dueDate < Date() && emi.status != .paid }

    var body: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 4) {
                Text(isOverdue ? "EMI Overdue!" : "Next EMI due")
                    .font(.caption.bold())
                    .foregroundColor(isOverdue ? AppTheme.Colors.danger : AppTheme.Colors.textPrimary)
                Text("₹ \(Int(emi.amount + emi.lateFee).formatted())")
                    .font(.title.bold())
                    .foregroundColor(AppTheme.Colors.textPrimary)
                Text(isOverdue
                     ? "\(formattedDate) · Penalty: ₹\(Int(emi.lateFee).formatted())"
                     : "\(formattedDate) · \(daysLeft) days left")
                    .font(.caption2)
                    .foregroundColor(isOverdue ? AppTheme.Colors.danger : AppTheme.Colors.textSecondary)
            }
            Spacer()
            Button {
                payNow()
            } label: {
                if isPaying {
                    ProgressView()
                        .tint(.white)
                        .frame(width: 80, height: 36)
                } else {
                    Text("Pay Now")
                        .font(.subheadline.bold())
                        .foregroundColor(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                }
            }
            .disabled(isPaying)
            .background(isOverdue ? AppTheme.Colors.danger : AppTheme.Colors.primary)
            .cornerRadius(AppTheme.Radius.pill)
        }
        .cardStyle()
        .accessibilityElement(children: .combine)
        .sheet(item: $paymentSheetData) { data in
            RazorpayCheckoutWebView(
                razorpayKey: data.orderResponse.key.keyId ?? "",
                orderId: data.orderResponse.order.id,
                amount: data.orderResponse.order.amount,
                email: viewModel.session.profile?.email ?? "",
                contact: "7060140150",
                onSuccess: { paymentId, _, signature in
                    paymentSheetData = nil
                    Task {
                        await handleRazorpaySuccess(
                            paymentId: paymentId,
                            signature: signature,
                            orderResponse: data.orderResponse,
                            emi: data.emi
                        )
                    }
                },
                onFailure: { error in
                    paymentErrorMessage = error
                    paymentSheetData = nil
                }
            )
            .ignoresSafeArea()
        }
        .alert("Payment status", isPresented: Binding(get: { paymentErrorMessage != nil }, set: { if !$0 { paymentErrorMessage = nil } })) {
            Button("OK", role: .cancel) { paymentErrorMessage = nil }
        } message: {
            Text(paymentErrorMessage ?? "Something went wrong while processing the EMI payment.")
        }
    }

    private func payNow() {
        guard !isPaying else { return }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        isPaying = true

        Task {
            do {
                let orderResponse = try await viewModel.createRazorpayOrder(
                    loanId: loanId,
                    emiNumber: emi.emiNumber,
                    amount: emi.totalAmountDue
                )

                await MainActor.run {
                    paymentSheetData = RazorpayPaymentSheetData(orderResponse: orderResponse, emi: emi)
                    isPaying = false
                }
            } catch {
                await MainActor.run {
                    paymentErrorMessage = "Unable to start EMI payment. Please try again.\n\(error.localizedDescription)"
                    isPaying = false
                }
            }
        }
    }

    private func handleRazorpaySuccess(paymentId: String, signature: String, orderResponse: BorrowerViewModel.RazorpayOrderResponse, emi: EMIEntry) async {
        do {
            try await viewModel.verifyRazorpayPayment(
                orderId: orderResponse.order.id,
                paymentId: paymentId,
                signature: signature,
                loanId: emi.loanId,
                emiNumber: emi.emiNumber,
                amount: orderResponse.amount,
                paymentMethod: nil
            )
            await MainActor.run {
                paymentErrorMessage = nil
                paymentSheetData = nil
            }
        } catch {
            await MainActor.run {
                paymentErrorMessage = "EMI payment was completed, but verification failed. Please refresh and check your history.\n\(error.localizedDescription)"
                paymentSheetData = nil
            }
        }
    }
}
