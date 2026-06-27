import SwiftUI
import RealityKit
import ARKit
import Combine

struct ARGameView: View {
    @EnvironmentObject var firebase: FirebaseManager
    @State private var activePanel: ActivePanel = .none
    @State private var showPetSetup = false
    @State private var showLogoutConfirm = false
    @State private var showChat = false
    @State private var decayTimer: Timer? = nil
    @State private var hudVisible = false

    enum ActivePanel { case none, care, tasks }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
            ARViewContainerFinal(petType: firebase.petData.type).ignoresSafeArea()

            // Top bar
            topBar
                .padding(.top, 56)
                .padding(.horizontal, 16)
                .opacity(hudVisible ? 1 : 0)
                .offset(y: hudVisible ? 0 : -10)
                .animation(.spring(response: 0.45, dampingFraction: 0.80).delay(0.15), value: hudVisible)

            // Speech bubble — positioned below the top bar
            // Speech bubble — floats above the bottom HUD
            VStack {
                Spacer()
                SpeechBubbleView(text: firebase.petData.speechBubbleText)
                    .padding(.bottom, 160)
            }

            // Bottom HUD
            VStack {
                Spacer()
                bottomHUD
                    .opacity(hudVisible ? 1 : 0)
                    .offset(y: hudVisible ? 0 : 20)
                    .animation(.spring(response: 0.45, dampingFraction: 0.80).delay(0.20), value: hudVisible)
            }

            // Care panel
            if activePanel == .care {
                dimOverlay { activePanel = .none }
                VStack {
                    Spacer()
                    CarePanelView(isOpen: true) {
                        withAnimation(.spring(response: 0.32)) { activePanel = .none }
                    }
                    .padding(.horizontal, 14)
                    .padding(.bottom, 150)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }

            // Tasks panel
            if activePanel == .tasks {
                dimOverlay { activePanel = .none }
                VStack {
                    Spacer()
                    TasksPanelView(isOpen: true) {
                        withAnimation(.spring(response: 0.32)) { activePanel = .none }
                    }
                    .padding(.horizontal, 14)
                    .padding(.bottom, 150)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }

            // Logout confirmation
            if showLogoutConfirm {
                LogoutConfirmOverlay(
                    trainerName: firebase.trainerName,
                    onConfirm: {
                        showLogoutConfirm = false
                        do { try firebase.signOut() } catch {
                            firebase.showAlert("Sign out failed: \(error.localizedDescription)", type: .error)
                        }
                    },
                    onCancel: {
                        withAnimation(.easeOut(duration: 0.18)) { showLogoutConfirm = false }
                    }
                )
                .transition(.opacity)
            }
        }
        .onAppear {
            firebase.checkAndResetDailyTasks()
            startDecayTimer()
            withAnimation { hudVisible = true }
        }
        .onDisappear { decayTimer?.invalidate() }
        .sheet(isPresented: $showPetSetup) {
            PetSetupView(isFirstTime: false).environmentObject(firebase)
        }
        .navigationDestination(isPresented: $showChat) {
            ChatView().environmentObject(firebase)
        }
        .navigationBarHidden(true)
        } // end NavigationStack
    }

    // MARK: - Dim overlay
    private func dimOverlay(onTap: @escaping () -> Void) -> some View {
        Color.black.opacity(0.45)
            .ignoresSafeArea()
            .onTapGesture { withAnimation(.spring(response: 0.30)) { onTap() } }
            .transition(.opacity)
    }

    // MARK: - Top Bar
    private var topBar: some View {
        HStack(spacing: 10) {
            // Player pill — tappable for logout
            Button {
                withAnimation(.spring(response: 0.30, dampingFraction: 0.80)) {
                    showLogoutConfirm = true
                }
            } label: {
                HStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .fill(LinearGradient(
                                colors: [Color.teal, Color.tealDark],
                                startPoint: .topLeading, endPoint: .bottomTrailing))
                            .frame(width: 30, height: 30)
                        Image(systemName: "person.fill")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.white)
                    }
                    Text(firebase.trainerName)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(Color.white.opacity(0.88))
                        .lineLimit(1)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundColor(Color.white.opacity(0.40))
                }
                .padding(.leading, 5)
                .padding(.trailing, 12)
                .padding(.vertical, 5)
                .background(.ultraThinMaterial)
                .background(Color.white.opacity(0.10))
                .clipShape(Capsule())
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.16), lineWidth: 1))
                .shadow(color: .black.opacity(0.18), radius: 8, y: 3)
            }
            .buttonStyle(.plain)

            Spacer()

            // Coins
            HStack(spacing: 5) {
                Image(systemName: "bitcoinsign.circle.fill")
                    .font(.system(size: 13))
                    .foregroundColor(Color(red: 1.0, green: 0.82, blue: 0.32))
                Text("\(max(0, firebase.userData.coins))")
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                    .foregroundColor(Color.white.opacity(0.88))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(.ultraThinMaterial)
            .background(Color.white.opacity(0.10))
            .clipShape(Capsule())
            .overlay(Capsule().strokeBorder(Color.white.opacity(0.16), lineWidth: 1))
            .shadow(color: .black.opacity(0.18), radius: 8, y: 3)

            // Mood icon
            moodIcon
                .frame(width: 36, height: 36)
                .background(.ultraThinMaterial)
                .background(Color.white.opacity(0.10))
                .clipShape(Circle())
                .overlay(Circle().strokeBorder(Color.white.opacity(0.16), lineWidth: 1))
                .shadow(color: .black.opacity(0.18), radius: 8, y: 3)
        }
    }

    private var moodIcon: some View {
        let pet = firebase.petData
        let (icon, color): (String, Color) = {
            if pet.health < 30    { return ("cross.circle.fill",  Color(red: 1.0, green: 0.45, blue: 0.45)) }
            if pet.energy < 25    { return ("moon.zzz.fill",      Color(red: 0.68, green: 0.65, blue: 1.0)) }
            if pet.fullness < 25  { return ("fork.knife",         Color(red: 1.0,  green: 0.82, blue: 0.32)) }
            if pet.happiness < 35 { return ("heart.slash.fill",   Color(red: 1.0, green: 0.45, blue: 0.45)) }
            if pet.happiness > 80 { return ("heart.fill",         Color(red: 0.42, green: 0.88, blue: 0.82)) }
            return ("face.smiling",       Color(red: 0.55, green: 0.88, blue: 0.88))
        }()
        return Image(systemName: icon)
            .font(.system(size: 15, weight: .semibold))
            .foregroundColor(color)
    }

    // MARK: - Bottom HUD
    private var bottomHUD: some View {
        VStack(spacing: 0) {
            if firebase.userPets.count > 1 {
                HStack(spacing: 10) {
                    ForEach(Array(firebase.userPets.keys.sorted()), id: \.self) { petId in
                        if let pet = firebase.userPets[petId] {
                            PetSlotButton(petId: petId, pet: pet,
                                          isActive: petId == firebase.currentPetId)
                        }
                    }
                }
                .padding(.vertical, 8)
                .padding(.horizontal, 16)
                .background(.ultraThinMaterial)
                .background(Color.white.opacity(0.10))
                .overlay(Rectangle().frame(height: 0.5)
                    .foregroundColor(Color.white.opacity(0.18)), alignment: .top)
            }

            statGrid
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(.ultraThinMaterial)
                .background(Color.white.opacity(0.10))
                .overlay(Rectangle().frame(height: 0.5)
                    .foregroundColor(Color.white.opacity(0.18)), alignment: .top)

            navBar
        }
    }

    private var statGrid: some View {
        HStack(spacing: 8) {
            VStack(spacing: 6) {
                MiniStatCard(icon: "heart.fill",   label: "Health",   value: Int(firebase.petData.health),    color: Color(red: 1.0,  green: 0.42, blue: 0.52))
                MiniStatCard(icon: "fork.knife",   label: "Fullness", value: Int(firebase.petData.fullness),  color: Color(red: 0.35, green: 0.82, blue: 0.60))
            }
            VStack(spacing: 6) {
                MiniStatCard(icon: "face.smiling", label: "Happy",    value: Int(firebase.petData.happiness), color: Color(red: 0.42, green: 0.80, blue: 0.98))
                MiniStatCard(icon: "bolt.fill",    label: "Energy",   value: Int(firebase.petData.energy),    color: Color(red: 1.0,  green: 0.80, blue: 0.30))
            }
        }
    }

    private var navBar: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 2) {
                Text(firebase.petData.name)
                    .font(.system(size: 15, weight: .bold, design: .serif))
                    .foregroundColor(Color.white.opacity(0.90))
                HStack(spacing: 4) {
                    Image(systemName: "seal.fill")
                        .font(.system(size: 9))
                        .foregroundColor(Color.tealLight.opacity(0.75))
                    Text("Lv.\(firebase.petData.level)  ·  Bond \(Int(firebase.petData.bond))")
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .foregroundColor(Color.white.opacity(0.42))
                }
            }
            .padding(.leading, 18)

            Spacer()

            HStack(spacing: 2) {
                NavBtn(icon: "bubble.left.fill", label: "Chat", isActive: showChat) { showChat = true }
                NavBtn(icon: "cross.circle", label: "Care",  isActive: activePanel == .care)  { withAnimation(.spring(response: 0.30)) { activePanel = activePanel == .care  ? .none : .care  } }
                NavBtn(icon: "list.bullet",  label: "Tasks", isActive: activePanel == .tasks, badge: firebase.remainingTaskCount) { withAnimation(.spring(response: 0.30)) { activePanel = activePanel == .tasks ? .none : .tasks } }
                NavBtn(icon: "plus",         label: "Add",   isActive: false)                 { showPetSetup = true }
            }
            .padding(.trailing, 8)
        }
        .frame(height: 66)
        .background(.ultraThinMaterial)
        .background(Color.white.opacity(0.12))
        .overlay(Rectangle().frame(height: 0.5)
            .foregroundColor(Color.white.opacity(0.22)), alignment: .top)
    }

    private func startDecayTimer() {
        decayTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { _ in
            Task { @MainActor in
                firebase.updateStatsOverTime()
                await firebase.savePetData()
            }
        }
    }
}

// MARK: - Logout Confirm Overlay
struct LogoutConfirmOverlay: View {
    let trainerName: String
    let onConfirm: () -> Void
    let onCancel: () -> Void

    @State private var scale: CGFloat = 0.86
    @State private var opacity: Double = 0

    var body: some View {
        ZStack {
            Color.black.opacity(0.50).ignoresSafeArea()
                .onTapGesture { onCancel() }

            VStack(spacing: 0) {
                // Avatar
                ZStack {
                    Circle()
                        .fill(LinearGradient(colors: [Color.teal, Color.tealDark],
                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 60, height: 60)
                    Image(systemName: "person.fill")
                        .font(.system(size: 24, weight: .medium))
                        .foregroundColor(.white)
                }
                .padding(.top, 28)
                .padding(.bottom, 14)

                Text(trainerName)
                    .font(.system(size: 17, weight: .semibold, design: .serif))
                    .foregroundColor(Color.white.opacity(0.88))

                Text("Sign out of your account?")
                    .font(.system(size: 13))
                    .foregroundColor(Color.white.opacity(0.40))
                    .padding(.top, 4)
                    .padding(.bottom, 24)

                // Divider
                Rectangle()
                    .fill(Color.white.opacity(0.10))
                    .frame(height: 0.5)

                // Buttons
                HStack(spacing: 0) {
                    // Cancel
                    Button(action: onCancel) {
                        Text("Cancel")
                            .font(.system(size: 15, weight: .medium, design: .monospaced))
                            .foregroundColor(Color.white.opacity(0.55))
                            .frame(maxWidth: .infinity, minHeight: 50)
                    }
                    .buttonStyle(.plain)

                    Rectangle()
                        .fill(Color.white.opacity(0.10))
                        .frame(width: 0.5, height: 50)

                    // Sign Out — destructive
                    Button(action: onConfirm) {
                        Text("Sign Out")
                            .font(.system(size: 15, weight: .semibold, design: .monospaced))
                            .foregroundColor(Color(red: 1.0, green: 0.40, blue: 0.40))
                            .frame(maxWidth: .infinity, minHeight: 50)
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(width: 300)
            .background(.ultraThinMaterial)
            .background(Color.white.opacity(0.10))
            .cornerRadius(20)
            .overlay(RoundedRectangle(cornerRadius: 20)
                .strokeBorder(Color.white.opacity(0.16), lineWidth: 1))
            .shadow(color: .black.opacity(0.40), radius: 36)
            .scaleEffect(scale)
            .opacity(opacity)
        }
        .onAppear {
            withAnimation(.spring(response: 0.34, dampingFraction: 0.70)) {
                scale = 1; opacity = 1
            }
        }
    }
}

// MARK: - Nav Button
struct NavBtn: View {
    let icon: String
    let label: String
    let isActive: Bool
    var badge: Int = 0
    let action: () -> Void
    @State private var pressed = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: 3) {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: isActive ? icon + ".fill" : icon)
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(isActive ? Color.tealLight : Color.white.opacity(0.38))
                        .frame(width: 34, height: 26)
                        .scaleEffect(pressed ? 0.88 : 1)
                        .animation(.spring(response: 0.20, dampingFraction: 0.65), value: pressed)
                    if badge > 0 {
                        Circle()
                            .fill(Color(red: 1.0, green: 0.38, blue: 0.38))
                            .frame(width: 8, height: 8)
                            .offset(x: 2, y: -1)
                    }
                }
                Text(label)
                    .font(.system(size: 9, weight: .medium, design: .monospaced))
                    .foregroundColor(isActive ? Color.tealLight : Color.white.opacity(0.30))
            }
            .frame(width: 56, height: 52)
            .background(isActive ? Color.teal.opacity(0.18) : Color.white.opacity(0.04))
            .background(isActive ? .regularMaterial : .ultraThinMaterial)
            .cornerRadius(10)
            .overlay(RoundedRectangle(cornerRadius: 10)
                .strokeBorder(isActive ? Color.teal.opacity(0.35) : Color.clear, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in pressed = true }
                .onEnded   { _ in pressed = false }
        )
    }
}

// MARK: - Mini Stat Card
struct MiniStatCard: View {
    let icon: String
    let label: String
    let value: Int
    let color: Color

    private var barColor: Color {
        value > 55 ? color : value > 28 ? Color(red: 1.0, green: 0.78, blue: 0.30) : Color(red: 1.0, green: 0.38, blue: 0.38)
    }

    var body: some View {
        HStack(spacing: 9) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(barColor)
                .frame(width: 16)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 0) {
                    Text(label.uppercased())
                        .font(.system(size: 8, weight: .semibold))
                        .foregroundColor(Color.white.opacity(0.32))
                        .kerning(0.5)
                    Spacer()
                    Text("\(value)%")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundColor(Color.white.opacity(0.72))
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.08))
                        Capsule()
                            .fill(barColor)
                            .frame(width: geo.size.width * CGFloat(max(0, min(100, value))) / 100)
                            .animation(.easeOut(duration: 0.4), value: value)
                    }
                }
                .frame(height: 4)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(.ultraThinMaterial)
        .background(Color.white.opacity(0.10))
        .cornerRadius(11)
        .overlay(RoundedRectangle(cornerRadius: 11)
            .strokeBorder(Color.white.opacity(0.14), lineWidth: 1))
        .shadow(color: .black.opacity(0.10), radius: 4, y: 2)
    }
}

// MARK: - Speech Bubble
struct SpeechBubbleView: View {
    let text: String
    @State private var offsetY: CGFloat = 0
    @State private var appeared = false

    var body: some View {
        VStack(spacing: 0) {
            Text(text)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(Color(red: 0.10, green: 0.14, blue: 0.16))
                .padding(.horizontal, 18)
                .padding(.vertical, 9)
                .background(Color.white.opacity(0.94))
                .clipShape(Capsule())
                .shadow(color: .black.opacity(0.18), radius: 12, y: 4)
            Triangle()
                .fill(Color.white.opacity(0.94))
                .frame(width: 12, height: 7)
        }
        .offset(y: offsetY)
        .scaleEffect(appeared ? 1 : 0.82)
        .opacity(appeared ? 1 : 0)
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.68)) { appeared = true }
            withAnimation(.easeInOut(duration: 2.8).repeatForever(autoreverses: true).delay(0.5)) {
                offsetY = -8
            }
        }
    }
}

struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: rect.midX, y: rect.maxY))
            p.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
            p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            p.closeSubpath()
        }
    }
}

// MARK: - Pet Slot Button
struct PetSlotButton: View {
    @EnvironmentObject var firebase: FirebaseManager
    let petId: String
    let pet: PetData
    let isActive: Bool
    @State private var scale: CGFloat = 1

    private var petIcon: String {
        switch pet.type {
        case "a": return "cat.fill"
        case "b": return "pawprint.fill"
        case "c": return "bird.fill"
        default:  return "pawprint.fill"
        }
    }

    var body: some View {
        VStack(spacing: 4) {
            ZStack {
                Circle()
                    .fill(isActive ? Color.teal.opacity(0.22) : Color.white.opacity(0.07))
                    .frame(width: 44, height: 44)
                    .overlay(Circle().strokeBorder(
                        isActive ? Color.teal : Color.white.opacity(0.12),
                        lineWidth: isActive ? 2 : 1))
                    .shadow(color: isActive ? Color.teal.opacity(0.35) : .clear, radius: 8)
                Image(systemName: petIcon)
                    .font(.system(size: 17, weight: .medium))
                    .foregroundColor(isActive ? Color.tealLight : Color.white.opacity(0.42))
            }
            .scaleEffect(scale)
            Text(pet.name)
                .font(.system(size: 9, weight: .medium))
                .foregroundColor(isActive ? Color.white.opacity(0.88) : Color.white.opacity(0.30))
                .lineLimit(1)
        }
        .onTapGesture {
            withAnimation(.spring(response: 0.28)) { scale = 1.12 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
                withAnimation(.spring()) { scale = 1 }
                Task { await firebase.selectPet(id: petId) }
            }
        }
    }
}

// MARK: - Pet Card (kept for compatibility)
struct PetCardView: View {
    @EnvironmentObject var firebase: FirebaseManager
    var body: some View {
        Text(firebase.petData.name)
            .font(.system(size: 15, weight: .bold, design: .serif))
            .foregroundColor(Color.white.opacity(0.88))
            .padding(.horizontal, 18).padding(.vertical, 6)
            .background(.ultraThinMaterial)
            .clipShape(Capsule())
            .overlay(Capsule().strokeBorder(Color.white.opacity(0.14), lineWidth: 1))
    }
}

// MARK: - HelixARView
final class HelixARView: ARView, ARSessionDelegate {
    var petType: String = "b"
    private var petAnchor: AnchorEntity?
    private var petEntity: Entity?
    private var hintLabel: UILabel?

    /// Call when the pet type changes so the next tap reloads the correct model.
    func resetPetEntity() {
        if let anchor = petAnchor { scene.removeAnchor(anchor); petAnchor = nil }
        petEntity = nil
    }

    func setup() {
        session.delegate = self
        let config = ARWorldTrackingConfiguration()
        config.planeDetection = [.horizontal]
        session.run(config)
        automaticallyConfigureSession = false
        environment.background = .cameraFeed()

        // Coaching overlay — guides user to scan floor before placing
        let coaching = ARCoachingOverlayView()
        coaching.session = session
        coaching.goal = .horizontalPlane
        coaching.activatesAutomatically = true
        coaching.translatesAutoresizingMaskIntoConstraints = false
        addSubview(coaching)
        NSLayoutConstraint.activate([
            coaching.leadingAnchor.constraint(equalTo: leadingAnchor),
            coaching.trailingAnchor.constraint(equalTo: trailingAnchor),
            coaching.topAnchor.constraint(equalTo: topAnchor),
            coaching.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])

        addTapGesture()
        showHint()
    }

    private func showHint() {
        let label = UILabel()
        label.text = "  Slowly scan the floor, then tap to place  "
        label.font = UIFont.systemFont(ofSize: 13, weight: .semibold)
        label.textColor = .white
        label.backgroundColor = UIColor.black.withAlphaComponent(0.52)
        label.layer.cornerRadius = 14
        label.layer.masksToBounds = true
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        addSubview(label)
        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: centerXAnchor),
            label.topAnchor.constraint(equalTo: topAnchor, constant: 180),
            label.heightAnchor.constraint(equalToConstant: 36)
        ])
        hintLabel = label
        // Auto-hide after 6 seconds
        DispatchQueue.main.asyncAfter(deadline: .now() + 6) {
            UIView.animate(withDuration: 0.5) { label.alpha = 0 }
        }
    }

    private func addTapGesture() {
        addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(handleTap(_:))))
    }

    @objc private func handleTap(_ sender: UITapGestureRecognizer) {
        let loc = sender.location(in: self)
        guard let result = raycast(from: loc, allowing: .estimatedPlane, alignment: .horizontal).first else { return }
        let col = result.worldTransform.columns.3
        if let old = petAnchor { scene.removeAnchor(old); petAnchor = nil }
        placePet(at: SIMD3<Float>(col.x, col.y, col.z))
        if hintLabel?.alpha != 0 {
            UIView.animate(withDuration: 0.35) { self.hintLabel?.alpha = 0 }
        }
    }

    private func placePet(at position: SIMD3<Float>) {
        let anchor = AnchorEntity(world: position)
        let entity: Entity
        if let existing = petEntity {
            entity = existing
        } else {
            do {
                let modelName: String
                switch petType {
                case "a": modelName = "cat"
                case "c": modelName = "bird"
                default:  modelName = "pet"   // "b" = dog
                }
                let loaded = try Entity.load(named: modelName, in: .main)
                let bounds = loaded.visualBounds(relativeTo: nil)
                let maxExtent = max(bounds.extents.x, bounds.extents.y, bounds.extents.z)
                let targetSize: Float
                switch petType {
                case "b": targetSize = 0.52
                case "c": targetSize = 0.30
                default:  targetSize = 0.52   // cat — bumped up from 0.40
                }
                let uniformScale = maxExtent > 0 ? targetSize / maxExtent : 1.0
                loaded.scale = SIMD3<Float>(repeating: uniformScale)
                loaded.position = .zero
                playAllAnimations(on: loaded)
                petEntity = loaded
                entity = loaded
            } catch {
                let mesh = MeshResource.generateSphere(radius: 0.15)
                var mat = SimpleMaterial()
                mat.color = .init(tint: UIColor(red: 0.28, green: 0.65, blue: 0.65, alpha: 1))
                mat.roughness = .float(0.3)
                let fallback = ModelEntity(mesh: mesh, materials: [mat])
                petEntity = fallback
                anchor.addChild(fallback)
                scene.addAnchor(anchor)
                petAnchor = anchor
                return
            }
        }
        anchor.addChild(entity)
        scene.addAnchor(anchor)
        petAnchor = anchor
    }

    private func playAllAnimations(on entity: Entity) {
        for anim in entity.availableAnimations {
            entity.playAnimation(anim.repeat(), transitionDuration: 0.3, startsPaused: false)
        }
        for child in entity.children { playAllAnimations(on: child) }
        if entity.availableAnimations.isEmpty && entity.children.isEmpty {
            var up = entity.transform; up.translation.y += 0.03
            let bob = FromToByAnimation<Transform>(
                name: "bob", from: entity.transform, to: up,
                duration: 2.0, timing: .easeInOut,
                bindTarget: .transform, repeatMode: .autoReverse)
            if let res = try? AnimationResource.generate(with: bob) {
                entity.playAnimation(res, transitionDuration: 0.3, startsPaused: false)
            }
        }
    }
}

// MARK: - AR View Container
struct ARViewContainerFinal: UIViewRepresentable {
    let petType: String
    func makeUIView(context: Context) -> HelixARView {
        let v = HelixARView(frame: .zero)
        v.petType = petType
        v.setup()
        return v
    }
    func updateUIView(_ uiView: HelixARView, context: Context) {
        if uiView.petType != petType {
            uiView.petType = petType
            uiView.resetPetEntity()
        }
    }
}

// MARK: - Pet Chat Panel
// MARK: - Chat View (full page)
struct ChatView: View {
    @EnvironmentObject var firebase: FirebaseManager
    @Environment(\.dismiss) private var dismiss

    @State private var inputText = ""
    @State private var messages: [ChatMessage] = []
    @State private var isThinking = false
    @FocusState private var inputFocused: Bool

    struct ChatMessage: Identifiable {
        let id = UUID()
        let text: String
        let isFromPet: Bool
    }

    private var petSpecies: String {
        switch firebase.petData.type {
        case "a": return "Cat"
        case "b": return "Dog"
        case "c": return "Bird"
        default:  return "Pet"
        }
    }

    var body: some View {
        ZStack {
            Color(red: 0.07, green: 0.09, blue: 0.12).ignoresSafeArea()

            VStack(spacing: 0) {
                // Nav bar
                HStack {
                    Button {
                        dismiss()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 16, weight: .semibold))
                            Text("Back")
                                .font(.system(size: 16, weight: .medium))
                        }
                        .foregroundColor(Color.tealLight)
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Text("Chat with \(firebase.petData.name)")
                        .font(.system(size: 17, weight: .semibold, design: .serif))
                        .foregroundColor(.white)

                    Spacer()
                    // Invisible mirror for centering
                    HStack(spacing: 6) {
                        Image(systemName: "chevron.left")
                        Text("Back")
                    }
                    .opacity(0)
                    .font(.system(size: 16))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .background(Color.white.opacity(0.05))
                .overlay(Rectangle().fill(Color.white.opacity(0.08)).frame(height: 1), alignment: .bottom)

                // Message list
                ScrollViewReader { proxy in
                    ScrollView(showsIndicators: false) {
                        LazyVStack(spacing: 12) {
                            if messages.isEmpty {
                                VStack(spacing: 10) {
                                    Text(firebase.petData.moodEmoji)
                                        .font(.system(size: 48))
                                    Text("Say hello to \(firebase.petData.name)!")
                                        .font(.system(size: 15))
                                        .foregroundColor(Color.white.opacity(0.40))
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.top, 60)
                            }
                            ForEach(messages) { msg in
                                ChatBubble(message: msg)
                                    .id(msg.id)
                            }
                            if isThinking {
                                ThinkingBubble()
                                    .id("anchor_thinking")
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                    }
                    .onChange(of: messages.count) {
                        withAnimation {
                            if let last = messages.last { proxy.scrollTo(last.id, anchor: .bottom) }
                        }
                    }
                    .onChange(of: isThinking) {
                        withAnimation { proxy.scrollTo("anchor_thinking", anchor: .bottom) }
                    }
                }

                // Input row
                HStack(spacing: 10) {
                    TextField("Ask \(firebase.petData.name) something…", text: $inputText)
                        .font(.system(size: 15))
                        .foregroundColor(Color.white.opacity(0.88))
                        .tint(Color.teal)
                        .focused($inputFocused)
                        .onSubmit { sendMessage() }

                    Button(action: sendMessage) {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 32))
                            .foregroundColor(inputText.trimmingCharacters(in: .whitespaces).isEmpty
                                ? Color.white.opacity(0.20) : Color.teal)
                    }
                    .buttonStyle(.plain)
                    .disabled(inputText.trimmingCharacters(in: .whitespaces).isEmpty || isThinking)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(Color.white.opacity(0.07))
                .overlay(Rectangle().fill(Color.white.opacity(0.10)).frame(height: 1), alignment: .top)
            }
        }
        .navigationBarHidden(true)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { inputFocused = true }
        }
    }

    private func sendMessage() {
        let text = inputText.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty, !isThinking else { return }
        inputText = ""
        messages.append(ChatMessage(text: text, isFromPet: false))
        isThinking = true
        Task { await fetchPetReply(userMessage: text) }
    }

    private func fetchPetReply(userMessage: String) async {
        let pet = firebase.petData
        let history = messages.suffix(6).map {
            ["role": $0.isFromPet ? "assistant" : "user", "content": $0.text]
        }

        let systemPrompt = """
        You are \(pet.name), a \(petSpecies) virtual pet.
        YOUR PERSONALITY: \(pet.personality)
        STRICT TOPIC RULE: Only discuss pet life, care, daily activities, your bond with your owner, animal topics, and light chitchat. If asked about unrelated topics (school, news, coding, math, etc.) — act confused or playfully redirect.
        Stats: Health \(Int(pet.health))%, Happiness \(Int(pet.happiness))%, Fullness \(Int(pet.fullness))%, Energy \(Int(pet.energy))%, Bond \(Int(pet.bond)).
        Mood: \(pet.moodEmoji). Let your stats subtly influence how you respond.
        Respond warmly and in character — 2-4 sentences is ideal. Actually engage with what the user says.
        Never break character. Never admit you are an AI.
        """

        let proxyURL = "https://helix-groq.helixfbla.workers.dev/"
        guard let url = URL(string: proxyURL) else { isThinking = false; return }

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.timeoutInterval = 15

        let body: [String: Any] = [
            "systemPrompt": systemPrompt,
            "messages": history + [["role": "user", "content": userMessage]]
        ]

        do {
            req.httpBody = try JSONSerialization.data(withJSONObject: body)
            let (data, response) = try await URLSession.shared.data(for: req)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else {
                await replyWithFallback(pet: pet); return
            }
            let json = try JSONSerialization.jsonObject(with: data) as! [String: Any]
            let reply = json["content"] as? String ?? pet.speechBubbleText
            await MainActor.run {
                isThinking = false
                messages.append(ChatMessage(text: reply.trimmingCharacters(in: .whitespacesAndNewlines), isFromPet: true))
            }
        } catch {
            await replyWithFallback(pet: pet)
        }
    }

    @MainActor
    private func replyWithFallback(pet: PetData) {
        isThinking = false
        messages.append(ChatMessage(text: pet.speechBubbleText, isFromPet: true))
    }
}

// MARK: - Chat Bubble
struct ChatBubble: View {
    let message: ChatView.ChatMessage

    var body: some View {
        HStack {
            if !message.isFromPet { Spacer(minLength: 40) }
            Text(message.text)
                .font(.system(size: 14))
                .foregroundColor(message.isFromPet ? Color.white.opacity(0.88) : .white)
                .padding(.horizontal, 13)
                .padding(.vertical, 9)
                .background(message.isFromPet
                    ? Color.white.opacity(0.10)
                    : Color.teal.opacity(0.80))
                .cornerRadius(16)
                .overlay(RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(message.isFromPet
                        ? Color.white.opacity(0.12) : Color.clear, lineWidth: 1))
            if message.isFromPet { Spacer(minLength: 40) }
        }
    }
}

// MARK: - Thinking Bubble
struct ThinkingBubble: View {
    @State private var dot = 0
    let timer = Timer.publish(every: 0.4, on: .main, in: .common).autoconnect()

    var body: some View {
        HStack {
            Text(["•  •  •", "●  •  •", "•  ●  •", "•  •  ●"][dot % 4])
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(Color.tealLight.opacity(0.70))
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(Color.white.opacity(0.08))
                .cornerRadius(16)
            Spacer(minLength: 40)
        }
        .onReceive(timer) { _ in dot += 1 }
    }
}
