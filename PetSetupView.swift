import SwiftUI

// MARK: - Pet Option Model
struct PetOption {
    let typeId:    String
    let name:      String
    let icon:      String
    let tagline:   String
    let careLevel: Int   // 1 easy → 3 hard
    let activity:  Int   // 1 low  → 3 high
    let accent:    Color
}

private let allPetOptions: [PetOption] = [
    PetOption(typeId: "a", name: "Cat",  icon: "cat.fill",
              tagline: "Independent, curious, low-maintenance.",
              careLevel: 1, activity: 2,
              accent: Color(red: 0.36, green: 0.80, blue: 0.74)),
    PetOption(typeId: "b", name: "Dog",  icon: "pawprint.fill",
              tagline: "Loyal, social, needs daily attention.",
              careLevel: 3, activity: 3,
              accent: Color(red: 0.40, green: 0.68, blue: 0.98)),
    PetOption(typeId: "c", name: "Bird", icon: "bird.fill",
              tagline: "Smart, vocal, thrives on routine.",
              careLevel: 2, activity: 2,
              accent: Color(red: 0.76, green: 0.60, blue: 0.98)),
]

// MARK: - Pet Setup View
struct PetSetupView: View {
    @EnvironmentObject var firebase: FirebaseManager
    let isFirstTime: Bool
    @Environment(\.dismiss) var dismiss

    @State private var selectedType: String? = nil
    @State private var petName = ""
    @FocusState private var nameFocused: Bool
    @State private var appeared = false

    private var canConfirm: Bool {
        selectedType != nil && !petName.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        ZStack {
            Color(red: 0.07, green: 0.09, blue: 0.11).ignoresSafeArea()
            LinearGradient(
                colors: [Color.teal.opacity(0.10), Color.clear],
                startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.40)
            ).ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {

                    // ── Back button ──────────────────────
                    HStack {
                        if !isFirstTime {
                            Button { dismiss() } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: "chevron.left")
                                        .font(.system(size: 13, weight: .semibold))
                                    Text("Back")
                                        .font(.system(size: 15))
                                }
                                .foregroundColor(Color.white.opacity(0.50))
                            }
                            .buttonStyle(.plain)
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 22)
                    .padding(.top, isFirstTime ? 58 : 18)
                    .opacity(appeared ? 1 : 0)
                    .animation(.easeOut(duration: 0.22), value: appeared)

                    // ── Heading ──────────────────────────
                    VStack(alignment: .leading, spacing: 5) {
                        Text(isFirstTime ? "Add your first pet" : "New pet")
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundColor(.white)
                        Text("Choose a type and give it a name.")
                            .font(.system(size: 14))
                            .foregroundColor(Color.white.opacity(0.35))
                    }
                    .padding(.horizontal, 22)
                    .padding(.top, 14)
                    .padding(.bottom, 30)
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : -8)
                    .animation(.easeOut(duration: 0.28).delay(0.06), value: appeared)

                    // ── Section label ────────────────────
                    sectionLabel("Pet Type")

                    // ── Pet type list ────────────────────
                    VStack(spacing: 0) {
                        ForEach(Array(allPetOptions.enumerated()), id: \.element.typeId) { idx, opt in
                            PetOptionRow(
                                opt: opt,
                                isSelected: selectedType == opt.typeId,
                                showDivider: idx < allPetOptions.count - 1
                            ) {
                                withAnimation(.easeOut(duration: 0.16)) { selectedType = opt.typeId }
                            }
                        }
                    }
                    .background(.ultraThinMaterial)
                    .background(Color.white.opacity(0.05))
                    .cornerRadius(14)
                    .overlay(RoundedRectangle(cornerRadius: 14)
                        .strokeBorder(Color.white.opacity(0.09), lineWidth: 1))
                    .padding(.horizontal, 20)
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 10)
                    .animation(.easeOut(duration: 0.30).delay(0.10), value: appeared)

                    // ── Section label ────────────────────
                    sectionLabel("Pet Name")
                        .padding(.top, 26)

                    // ── Name field ───────────────────────
                    HStack(spacing: 11) {
                        Image(systemName: "tag")
                            .font(.system(size: 13))
                            .foregroundColor(nameFocused ? Color.teal : Color.white.opacity(0.26))
                            .frame(width: 18)
                            .animation(.easeOut(duration: 0.15), value: nameFocused)

                        TextField("e.g. Mochi, Biscuit, Luna…", text: $petName)
                            .font(.system(size: 15))
                            .foregroundColor(Color.white.opacity(0.88))
                            .tint(Color.teal)
                            .autocorrectionDisabled()
                            .focused($nameFocused)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 14)
                    .background(.ultraThinMaterial)
                    .background(Color.white.opacity(nameFocused ? 0.09 : 0.05))
                    .cornerRadius(12)
                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(
                        nameFocused ? Color.teal.opacity(0.60) : Color.white.opacity(0.09),
                        lineWidth: 1.5))
                    .padding(.horizontal, 20)
                    .animation(.easeOut(duration: 0.15), value: nameFocused)
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 10)
                    .animation(.easeOut(duration: 0.30).delay(0.18), value: appeared)

                    // ── Confirm ──────────────────────────
                    Button {
                        nameFocused = false
                        guard canConfirm else {
                            firebase.showAlert(
                                selectedType == nil ? "Select a pet type" : "Give your pet a name",
                                type: .warning)
                            return
                        }
                        Task {
                            await firebase.createPet(
                                name: petName.trimmingCharacters(in: .whitespaces),
                                type: selectedType!)
                            if !isFirstTime { dismiss() }
                        }
                    } label: {
                        Text(isFirstTime ? "Add Pet" : "Save")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(canConfirm ? .white : Color.white.opacity(0.22))
                            .frame(maxWidth: .infinity, minHeight: 50)
                            .background(canConfirm ? Color.teal : Color.white.opacity(0.06))
                            .cornerRadius(12)
                            .overlay(RoundedRectangle(cornerRadius: 12)
                                .strokeBorder(canConfirm ? .clear : Color.white.opacity(0.08), lineWidth: 1))
                            .animation(.easeOut(duration: 0.18), value: canConfirm)
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 20)
                    .padding(.top, 18)
                    .opacity(appeared ? 1 : 0)
                    .animation(.easeOut(duration: 0.28).delay(0.24), value: appeared)

                    Spacer().frame(height: 52)
                }
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .interactiveDismissDisabled(isFirstTime)
        .onAppear { appeared = true }
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.system(size: 11, weight: .semibold))
            .tracking(0.8)
            .foregroundColor(Color.white.opacity(0.28))
            .padding(.horizontal, 22)
            .padding(.bottom, 8)
    }
}

// MARK: - Pet Option Row
struct PetOptionRow: View {
    let opt: PetOption
    let isSelected: Bool
    let showDivider: Bool
    let onTap: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Button(action: onTap) {
                HStack(spacing: 14) {

                    // Icon
                    ZStack {
                        RoundedRectangle(cornerRadius: 10)
                            .fill(isSelected ? opt.accent.opacity(0.18) : Color.white.opacity(0.07))
                            .frame(width: 44, height: 44)
                        Image(systemName: opt.icon)
                            .font(.system(size: 18, weight: .medium))
                            .foregroundColor(isSelected ? opt.accent : Color.white.opacity(0.38))
                    }
                    .animation(.easeOut(duration: 0.15), value: isSelected)

                    // Labels
                    VStack(alignment: .leading, spacing: 4) {
                        Text(opt.name)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundColor(Color.white.opacity(isSelected ? 0.92 : 0.65))
                        HStack(spacing: 10) {
                            ratingRow("Care", level: opt.careLevel)
                            Spacer().frame(width: 0)
                            ratingRow("Activity", level: opt.activity)
                        }
                    }

                    Spacer()

                    // Selection ring / check
                    ZStack {
                        Circle()
                            .strokeBorder(isSelected ? opt.accent : Color.white.opacity(0.16), lineWidth: 1.5)
                            .frame(width: 22, height: 22)
                        if isSelected {
                            Circle()
                                .fill(opt.accent)
                                .frame(width: 13, height: 13)
                                .transition(.scale.combined(with: .opacity))
                        }
                    }
                    .animation(.spring(response: 0.22), value: isSelected)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
            }
            .buttonStyle(.plain)

            if showDivider {
                Rectangle()
                    .fill(Color.white.opacity(0.07))
                    .frame(height: 0.5)
                    .padding(.leading, 74)
            }
        }
    }

    @ViewBuilder
    private func ratingRow(_ label: String, level: Int) -> some View {
        HStack(spacing: 4) {
            Text(label)
                .font(.system(size: 11))
                .foregroundColor(Color.white.opacity(0.26))
            HStack(spacing: 3) {
                ForEach(1...3, id: \.self) { i in
                    Capsule()
                        .fill(i <= level
                              ? (isSelected ? opt.accent.opacity(0.80) : Color.white.opacity(0.35))
                              : Color.white.opacity(0.10))
                        .frame(width: 8, height: 4)
                }
            }
        }
    }
}

// MARK: - Placeholder helper
extension View {
    func placeholder<C: View>(when show: Bool,
                              @ViewBuilder placeholder: () -> C) -> some View {
        ZStack(alignment: .leading) { placeholder().opacity(show ? 1 : 0); self }
    }
}
