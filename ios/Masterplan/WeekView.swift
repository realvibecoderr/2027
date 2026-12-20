import SwiftUI
import Charts

struct StreakItem: Identifiable {
    let habit: Habit
    let streak: Int

    var id: String { habit.id }
}

struct DayPoint: Identifiable {
    let id: Int
    let day: String
    let value: Double
}

struct WeekView: View {
    @EnvironmentObject var store: Store
    @State private var offset = 0

    private var keys: [String] { store.weekKeys(offset) }

    var body: some View {
        let stat = store.weekStats(keys)
        ScrollView {
            VStack(spacing: 16) {
                PageHeader(eyebrow: "2027 Masterplan · Woche", title: offset == 0 ? "Diese Woche" : "Woche")
                weekNav
                momentumCard(stat)
                chartCard
                areaCard
                yearCard
                streakCard
                planCard
                resetCard
                reviewCard
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 32)
            .foregroundStyle(Theme.ink)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.bg.ignoresSafeArea())
    }

    private var weekNav: some View {
        HStack(spacing: 12) {
            navButton("chevron.left", label: "Vorherige Woche") { offset -= 1 }
            Text("\(D.format(D.date(keys[0]), "d. MMM")) – \(D.format(D.date(keys[6]), "d. MMM"))")
                .font(.serif(20))
                .italic()
                .frame(minWidth: 180)
            navButton("chevron.right", label: "Nächste Woche") { offset += 1 }
            if offset != 0 {
                Chip(title: "Heute", on: false) { offset = 0 }
            }
        }
    }

    private func navButton(_ icon: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .medium))
                .frame(width: 44, height: 44)
                .background(Circle().fill(Theme.card))
                .overlay(Circle().stroke(Theme.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private func momentumLabel(_ pct: Double, _ done: Int) -> String {
        if pct >= 0.8 { return "Wunderschönes Momentum" }
        if pct >= 0.6 { return "Starkes Momentum" }
        if pct >= 0.35 { return "Du kommst in Fahrt" }
        if done > 0 { return "Guter Anfang" }
        return "Deine Woche wartet auf dich"
    }

    private func momentumCard(_ s: WeekStat) -> some View {
        let bestText = s.best.map { " · bester Tag \(D.wd[$0])" } ?? ""
        return HStack(spacing: 16) {
            Ring(progress: s.pct, color: Color(hex: 0xD6A77F), lineWidth: 7, label: "\(Int((s.pct * 100).rounded()))%", labelSize: 20)
                .frame(width: 90, height: 90)
            VStack(alignment: .leading, spacing: 4) {
                Eyebrow("Gewohnheiten diese Woche")
                Text(momentumLabel(s.pct, s.done)).font(.serif(24, .medium))
                Text("\(s.done) von \(s.possible) Check-ins\(bestText)")
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.mut)
            }
            Spacer(minLength: 0)
        }
        .card()
    }

    private var points: [DayPoint] {
        let today = store.todayKey
        let start = store.startKey
        var out: [DayPoint] = []
        for (i, k) in keys.enumerated() {
            let counted = k <= today && k >= start
            out.append(DayPoint(id: i, day: D.wd[i], value: counted ? store.dayPct(k) * 100 : 0))
        }
        return out
    }

    private var chartCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Eyebrow("Jeden Tag geschafft")
            Chart(points) { p in
                BarMark(x: .value("Tag", p.day), y: .value("Prozent", p.value))
                    .foregroundStyle(LinearGradient(colors: [Color(hex: 0xDDB585), Color(hex: 0xF3E3C9)], startPoint: .top, endPoint: .bottom))
                    .cornerRadius(8)
            }
            .chartYScale(domain: 0.0...100.0)
            .chartYAxis {
                AxisMarks(values: [0.0, 50.0, 100.0]) { _ in
                    AxisGridLine()
                    AxisValueLabel()
                }
            }
            .frame(height: 180)
        }
        .card()
    }

    private var areaCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Eyebrow("Nach Lebensbereich")
            ForEach(Area.allCases) { area in
                let pct = store.areaWeekPct(area, keys)
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(area.name).font(.system(size: 14))
                        Spacer()
                        Text("\(Int((pct * 100).rounded())) %").font(.system(size: 14, weight: .medium))
                    }
                    ProgressBar(value: pct, color: area.color)
                }
            }
        }
        .card()
    }

    private var yearCard: some View {
        let cells = store.yearWeeks()
        return VStack(alignment: .leading, spacing: 10) {
            Eyebrow("2027 in Wochen")
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 13), spacing: 5) {
                ForEach(cells) { cell in
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(cell.pct == nil ? Theme.line : Color(hex: 0xCD9678, alpha: 0.18 + 0.82 * (cell.pct ?? 0)))
                        .aspectRatio(1, contentMode: .fit)
                        .overlay(
                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                .stroke(cell.current ? Theme.gold : Color.clear, lineWidth: 2)
                        )
                }
            }
            Text("Jedes Kästchen ist eine Woche. Je dunkler, desto mehr Gewohnheiten hast du geschafft.")
                .font(.system(size: 13))
                .foregroundStyle(Theme.mut)
        }
        .card()
    }

    private var streakCard: some View {
        let ranked = store.data.habits
            .map { StreakItem(habit: $0, streak: store.streak($0.id)) }
            .sorted { $0.streak > $1.streak }
        return VStack(alignment: .leading, spacing: 12) {
            Eyebrow("Deine Serien")
            ForEach(ranked) { item in
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(item.habit.name).font(.system(size: 14))
                        Spacer()
                        Text(item.streak == 1 ? "1 Tag" : "\(item.streak) Tage").font(.system(size: 14, weight: .medium))
                    }
                    ProgressBar(value: Double(item.streak) / 66, color: item.habit.area.color)
                }
            }
            Text("Balken voll = 66 Tage. Ab dann läuft eine Gewohnheit meist von allein.")
                .font(.system(size: 13))
                .foregroundStyle(Theme.mut)
        }
        .card()
    }

    private var planCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Eyebrow("Wochenplan")
            ForEach(0..<7, id: \.self) { i in
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(D.wd[i]) · \(D.format(D.date(keys[i]), "d.M."))")
                        .font(.system(size: 12, weight: .medium))
                        .tracking(1.2)
                        .foregroundStyle(keys[i] == store.todayKey ? Theme.gold : Theme.mut)
                    TextField("", text: $store.data.weekPlan[i], axis: .vertical)
                        .font(.system(size: 15))
                        .field()
                }
            }
        }
        .card()
    }

    private var resetCard: some View {
        let week = keys[0]
        let done = store.data.resets[week] ?? []
        return VStack(alignment: .leading, spacing: 2) {
            HStack {
                Eyebrow("Sonntags-Reset")
                Spacer()
                Text("\(done.count)/\(Defaults.resetItems.count)")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Theme.mut)
            }
            ForEach(Array(Defaults.resetItems.enumerated()), id: \.offset) { item in
                let on = done.contains(item.offset)
                Button {
                    var set = store.data.resets[week] ?? []
                    if set.contains(item.offset) {
                        _ = set.remove(item.offset)
                    } else {
                        _ = set.insert(item.offset)
                    }
                    store.data.resets[week] = set
                    Haptic.tap()
                } label: {
                    HStack(spacing: 12) {
                        CheckCircle(on: on)
                        Text(item.element)
                            .strikethrough(on, color: Theme.mut)
                            .font(.system(size: 15))
                            .foregroundStyle(on ? Theme.mut : Theme.ink)
                        Spacer(minLength: 0)
                    }
                    .padding(.vertical, 8)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .card()
    }

    private var reviewCard: some View {
        let week = keys[0]
        return VStack(alignment: .leading, spacing: 14) {
            Eyebrow("Wochenreview")
            ReflectionField(question: "Was lief diese Woche richtig gut?", text: store.weekKeyBinding(week, \.good))
            ReflectionField(question: "Was hat mich ausgebremst – und was mache ich anders?", text: store.weekKeyBinding(week, \.brake))
            ReflectionField(question: "Mein Fokus für nächste Woche", text: store.weekKeyBinding(week, \.focus))
        }
        .card()
    }
}
