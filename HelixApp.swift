import SwiftUI
import FirebaseCore

@main
struct HelixApp: App {
    @StateObject private var firebase = FirebaseManager.shared

    init() {
        FirebaseApp.configure()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(firebase)
        }
    }
}

struct RootView: View {
    @EnvironmentObject var firebase: FirebaseManager

    var body: some View {
        ZStack {
            // Only show destination view when not loading — prevents
            // PetSetup flashing behind the loading overlay on first login
            if firebase.isLoading {
                Color(red: 0.07, green: 0.09, blue: 0.11).ignoresSafeArea()
            } else if !firebase.isLoggedIn {
                AuthView()
            } else if !firebase.hasPets {
                PetSetupView(isFirstTime: true)
            } else {
                ARGameView()
            }

            // Global Loading Overlay
            if firebase.isLoading {
                LoadingOverlayView(message: firebase.loadingMessage)
            }

            // Global Alert
            if let alertData = firebase.alert {
                AlertOverlayView(alert: alertData) {
                    firebase.alert = nil
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
