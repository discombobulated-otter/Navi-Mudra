import SwiftUI

// MARK: - KPI Metrics Row
// Displays three small metric cards in a horizontal row.
// Each card shows a label (e.g. "NPA Ratio"), a big value (e.g. "2.4%"),
// and a colored status badge (WARNING, URGENT, STABLE).

struct KPIMetricsRow: View {
    
    // The three metric items to display
    let metrics: [KPIMetric]
    
    var body: some View {
        HStack(spacing: 12) {
            // Show each metric as a card
            ForEach(metrics) { metric in
                KPIMetricCard(metric: metric)
            }
        }
    }
}

// MARK: - Single KPI Metric Card
// One card in the KPI row — shows label, value, and status badge

struct KPIMetricCard: View {
    let metric: KPIMetric
    
    var body: some View {
        VStack(spacing: 8) {
            // Label at the top (e.g. "NPA Ratio")
            Text(metric.label)
                .font(.caption)
                .foregroundStyle(.secondary)
            
            // Big value in the middle (e.g. "2.4%")
            Text(metric.value)
                .font(.title3)
                .fontWeight(.bold)
                .foregroundStyle(.primary)
            

        }
        .frame(maxWidth: .infinity) // Each card takes equal width
        .padding(.vertical, 14)
        .padding(.horizontal, 8)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(uiColor: .systemBackground))
                .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color(uiColor: .systemGray5), lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(metric.label), \(metric.value)")
    }
}

// MARK: - KPI Metric Data Model
// Holds the data for one KPI card (label, value, status)

struct KPIMetric: Identifiable {
    let id = UUID()
    let label: String    // e.g. "NPA Ratio"
    let value: String    // e.g. "2.4%"
    let status: MetricStatus  // .stable, .warning, or .urgent
}

// MARK: - Preview

#Preview {
    KPIMetricsRow(metrics: [
        KPIMetric(label: "NPA Ratio", value: "2.4%", status: .warning),
        KPIMetric(label: "Pending", value: "18", status: .urgent),
        KPIMetric(label: "Due Today", value: "₹3.8L", status: .stable)
    ])
    .padding()
    .background(Color(uiColor: .systemGroupedBackground))
}
