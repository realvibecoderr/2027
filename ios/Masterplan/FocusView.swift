import SwiftUI
import UserNotifications
import AVFoundation

struct FocusView: View {
    @EnvironmentObject var store: Store
    @State private var length: Int = 25 * 60
    @State private var remaining: Int = 25 * 60
    @State private var endDate: Date? = nil
    @State private var showVisualization = false
    private let tick = Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()

    private var running: Bool { endDate != nil }

    private var timeText: String {
        String(format: "%02d:%02d", remaining / 60, remaining % 60)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                PageHeader(eyebrow: "2027 Masterplan · Fokus", title: "Fokus")
                timerCard
                visualizationCard
                ifThenCard
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 32)
            .foregroundStyle(Theme.ink)
        }
        .background(Theme.bg.ignoresSafeArea())
        .onReceive(tick) { _ in
            guard let end = endDate else { return }
            let left = max(0, Int(end.timeIntervalSinceNow.rounded(.up)))
            remaining = left
            if left == 0 { finish() }
        }
        .fullScreenCover(isPresented: $showVisualization) {
            VisualizationView()
        }
    }

    private var timerCard: some View {
        VStack(spacing: 16) {
            HStack {
                Eyebrow("Fokus-Timer")
                Spacer()
                Text("\(store.log(store.todayKey).focus) Blöcke heute")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.mut)
            }
            ZStack {
                Ring(progress: 1 - Double(remaining) / Double(max(length, 1)), color: Theme.gold, lineWidth: 10)
                    .frame(width: 230, height: 230)
                Text(timeText)
                    .font(.serif(58, .medium))
                    .monospacedDigit()
            }
            HStack(spacing: 8) {
                Button(running ? "Pause" : "Start") {
                    if running { pause() } else { start() }
                }
                .buttonStyle(PillButtonStyle())
                Button("Zurück") { reset() }
                    .buttonStyle(PillButtonStyle(filled: false))
            }
            HStack(spacing: 6) {
                ForEach([25, 50, 5], id: \.self) { minutes in
                    Chip(title: minutes == 5 ? "5 Min. Pause" : "\(minutes) Min.", on: length == minutes * 60) {
                        setLength(minutes)
                    }
                }
            }
            Text("Handy umdrehen. Eine Sache. Nichts anderes.")
                .font(.serif(18))
                .italic()
                .foregroundStyle(Theme.mut)
        }
        .card()
    }

    private var visualizationCard: some View {
        VStack(spacing: 10) {
            Circle()
                .fill(RadialGradient(colors: [Color(hex: 0xFFF6EA), Color(hex: 0xF2D3AC), Color(hex: 0xF2D3AC, alpha: 0)],
                                     center: .center, startRadius: 0, endRadius: 60))
                .frame(width: 120, height: 120)
            Text("Ein bisschen Magie").font(.serif(22, .medium))
            Text("Zwei Minuten, um dein 2027 zu fühlen.")
                .font(.system(size: 14))
                .foregroundStyle(Theme.mut)
            Button("Visualisierung starten") { showVisualization = true }
                .buttonStyle(PillButtonStyle())
        }
        .frame(maxWidth: .infinity)
        .card()
    }

    private var ifThenCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Eyebrow("Wenn-dann-Pläne gegen deine Bremsen")
            ForEach(Array(Defaults.ifThen.enumerated()), id: \.offset) { item in
                VStack(alignment: .leading, spacing: 4) {
                    Eyebrow(item.element.0, color: Theme.gold)
                    Text(item.element.1)
                        .font(.serif(19))
                        .italic()
                }
                if item.offset < Defaults.ifThen.count - 1 {
                    Divider()
                }
            }
        }
        .card()
    }

    // MARK: Timer

    private func start() {
        endDate = Date().addingTimeInterval(TimeInterval(remaining))
        scheduleNotification(seconds: remaining, isFocus: length >= 25 * 60)
        Haptic.tap()
    }

    private func pause() {
        if let end = endDate {
            remaining = max(0, Int(end.timeIntervalSinceNow.rounded(.up)))
        }
        endDate = nil
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["focus"])
    }

    private func reset() {
        pause()
        remaining = length
    }

    private func setLength(_ minutes: Int) {
        pause()
        length = minutes * 60
        remaining = length
    }

    private func finish() {
        endDate = nil
        if length >= 25 * 60 {
            store.update(store.todayKey) { $0.focus += 1 }
        }
        remaining = length
        Haptic.success()
    }

    private func scheduleNotification(seconds: Int, isFocus: Bool) {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            guard granted else { return }
            let content = UNMutableNotificationContent()
            content.title = isFocus ? "Fokus-Block geschafft" : "Pause vorbei"
            content.body = isFocus ? "Stark. Gönn dir 5 Minuten Pause." : "Weiter geht’s – nächster Fokus-Block."
            content.sound = .default
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(max(seconds, 1)), repeats: false)
            center.add(UNNotificationRequest(identifier: "focus", content: content, trigger: trigger))
        }
    }
}

// MARK: - 2-Minuten-Visualisierung

final class Speaker: ObservableObject {
    private let synthesizer = AVSpeechSynthesizer()

    func say(_ text: String) {
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
        try? AVAudioSession.sharedInstance().setActive(true)
        synthesizer.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "de-DE")
        utterance.rate = 0.42
        synthesizer.speak(utterance)
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
    }
}

struct VisualizationView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var speaker = Speaker()
    @State private var started = false
    @State private var startDate = Date()
    @State private var now = Date()
    @State private var breathe = false
    @State private var voice = false
    @State private var lastLine = -1
    private let tick = Timer.publish(every: 0.25, on: .main, in: .common).autoconnect()
    private let duration: Double = 120

    private var elapsed: Double { started ? now.timeIntervalSince(startDate) : 0 }
    private var finished: Bool { started && elapsed >= duration }
    private var lineIndex: Int { min(Defaults.meditation.count - 1, Int(elapsed / 15)) }

    private var mainText: String {
        if !started { return "Nimm dir zwei Minuten nur für dich. Setz dich bequem hin." }
        if finished { return "Schön. Dieses Gefühl gehört dir – nimm es mit in deinen Tag." }
        return Defaults.meditation[lineIndex]
    }

    private var phaseText: String {
        guard started, !finished else { return " " }
        return elapsed.truncatingRemainder(dividingBy: 8) < 4 ? "EINATMEN" : "AUSATMEN"
    }

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()
            VStack(spacing: 22) {
                Eyebrow("2-Minuten-Visualisierung")
                Circle()
                    .fill(RadialGradient(colors: [Color(hex: 0xFFF8EE), Color(hex: 0xF2D3AC), Color(hex: 0xF2D3AC, alpha: 0)],
                                         center: .center, startRadius: 0, endRadius: 130))
                    .frame(width: 260, height: 260)
                    .scaleEffect(breathe ? 1.15 : 0.82)
                Text(phaseText)
                    .font(.system(size: 12, weight: .medium))
                    .tracking(3)
                    .foregroundStyle(Theme.mut)
                Text(mainText)
                    .font(.serif(26))
                    .italic()
                    .multilineTextAlignment(.center)
                    .frame(minHeight: 140)
                    .padding(.horizontal, 28)
                    .animation(.easeInOut(duration: 0.6), value: mainText)
                ProgressBar(value: min(elapsed / duration, 1), color: Theme.gold)
                    .frame(width: 240)
                if !started || finished {
                    HStack(spacing: 8) {
                        Button(finished ? "Nochmal" : "Starten") { begin(withVoice: false) }
                            .buttonStyle(PillButtonStyle())
                        Button("Mit Stimme") { begin(withVoice: true) }
                            .buttonStyle(PillButtonStyle(filled: false))
                    }
                }
                Button("Schließen") {
                    speaker.stop()
                    dismiss()
                }
                .font(.system(size: 15))
                .foregroundStyle(Theme.mut)
                .padding(.top, 4)
            }
            .foregroundStyle(Theme.ink)
        }
        .onReceive(tick) { date in
            guard started, !finished else { return }
            now = date
            if lineIndex != lastLine {
                lastLine = lineIndex
                if voice && !finished {
                    speaker.say(Defaults.meditation[lineIndex])
                }
            }
        }
        .onDisappear { speaker.stop() }
    }

    private func begin(withVoice: Bool) {
        voice = withVoice
        startDate = Date()
        now = startDate
        lastLine = -1
        started = true
        if !breathe {
            withAnimation(.easeInOut(duration: 4).repeatForever(autoreverses: true)) {
                breathe = true
            }
        }
    }
}
