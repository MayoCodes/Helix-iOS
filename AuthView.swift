import SwiftUI

// MARK: - Splash / Landing View
struct SplashView: View {
    let onGetStarted: () -> Void
    @State private var appeared = false

    var body: some View {
        ZStack {
            // ── Animated glass background ────────────────
            GlassBackground()

            VStack(spacing: 0) {
                Spacer()

                // Logo circle
                ZStack {
                    Circle()
                        .fill(Color.white)
                        .frame(width: 148, height: 148)
                        .shadow(color: Color.teal.opacity(0.20), radius: 24, y: 6)
                    Image("logo")
                        .resizable()
                        .scaledToFill()
                        .frame(width: 110, height: 110)
                        .clipShape(Circle())
                }
                .scaleEffect(appeared ? 1 : 0.75)
                .opacity(appeared ? 1 : 0)
                .animation(.spring(response: 0.55, dampingFraction: 0.70), value: appeared)

                Spacer().frame(height: 36)

                // Title
                VStack(spacing: 8) {
                    Text("Helix")
                        .font(.system(size: 42, weight: .bold, design: .serif))
                        .foregroundColor(Color(red: 0.08, green: 0.10, blue: 0.12))
                    Text("AR Pet Companion")
                        .font(.system(size: 16, weight: .medium, design: .monospaced))
                        .foregroundColor(Color(red: 0.25, green: 0.42, blue: 0.45))
                        .tracking(2)
                        .textCase(.uppercase)
                }
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 12)
                .animation(.easeOut(duration: 0.4).delay(0.15), value: appeared)

                Spacer().frame(height: 24)

                // Tagline
                Text("Raise, bond, and explore with your\nvirtual pet in the real world.")
                    .font(.system(size: 15))
                    .foregroundColor(Color(red: 0.20, green: 0.32, blue: 0.35))
                    .multilineTextAlignment(.center)
                    .lineSpacing(5)
                    .padding(.horizontal, 48)
                    .opacity(appeared ? 1 : 0)
                    .animation(.easeOut(duration: 0.35).delay(0.22), value: appeared)

                Spacer()

                // Get Started button
                Button(action: onGetStarted) {
                    Text("Get Started")
                        .font(.system(size: 17, weight: .semibold, design: .monospaced))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity, minHeight: 54)
                        .background(
                            ZStack {
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(Color.teal.opacity(0.75))
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(.ultraThinMaterial.opacity(0.3))
                            }
                        )
                        .overlay(RoundedRectangle(cornerRadius: 16)
                            .strokeBorder(Color.white.opacity(0.30), lineWidth: 1))
                        .shadow(color: Color.teal.opacity(0.40), radius: 20, y: 6)
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 28)
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 20)
                .animation(.easeOut(duration: 0.38).delay(0.30), value: appeared)

                Spacer().frame(height: 60)
            }
        }
        .onAppear { appeared = true }
    }
}

// MARK: - Auth View
struct AuthView: View {
    @EnvironmentObject var firebase: FirebaseManager

    @State private var showSplash    = true
    @State private var isSignUp      = false
    @State private var email         = ""
    @State private var password      = ""
    @State private var name          = ""
    @State private var isLoading     = false
    @State private var googleBusy    = false
    @State private var errorMsg: String? = nil
    @State private var appeared      = false

    var body: some View {
        ZStack {
            if showSplash {
                SplashView {
                    withAnimation(.easeInOut(duration: 0.45)) { showSplash = false }
                }
                .transition(.asymmetric(
                    insertion: .opacity,
                    removal: .move(edge: .leading).combined(with: .opacity)
                ))
            } else {
                authContent
                    .transition(.asymmetric(
                        insertion: .move(edge: .trailing).combined(with: .opacity),
                        removal: .opacity
                    ))
            }
        }
        .animation(.easeInOut(duration: 0.45), value: showSplash)
    }

    private var authContent: some View {
        ZStack {
            GlassBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    Spacer().frame(height: 60)

                    // Logo
                    ZStack {
                        Circle()
                            .fill(.ultraThinMaterial)
                            .frame(width: 100, height: 100)
                            .overlay(Circle().strokeBorder(Color.white.opacity(0.30), lineWidth: 1.5))
                            .shadow(color: Color.teal.opacity(0.30), radius: 20, y: 6)
                        Image("logo")
                            .resizable()
                            .scaledToFill()
                            .frame(width: 68, height: 68)
                            .clipShape(Circle())
                    }
                    .scaleEffect(appeared ? 1 : 0.80)
                    .opacity(appeared ? 1 : 0)
                    .animation(.spring(response: 0.48, dampingFraction: 0.72), value: appeared)

                    Spacer().frame(height: 20)

                    VStack(spacing: 5) {
                        Text(isSignUp ? "Welcome!" : "Welcome Back")
                            .font(.system(size: 26, weight: .bold, design: .serif))
                            .foregroundColor(Color(red: 0.08, green: 0.10, blue: 0.12))
                        Text(isSignUp
                             ? "Create your account to get started."
                             : "Your pet missed you.")
                            .font(.system(size: 14))
                            .foregroundColor(Color(red: 0.25, green: 0.30, blue: 0.32))
                    }
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 8)
                    .animation(.easeOut(duration: 0.32).delay(0.10), value: appeared)

                    Spacer().frame(height: 32)

                    // ── Glass card ───────────────────────
                    VStack(alignment: .leading, spacing: 0) {

                        // Fields
                        VStack(spacing: 12) {
                            if isSignUp {
                                GlassAuthField(icon: "person", placeholder: "Full name", text: $name)
                                    .transition(.asymmetric(
                                        insertion: .move(edge: .top).combined(with: .opacity),
                                        removal:   .move(edge: .top).combined(with: .opacity)))
                            }
                            GlassAuthField(icon: "envelope", placeholder: "Email address",
                                           text: $email, keyboardType: .emailAddress)
                            GlassAuthField(icon: "lock", placeholder: "Password",
                                           text: $password, isSecure: true)
                            if isSignUp {
                                GlassAuthField(icon: "lock.shield", placeholder: "Confirm password",
                                               text: .constant(""), isSecure: true)
                                    .transition(.asymmetric(
                                        insertion: .move(edge: .top).combined(with: .opacity),
                                        removal:   .move(edge: .top).combined(with: .opacity)))
                            }
                        }
                        .animation(.easeInOut(duration: 0.22), value: isSignUp)

                        // Error
                        if let msg = errorMsg {
                            HStack(spacing: 8) {
                                Image(systemName: "exclamationmark.circle.fill")
                                    .font(.system(size: 13))
                                Text(msg)
                                    .font(.system(size: 13))
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .foregroundColor(Color(red: 1.0, green: 0.48, blue: 0.48))
                            .padding(.horizontal, 12).padding(.vertical, 10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.red.opacity(0.10))
                            .cornerRadius(10)
                            .overlay(RoundedRectangle(cornerRadius: 10)
                                .strokeBorder(Color.red.opacity(0.20), lineWidth: 1))
                            .padding(.top, 12)
                            .transition(.opacity.combined(with: .move(edge: .top)))
                        }

                        // Primary button
                        Button { Task { await submit() } } label: {
                            Group {
                                if isLoading {
                                    ProgressView().tint(.white)
                                } else {
                                    Text(isSignUp ? "Create Account" : "Sign In")
                                        .font(.system(size: 16, weight: .semibold, design: .monospaced))
                                        .foregroundColor(.white)
                                }
                            }
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .background(
                                ZStack {
                                    RoundedRectangle(cornerRadius: 14)
                                        .fill(Color.teal.opacity(0.80))
                                    RoundedRectangle(cornerRadius: 14)
                                        .fill(.ultraThinMaterial.opacity(0.25))
                                }
                            )
                            .overlay(RoundedRectangle(cornerRadius: 14)
                                .strokeBorder(Color.white.opacity(0.25), lineWidth: 1))
                            .shadow(color: Color.teal.opacity(0.35), radius: 14, y: 5)
                        }
                        .buttonStyle(.plain)
                        .disabled(isLoading || googleBusy)
                        .padding(.top, 18)
                        .opacity((isLoading || googleBusy) ? 0.6 : 1)

                        // Divider
                        HStack(spacing: 12) {
                            Rectangle().fill(Color.black.opacity(0.12)).frame(height: 1)
                            Text("or")
                                .font(.system(size: 12))
                                .foregroundColor(Color.black.opacity(0.35))
                            Rectangle().fill(Color.black.opacity(0.12)).frame(height: 1)
                        }
                        .padding(.vertical, 18)

                        // Google button
                        Button { Task { await handleGoogle() } } label: {
                            HStack(spacing: 12) {
                                if googleBusy {
                                    ProgressView().tint(Color.white.opacity(0.6))
                                        .frame(width: 20, height: 20)
                                } else {
                                    GoogleLogo().frame(width: 22, height: 22)
                                }
                                Text("Continue with Google")
                                    .font(.system(size: 15, weight: .medium, design: .monospaced))
                                    .foregroundColor(Color(red: 0.08, green: 0.10, blue: 0.12))
                            }
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .background(.ultraThinMaterial)
                            .background(Color.white.opacity(0.06))
                            .cornerRadius(14)
                            .overlay(RoundedRectangle(cornerRadius: 14)
                                .strokeBorder(Color.black.opacity(0.12), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                        .disabled(isLoading || googleBusy)
                        .opacity((isLoading || googleBusy) ? 0.6 : 1)

                        // Toggle
                        HStack(spacing: 5) {
                            Text(isSignUp ? "Already have an account?" : "New here?")
                                .foregroundColor(Color(red: 0.25, green: 0.30, blue: 0.32))
                            Button {
                                withAnimation(.easeInOut(duration: 0.20)) {
                                    isSignUp.toggle(); errorMsg = nil
                                }
                            } label: {
                                Text(isSignUp ? "Login" : "Create an account")
                                    .fontWeight(.semibold)
                                    .foregroundColor(Color.tealLight)
                            }
                            .buttonStyle(.plain)
                        }
                        .font(.system(size: 13))
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.top, 20)
                    }
                    .padding(24)
                    .background(.ultraThinMaterial)
                    .background(Color.white.opacity(0.06))
                    .cornerRadius(24)
                    .overlay(RoundedRectangle(cornerRadius: 24)
                        .strokeBorder(Color.white.opacity(0.22), lineWidth: 1))
                    .shadow(color: Color.teal.opacity(0.12), radius: 30, y: 10)
                    .padding(.horizontal, 20)
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 20)
                    .animation(.easeOut(duration: 0.38).delay(0.18), value: appeared)

                    Text("By continuing you agree to our Terms & Privacy Policy.")
                        .font(.system(size: 11))
                        .foregroundColor(Color(red: 0.30, green: 0.35, blue: 0.38))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                        .padding(.top, 18)
                        .opacity(appeared ? 1 : 0)
                        .animation(.easeOut(duration: 0.3).delay(0.28), value: appeared)

                    Spacer().frame(height: 50)
                }
            }
        }
        .onAppear { appeared = true }
    }

    // MARK: Actions
    private func submit() async {
        errorMsg = nil
        isLoading = true
        defer { isLoading = false }
        do {
            if isSignUp {
                guard !name.trimmingCharacters(in: .whitespaces).isEmpty else {
                    errorMsg = "Please enter your name"; return
                }
                try await firebase.signUp(email: email, password: password, displayName: name)
            } else {
                try await firebase.signIn(email: email, password: password)
            }
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func handleGoogle() async {
        errorMsg = nil
        googleBusy = true
        defer { googleBusy = false }
        do {
            try await firebase.signInWithGoogle()
        } catch {
            errorMsg = error.localizedDescription
        }
    }
}

// MARK: - Glass Background
struct GlassBackground: View {
    @State private var animate = false

    var body: some View {
        ZStack {
            // Base — very light blueish white, not dark
            Color(red: 0.88, green: 0.94, blue: 0.96).ignoresSafeArea()

            // Teal blob top-left
            Circle()
                .fill(Color.teal.opacity(0.45))
                .frame(width: 320, height: 320)
                .blur(radius: 80)
                .offset(x: animate ? -60 : -80, y: animate ? -100 : -120)
                .animation(.easeInOut(duration: 6).repeatForever(autoreverses: true), value: animate)

            // Teal blob bottom-right
            Circle()
                .fill(Color(red: 0.28, green: 0.78, blue: 0.78).opacity(0.38))
                .frame(width: 280, height: 280)
                .blur(radius: 70)
                .offset(x: animate ? 110 : 90, y: animate ? 340 : 300)
                .animation(.easeInOut(duration: 7).repeatForever(autoreverses: true), value: animate)

            // White soft blob center
            Circle()
                .fill(Color.white.opacity(0.55))
                .frame(width: 260, height: 260)
                .blur(radius: 60)
                .offset(x: animate ? 20 : -10, y: animate ? 80 : 60)
                .animation(.easeInOut(duration: 5).repeatForever(autoreverses: true), value: animate)

            // Subtle tealLight accent top-right
            Circle()
                .fill(Color.tealLight.opacity(0.28))
                .frame(width: 200, height: 200)
                .blur(radius: 55)
                .offset(x: animate ? 130 : 110, y: animate ? -160 : -140)
                .animation(.easeInOut(duration: 8).repeatForever(autoreverses: true), value: animate)

            // Frosted glass overlay for texture
            Color.white.opacity(0.18).ignoresSafeArea()
        }
        .onAppear { animate = true }
    }
}

// MARK: - Glass Auth Field
struct GlassAuthField: View {
    let icon: String
    let placeholder: String
    @Binding var text: String
    var keyboardType: UIKeyboardType = .default
    var isSecure: Bool = false
    @FocusState private var focused: Bool

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(focused ? Color.teal : Color(red: 0.3, green: 0.5, blue: 0.55))
                .frame(width: 18)
                .animation(.easeOut(duration: 0.15), value: focused)

            Group {
                if isSecure {
                    SecureField(placeholder, text: $text)
                } else {
                    TextField(placeholder, text: $text)
                        .keyboardType(keyboardType)
                        .autocapitalization(.none)
                        .autocorrectionDisabled()
                }
            }
            .font(.system(size: 15))
            .foregroundColor(Color(red: 0.10, green: 0.20, blue: 0.22))
            .tint(Color.teal)
            .focused($focused)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 15)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.white.opacity(focused ? 0.55 : 0.40))
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(
                    focused ? Color.teal.opacity(0.70) : Color.white.opacity(0.55),
                    lineWidth: focused ? 1.5 : 1
                )
        )
        .shadow(color: focused ? Color.teal.opacity(0.15) : Color.black.opacity(0.04),
                radius: focused ? 8 : 2, y: 2)
        .animation(.easeOut(duration: 0.18), value: focused)
    }
}

// Keeping HelixTextField as a typealias so other files that import it don't break
typealias HelixTextField = AuthField

// MARK: - Auth Field (legacy — kept for compatibility)
struct AuthField: View {
    let icon: String
    let placeholder: String
    @Binding var text: String
    var keyboardType: UIKeyboardType = .default
    var isSecure: Bool = false
    @FocusState private var focused: Bool

    var body: some View {
        GlassAuthField(icon: icon, placeholder: placeholder, text: $text,
                       keyboardType: keyboardType, isSecure: isSecure)
    }
}

// MARK: - Google Logo
struct GoogleLogo: View {
    var body: some View {
        Image("googy")
            .resizable()
            .scaledToFill()
            .frame(width: 22, height: 22)
            .clipShape(Circle())
    }
}
