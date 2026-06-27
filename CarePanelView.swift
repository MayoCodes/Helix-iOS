import SwiftUI

struct CarePanelView: View {
    @EnvironmentObject var firebase: FirebaseManager
    let isOpen: Bool
    let onClose: () -> Void

    var ct: CostTracking { firebase.userData.costTracking }

    var budgetPct: Double {
        guard ct.monthlyBudget > 0 else { return 1 }
        return Double(max(0, ct.budgetRemaining)) / Double(ct.monthlyBudget)
    }
    var isLow: Bool { budgetPct < 0.20 }

    var body: some View {
        PanelContainer(title: "Pet Care", onClose: onClose) {
            careGrid.padding(.bottom, 18)
            budgetCard
        }
    }

    private var careGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            CareButton(icon: "fork.knife",  label: "Feed",         cost: "$2",  accent: Color(red: 0.32, green: 0.85, blue: 0.60)) { Task { await firebase.feedPet() } }
            CareButton(icon: "figure.run",  label: "Play",         cost: "$2",  accent: Color(red: 0.45, green: 0.78, blue: 0.98)) { Task { await firebase.playWithPet() } }
            CareButton(icon: "moon.fill",   label: "Rest",         cost: "Free", accent: Color(red: 0.68, green: 0.62, blue: 0.98)) { Task { await firebase.restPet() } }
            CareButton(icon: "stethoscope", label: "Health Check", cost: "$50",  accent: Color(red: 1.0,  green: 0.62, blue: 0.42)) { Task { await firebase.healthCheck() } }
        }
    }

    private var barFill: Color {
        isLow ? Color(red: 1.0, green: 0.42, blue: 0.42) : Color.teal
    }

    private var remainingColor: Color {
        isLow ? Color(red: 1.0, green: 0.48, blue: 0.48) : Color.white.opacity(0.88)
    }

    private var budgetCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("MONTHLY BUDGET")
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .tracking(1.8)
                .foregroundColor(Color.white.opacity(0.28))
            HStack(alignment: .firstTextBaseline) {
                Text("$\(max(0, ct.budgetRemaining))")
                    .font(.system(size: 22, weight: .bold, design: .monospaced))
                    .foregroundColor(remainingColor)
                Text(" remaining")
                    .font(.system(size: 13))
                    .foregroundColor(Color.white.opacity(0.32))
                Spacer()
                Text("of $\(ct.monthlyBudget)")
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundColor(Color.white.opacity(0.25))
            }
            budgetBar
            Divider().overlay(Color.white.opacity(0.07))
            VStack(spacing: 10) {
                BudgetRow(icon: "fork.knife",   label: "Food & Supplies",  value: ct.foodSpent, accent: Color(red: 0.32, green: 0.85, blue: 0.60))
                BudgetRow(icon: "stethoscope",  label: "Health Care",       value: ct.vetSpent,  accent: Color(red: 1.0,  green: 0.62, blue: 0.42))
                BudgetRow(icon: "figure.run",   label: "Toys & Activities", value: ct.toySpent,  accent: Color(red: 0.45, green: 0.78, blue: 0.98))
            }
        }
        .padding(15)
        .background(.ultraThinMaterial)
        .background(Color.white.opacity(0.08))
        .cornerRadius(16)
        .overlay(RoundedRectangle(cornerRadius: 16)
            .strokeBorder(Color.white.opacity(0.14), lineWidth: 1))
        .shadow(color: .black.opacity(0.08), radius: 8, y: 3)
    }

    private var budgetBar: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.08)).frame(height: 7)
                Capsule()
                    .fill(barFill)
                    .frame(width: max(0, geo.size.width * CGFloat(budgetPct)), height: 7)
                    .animation(.easeOut(duration: 0.5), value: budgetPct)
            }
        }.frame(height: 7)
    }
}

// MARK: - Care Button
struct CareButton: View {
    let icon: String
    let label: String
    let cost: String
    let accent: Color
    let action: () -> Void
    @State private var pressed = false

    var isFree: Bool { cost == "Free" }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 13)
                        .fill(accent.opacity(0.14))
                        .frame(width: 48, height: 48)
                    Image(systemName: icon)
                        .font(.system(size: 20, weight: .medium))
                        .foregroundColor(accent)
                }
                VStack(spacing: 3) {
                    Text(label)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(Color.white.opacity(0.78))
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.85)
                    Text(cost)
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundColor(isFree
                            ? Color(red: 0.32, green: 0.85, blue: 0.60)
                            : Color(red: 1.0, green: 0.82, blue: 0.32))
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(.ultraThinMaterial)
            .background(pressed ? Color.white.opacity(0.14) : Color.white.opacity(0.08))
            .cornerRadius(16)
            .overlay(RoundedRectangle(cornerRadius: 16)
                .strokeBorder(pressed ? accent.opacity(0.55) : Color.white.opacity(0.13), lineWidth: 1))
            .scaleEffect(pressed ? 0.95 : 1)
            .shadow(color: pressed ? accent.opacity(0.25) : .black.opacity(0.08), radius: 10)
            .animation(.spring(response: 0.20, dampingFraction: 0.68), value: pressed)
        }
        .buttonStyle(.plain)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in pressed = true }
                .onEnded   { _ in pressed = false }
        )
    }
}

// MARK: - Budget Row
struct BudgetRow: View {
    let icon: String
    let label: String
    let value: Int
    let accent: Color

    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 7)
                    .fill(accent.opacity(0.12))
                    .frame(width: 26, height: 26)
                Image(systemName: icon)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(accent.opacity(0.82))
            }
            Text(label)
                .font(.system(size: 13))
                .foregroundColor(Color.white.opacity(0.44))
            Spacer()
            Text("$\(value)")
                .font(.system(size: 13, weight: .semibold, design: .monospaced))
                .foregroundColor(Color.white.opacity(0.68))
        }
    }
}

struct BudgetCatRow: View {
    let label: String
    let value: Int
    var body: some View {
        HStack {
            Text(label).font(.system(size: 11, design: .monospaced)).foregroundColor(Color.white.opacity(0.35))
            Spacer()
            Text("$\(value)").font(.system(size: 11, weight: .semibold, design: .monospaced)).foregroundColor(Color.white.opacity(0.60))
        }
    }
}
