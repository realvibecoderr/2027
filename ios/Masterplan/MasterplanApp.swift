import SwiftUI

@main
struct MasterplanApp: App {
    @StateObject private var store = Store()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .preferredColorScheme(.light)
        }
    }
}

struct RootView: View {
    @EnvironmentObject var store: Store
    @Environment(\.scenePhase) private var scenePhase
    @State private var showIntro = true

    var body: some View {
        ZStack {
            TabView {
                TodayView()
                    .tabItem { Label("Heute", systemImage: "sun.max") }
                VisionView()
                    .tabItem { Label("Vision", systemImage: "sparkles") }
                GoalsView()
                    .tabItem { Label("Ziele", systemImage: "target") }
                FocusView()
                    .tabItem { Label("Fokus", systemImage: "timer") }
                WeekView()
                    .tabItem { Label("Woche", systemImage: "chart.bar") }
            }
            .tint(Theme.pill)

            if showIntro {
                IntroView {
                    withAnimation(.easeInOut(duration: 0.6)) { showIntro = false }
                }
                .transition(.opacity)
                .zIndex(2)
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { store.save() }
        }
    }
}

/// Startanimation wie im Reel: Wörter um einen leuchtenden Kreis, dann „2027 Masterplan“.
struct IntroView: View {
    let done: () -> Void
    @State private var phase = 0

    private let words: [(text: String, x: CGFloat, y: CGFloat, turn: Double)] = [
        ("Visionen", -110, -100, -14),
        ("Gewohnheiten", 100, -80, 12),
        ("Tagesplan", -105, 75, 10),
        ("Manifestation", 100, 85, -10),
        ("Wochenplan", 0, 150, 6)
    ]

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()
            Circle()
                .fill(RadialGradient(colors: [Color(hex: 0xF2CE9E, alpha: 0.95), Color(hex: 0xF4D6AE, alpha: 0.35), Color(hex: 0xF4D6AE, alpha: 0)],
                                     center: .center, startRadius: 0, endRadius: 190))
                .frame(width: 380, height: 380)
                .scaleEffect(phase >= 1 ? 1 : 0.6)
                .opacity(phase >= 1 ? 1 : 0)
            Text("Ziele")
                .font(.serif(40, .medium))
                .opacity(phase == 1 ? 1 : 0)
                .scaleEffect(phase >= 2 ? 0.7 : 1)
            ForEach(0..<words.count, id: \.self) { i in
                Text(words[i].text)
                    .font(.serif(24))
                    .italic()
                    .rotationEffect(.degrees(phase >= 2 ? words[i].turn : 0))
                    .offset(x: phase >= 2 ? words[i].x * 2.6 : words[i].x,
                            y: phase >= 2 ? words[i].y * 2.6 : words[i].y)
                    .opacity(phase == 1 ? 0.9 : 0)
            }
            VStack(spacing: 4) {
                Text("2027").font(.serif(86, .medium))
                Text("Masterplan").font(.serif(30)).italic().foregroundStyle(Theme.mut)
            }
            .opacity(phase >= 3 ? 1 : 0)
            .scaleEffect(phase >= 3 ? 1 : 0.9)
        }
        .foregroundStyle(Theme.ink)
        .contentShape(Rectangle())
        .onTapGesture { done() }
        .onAppear {
            withAnimation(.easeOut(duration: 1.0)) { phase = 1 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
                withAnimation(.easeIn(duration: 0.7)) { phase = 2 }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) {
                withAnimation(.easeOut(duration: 0.8)) { phase = 3 }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 3.9) {
                done()
            }
        }
        .accessibilityLabel("2027 Masterplan")
    }
}
