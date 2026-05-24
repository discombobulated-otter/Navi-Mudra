import SwiftUI

// MARK: - Alert Banner
// A warning banner shown when there are overdue loans.
// Has an orange warning icon, text message, and a chevron to indicate it's tappable.

struct AlertBanner: View {
    
    // Number of overdue loans to show in the message
    let overdueCount: Int
    
    var body: some View {
        HStack(spacing: 14) {
            
            // Warning triangle icon with orange background circle
            ZStack {
                Circle()
                    .fill(Color.orange.opacity(0.15))
                    .frame(width: 40, height: 40)
                
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.body)
                    .foregroundStyle(.orange)
            }
            
            // Text content: main message and subtitle
            VStack(alignment: .leading, spacing: 3) {
                Text("\(overdueCount) loans overdue")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(.primary)
                
                Text("Tap to review and follow up")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            // Chevron arrow on the right to show it's tappable
            Image(systemName: "chevron.right")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .contentShape(RoundedRectangle(cornerRadius: 16))
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(uiColor: .systemBackground))
                .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
        )
        .overlay(
            // Subtle orange left border to highlight the alert
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.orange.opacity(0.3), lineWidth: 1)
        )
    }
}

// MARK: - Preview

#Preview {
    AlertBanner(overdueCount: 5)
        .padding()
        .background(Color(uiColor: .systemGroupedBackground))
}
