import SwiftUI

struct SidebarNavView: View {
    @EnvironmentObject var firebase: FirebaseManager
    @Binding var activePanel: ARGameView.ActivePanel
    @Binding var showPetSetup: Bool

    var body: some View {
        VStack(spacing: 4) {
            Spacer()

            NavItem(icon: "house.fill", label: "Home", isActive: activePanel == .none) {
                activePanel = .none
            }

            NavItem(icon: "cart.fill", label: "Shop", isActive: false) {
                activePanel = .none
                // Shop nav — expandable in future
            }

            NavItem(icon: "heart.fill", label: "Care", isActive: activePanel == .care) {
                activePanel = activePanel == .care ? .none : .care
            }

            NavItem(icon: "checklist", label: "Tasks", isActive: activePanel == .tasks,
                    badge: firebase.remainingTaskCount) {
                activePanel = activePanel == .tasks ? .none : .tasks
            }

            Divider()
                .frame(width: 38)
                .overlay(Color.teal.opacity(0.2))
                .padding(.vertical, 4)

            NavItem(icon: "plus", label: "Add Pet", isActive: false) {
                showPetSetup = true
            }

            NavItem(icon: "info.circle", label: "Info", isActive: false) {
                // Info
            }

            Spacer()
        }
        .frame(width: 82)
        .padding(.top, 80)
    }
}

struct NavItem: View {
    let icon: String
    let label: String
    let isActive: Bool
    var badge: Int = 0
    let action: () -> Void

    @State private var pressed = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                ZStack(alignment: .topTrailing) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14)
                            .fill(isActive ? Color.teal : Color.glass)
                            .frame(width: 46, height: 46)
                            .shadow(color: isActive ? Color.teal.opacity(0.6) : .clear, radius: 10)

                        Image(systemName: icon)
                            .font(.system(size: 18, weight: .medium))
                            .foregroundColor(isActive ? .white : Color.tealLight)
                    }

                    if badge > 0 {
                        ZStack {
                            Circle().fill(Color.helixRed).frame(width: 16, height: 16)
                            Text("!")
                                .font(.system(size: 8, weight: .black))
                                .foregroundColor(.white)
                        }
                        .offset(x: 4, y: -4)
                    }
                }

                Text(label)
                    .font(.system(size: 9, weight: .black, design: .monospaced))
                    .foregroundColor(isActive ? Color.tealLight : Color.white.opacity(0.42))
                    .textCase(.uppercase)
            }
            .frame(width: 66)
            .padding(.vertical, 9)
            .scaleEffect(pressed ? 1.08 : 1)
            .offset(x: isActive ? 6 : 0)
        }
        .buttonStyle(.plain)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in withAnimation(.spring(response: 0.2)) { pressed = true } }
                .onEnded   { _ in withAnimation(.spring(response: 0.3)) { pressed = false } }
        )
    }
}
