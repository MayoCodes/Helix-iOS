import SwiftUI

// Stats are now displayed as a 2×2 MiniStatCard grid in ARGameView's bottom dock.
// This file is kept to avoid "missing type" errors if referenced elsewhere.
struct StatBoardView: View {
    @EnvironmentObject var firebase: FirebaseManager

    var body: some View {
        EmptyView()
    }
}

// StatBar shared component used by other views
struct StatBar: View {
    let value: Double
    let gradient: LinearGradient

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.teal.opacity(0.1))
                Capsule()
                    .fill(gradient)
                    .frame(width: max(0, geo.size.width * CGFloat(min(1, max(0, value)))))
            }
        }
    }
}
