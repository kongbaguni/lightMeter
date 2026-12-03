import SwiftUI

struct RangeModeView: View {
    @State private var distance: Float = 0
    @State private var useMeters: Bool = true
    @State private var tapPoint: CGPoint? = nil

   

    var body: some View {
        GeometryReader { geo in
            let bottomInset = geo.safeAreaInsets.bottom
            ZStack {
                LiDARView(distance: $distance, tapPoint: $tapPoint, useMeters: useMeters)
                    .ignoresSafeArea()

#if !targetEnvironment(simulator)
                VStack {
                    NativeAdView()
                        .padding(.top, 5)
                    Spacer()
                }
#endif

                if let p = tapPoint {
                    PointerView()
                        .position(p)
                        .animation(.easeOut(duration: 0.18), value: tapPoint)
                }

                VStack {
                    Spacer()
                    VStack(spacing: 12) {
                        DistancePanel(useMeters: useMeters,distance: distance)

                        HStack {
                            Button(useMeters ? "m" : "ft") { useMeters.toggle() }
                                .buttonStyle(.bordered)
                            Spacer()
                        }
                    }
                    .padding(.bottom, max(20, bottomInset + 20))
                    .padding(.horizontal)
                }
            }
            .ignoresSafeArea()
        }
    }
}

struct PointerView: View {
    var body: some View {
        ZStack {
            Circle()
                .strokeBorder(Color.white.opacity(0.9), lineWidth: 2)
                .frame(width: 24, height: 24)
            Circle()
                .fill(Color.white.opacity(0.9))
                .frame(width: 4, height: 4)
        }
        .shadow(radius: 2)
        .allowsHitTesting(false)
    }
}

#Preview {
    RangeModeView()
}
