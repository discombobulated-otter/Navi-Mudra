import SwiftUI

// MARK: - Local Loan Product Model (UI Only)
// A local struct used purely for UI configuration display.
// Does not interact with BankDataStore.

struct LocalLoanProduct: Identifiable {
    var id = UUID()
    var name: String
    var interestRate: Double
    var processingFee: Double
    var minCreditScore: Int
}

// MARK: - Loan Products Configuration View
// Allows the manager to view and mock-edit loan product parameters.
// Fulfills Requirement 3.3.5

struct LoanProductsConfigView: View {
    @Environment(\.dismiss) private var dismiss
    
    // Local state to simulate backend data
    @State private var products: [LocalLoanProduct] = [
        LocalLoanProduct(name: "Home Loan", interestRate: 8.5, processingFee: 0.5, minCreditScore: 700),
        LocalLoanProduct(name: "Auto Loan", interestRate: 9.2, processingFee: 1.0, minCreditScore: 650),
        LocalLoanProduct(name: "Personal Loan", interestRate: 11.5, processingFee: 2.0, minCreditScore: 600)
    ]
    
    @State private var editingProduct: LocalLoanProduct?
    
    var body: some View {
        ZStack {
            Color(red: 0.95, green: 0.93, blue: 0.99)
                .ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 16) {
                Text("Configure the base parameters for the loan products offered by your branch. These settings apply to all future loan originations.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal)
                        .padding(.bottom, 10)
                        .padding(.top, 10)
                    
                    ForEach(products) { product in
                        productCard(for: product)
                    }
                }
                .padding(.vertical)
            } // end ScrollView
            // Edit Sheet
            .sheet(item: $editingProduct) { product in
                ProductEditSheet(product: product) { updatedProduct in
                    // Save changes back to local array
                    if let index = products.firstIndex(where: { $0.id == updatedProduct.id }) {
                        products[index] = updatedProduct
                    }
                }
            }
        } // end ZStack
        .navigationTitle("Loan Parameters")
        .navigationBarTitleDisplayMode(.inline)
    }
    
    // MARK: - Product Card UI
    
    private func productCard(for product: LocalLoanProduct) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text(product.name)
                    .font(.title3)
                    .fontWeight(.bold)
                
                Spacer()
                
                Button(action: {
                    editingProduct = product
                }) {
                    Text("Edit")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(Color(red: 0.48, green: 0.18, blue: 0.95))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Color(red: 0.48, green: 0.18, blue: 0.95).opacity(0.1))
                        .cornerRadius(8)
                }
            }
            
            Divider()
            
            HStack(spacing: 20) {
                metricColumn(
                    title: "Interest Rate",
                    value: String(format: "%.1f%%", product.interestRate),
                    icon: "percent"
                )
                
                metricColumn(
                    title: "Processing Fee",
                    value: String(format: "%.1f%%", product.processingFee),
                    icon: "doc.text"
                )
                
                metricColumn(
                    title: "Min Score",
                    value: "\(product.minCreditScore)",
                    icon: "speedometer"
                )
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(uiColor: .systemBackground))
                .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
        )
        .padding(.horizontal)
    }
    
    private func metricColumn(title: String, value: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Text(title)
                    .font(.caption)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .foregroundStyle(.secondary)
            }
            Text(value)
                .font(.headline)
                .foregroundStyle(.primary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Edit Sheet View

struct ProductEditSheet: View {
    @Environment(\.dismiss) private var dismiss
    
    @State var product: LocalLoanProduct
    var onSave: (LocalLoanProduct) -> Void
    
    var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Interest & Fees")) {
                    HStack {
                        Text("Base Interest Rate (%)")
                        Spacer()
                        TextField("Rate", value: $product.interestRate, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .foregroundStyle(Color(red: 0.48, green: 0.18, blue: 0.95))
                    }
                    
                    HStack {
                        Text("Processing Fee (%)")
                        Spacer()
                        TextField("Fee", value: $product.processingFee, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .foregroundStyle(Color(red: 0.48, green: 0.18, blue: 0.95))
                    }
                }
                
                Section(header: Text("Eligibility")) {
                    HStack {
                        Text("Minimum Credit Score")
                        Spacer()
                        TextField("Score", value: $product.minCreditScore, format: .number)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .foregroundStyle(Color(red: 0.48, green: 0.18, blue: 0.95))
                    }
                }
            }
            .navigationTitle("Edit \(product.name)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(action: {
                        dismiss()
                    }) {
                        Image(systemName: "xmark")
                            .fontWeight(.semibold)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: {
                        onSave(product)
                        dismiss()
                    }) {
                        Image(systemName: "checkmark")
                            .fontWeight(.bold)
                    }
                }
            }
        }
    }
}

#Preview {
    LoanProductsConfigView()
}
