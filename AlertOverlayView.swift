import SwiftUI

// MARK: - Alert Overlay
struct AlertOverlayView: View {
    let alert: AlertData
    let onDismiss: () -> Void

    @State private var scale: CGFloat = 0.84
    @State private var opacity: Double = 0

    private var accent: Color {
        switch alert.type {
        case .success: return Color(red: 0.28, green: 0.88, blue: 0.62)
        case .error:   return Color(red: 1.0,  green: 0.42, blue: 0.42)
        case .warning: return Color(red: 1.0,  green: 0.80, blue: 0.28)
        case .info:    return Color(red: 0.50, green: 0.88, blue: 0.88)
        }
    }

    private var icon: String {
        switch alert.type {
        case .success: return "checkmark.circle.fill"
        case .error:   return "xmark.circle.fill"
        case .warning: return "exclamationmark.triangle.fill"
        case .info:    return "info.circle.fill"
        }
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.52).ignoresSafeArea()
                .onTapGesture { dismiss() }

            VStack(spacing: 20) {
                // Icon
                ZStack {
                    Circle().fill(accent.opacity(0.13)).frame(width: 72, height: 72)
                    Circle().strokeBorder(accent.opacity(0.28), lineWidth: 1.5).frame(width: 72, height: 72)
                    Image(systemName: icon)
                        .font(.system(size: 28, weight: .medium))
                        .foregroundColor(accent)
                }

                Text(alert.message)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(Color.white.opacity(0.80))
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)

                Button(action: dismiss) {
                    Text("Got it")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity, minHeight: 46)
                        .background(accent.opacity(0.80))
                        .cornerRadius(12)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 30)
            .frame(maxWidth: 310)
            .background(.ultraThinMaterial)
            .background(Color.white.opacity(0.12))
            .cornerRadius(24)
            .overlay(RoundedRectangle(cornerRadius: 24)
                .strokeBorder(Color.white.opacity(0.18), lineWidth: 1))
            .shadow(color: .black.opacity(0.35), radius: 40)
            .scaleEffect(scale)
            .opacity(opacity)
        }
        .onAppear {
            withAnimation(.spring(response: 0.36, dampingFraction: 0.70)) {
                scale = 1; opacity = 1
            }
        }
    }

    private func dismiss() {
        withAnimation(.easeOut(duration: 0.16)) { scale = 0.90; opacity = 0 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) { onDismiss() }
    }
}

// MARK: - Loading Overlay
struct LoadingOverlayView: View {
    let message: String
    @State private var rotation: Double = 0
    @State private var appeared = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()

            VStack(spacing: 16) {
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.08), lineWidth: 3)
                        .frame(width: 50, height: 50)
                    Circle()
                        .trim(from: 0, to: 0.72)
                        .stroke(LinearGradient(colors: [Color.teal, Color.tealLight],
                                               startPoint: .leading, endPoint: .trailing),
                                style: StrokeStyle(lineWidth: 3, lineCap: .round))
                        .frame(width: 50, height: 50)
                        .rotationEffect(.degrees(rotation))
                        .onAppear {
                            withAnimation(.linear(duration: 0.82).repeatForever(autoreverses: false)) {
                                rotation = 360
                            }
                        }
                }

                Text(message)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(Color.white.opacity(0.60))
            }
            .padding(.horizontal, 32)
            .padding(.vertical, 28)
            .background(.ultraThinMaterial)
            .background(Color.white.opacity(0.12))
            .cornerRadius(20)
            .overlay(RoundedRectangle(cornerRadius: 20)
                .strokeBorder(Color.white.opacity(0.18), lineWidth: 1))
            .shadow(color: .black.opacity(0.25), radius: 24)
            .scaleEffect(appeared ? 1 : 0.88)
            .opacity(appeared ? 1 : 0)
        }
        .onAppear {
            withAnimation(.spring(response: 0.34, dampingFraction: 0.74)) { appeared = true }
        }
    }
}

// MARK: - Panel Container
struct PanelContainer<Content: View>: View {
    let title: String
    let onClose: () -> Void
    @ViewBuilder let content: () -> Content

    @State private var appeared = false

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(Color.white.opacity(0.86))
                Spacer()
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(Color.white.opacity(0.48))
                        .frame(width: 30, height: 30)
                        .background(Color.white.opacity(0.09))
                        .cornerRadius(8)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            .overlay(Rectangle().frame(height: 0.5)
                .foregroundColor(Color.white.opacity(0.18)), alignment: .bottom)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) { content() }
                    .padding(16)
            }
        }
        .background(.ultraThinMaterial)
        .background(Color.white.opacity(0.10))
        .cornerRadius(22)
        .overlay(RoundedRectangle(cornerRadius: 22)
            .strokeBorder(Color.white.opacity(0.18), lineWidth: 1))
        .shadow(color: .black.opacity(0.30), radius: 32, y: 12)
        .scaleEffect(appeared ? 1 : 0.96)
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 14)
        .onAppear {
            withAnimation(.spring(response: 0.36, dampingFraction: 0.82)) { appeared = true }
        }
    }
}
