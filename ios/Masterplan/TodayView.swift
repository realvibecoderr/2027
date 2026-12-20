import SwiftUI

struct TodayView: View {
    @EnvironmentObject var store: Store
    @State private var editName = false
    @State private var showEditor = false
    @State private var miniHabit: Habit? = nil

    private var key: String { store.todayKey }
    private var entry: DayLog { store.log(key) }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        if hour < 11 { return "Guten Morgen" }
        if hour < 18 { return "Guten Tag" }
        return "Guten Abend"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                levelCard
                commitCard
                if !store.missedYesterday().isEmpty {
                    neverTwiceCard
                }
                focusCard
                habitsCard
                waterCard
                moodCard
                routinesCard
                reflectionCard
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 32)
            .foregroundStyle(Theme.ink)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.bg.ignoresSafeArea())
        .alert("Wie heißt du?", isPresented: $editName) {
            TextField("Dein Name", text: $store.data.name)
            Button("Fertig", role: .cancel) {}
        }
        .sheet(isPresented: $showEditor) {
            HabitEditor().environmentObject(store)
        }
        .sheet(item: $miniHabit) { habit in
            MiniSheet(habit: habit)
                .environmentObject(store)
                .presentationDetents([.medium])
        }
    }

    // MARK: Kopf

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Eyebrow(D.format(Date(), "EEEE, d. MMMM yyyy"))
            Button {
                editName = true
            } label: {
                (Text(greeting + ", ") + Text(store.data.name.isEmpty ? "du" : store.data.name).italic())
                    .font(.serif(38, .medium))
                    .multilineTextAlignment(.leading)
            }
            .buttonStyle(.plain)
            .accessibilityHint("Tippen, um deinen Namen einzutragen")
            Text(Defaults.affirmation(for: Date()))
                .font(.serif(20))
                .italic()
                .foregroundStyle(Theme.mut)
        }
        .padding(.top, 12)
    }

    private var levelCard: some View {
        let lv = store.level
        return HStack(spacing: 16) {
            Ring(progress: lv.progress, color: Theme.gold, lineWidth: 6, label: "\(lv.index + 1)", labelSize: 22)
                .frame(width: 64, height: 64)
            VStack(alignment: .leading, spacing: 4) {
                Eyebrow("Level \(lv.index + 1)")
                Text(lv.name).font(.serif(22, .medium))
                Text(lv.toNext > 0 ? "\(store.xp) XP · noch \(lv.toNext) bis zum nächsten Level" : "\(store.xp) XP · höchstes Level")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.mut)
            }
            Spacer(minLength: 0)
            VStack(spacing: 0) {
                Text("+\(store.xpToday)").font(.serif(22, .medium))
                Text("heute").font(.system(size: 12)).foregroundStyle(Theme.mut)
            }
        }
        .card()
    }

    @ViewBuilder private var commitCard: some View {
        if let time = entry.committedAt {
            HStack(spacing: 12) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 30))
                    .foregroundStyle(Theme.gold)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Versprochen um \(D.time(time))").font(.serif(20, .medium))
                    Text("Du hast dir heute dein Wort gegeben. Halte es.")
                        .font(.system(size: 14))
                        .foregroundStyle(Theme.mut)
                }
            }
            .card()
        } else {
            VStack(alignment: .leading, spacing: 12) {
                Eyebrow("Dein Versprechen für heute")
                Text("Halte den Knopf gedrückt und gib dir selbst dein Wort.")
                    .font(.serif(19))
                    .italic()
                    .foregroundStyle(Theme.mut)
                HoldButton(title: "Ich ziehe es heute durch") {
                    store.update(key) { $0.committedAt = Date() }
                    Haptic.success()
                }
            }
            .card()
        }
    }

    private var neverTwiceCard: some View {
        let missed = store.missedYesterday()
        let names = missed.prefix(3).map { $0.name }.joined(separator: ", ")
        let more = missed.count > 3 ? " und \(missed.count - 3) weitere" : ""
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "exclamationmark.circle")
                Eyebrow("Nie zweimal hintereinander", color: Theme.warn)
            }
            .foregroundStyle(Theme.warn)
            Text("Gestern ausgelassen: \(names)\(more).")
                .font(.system(size: 15))
            Text("Heute zählt doppelt. Mach mindestens die 2-Minuten-Version.")
                .font(.serif(18))
                .italic()
                .foregroundStyle(Theme.mut)
        }
        .card()
    }

    // MARK: Aufgaben

    private var focusCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Eyebrow("Der Frosch · das Wichtigste zuerst")
            TaskLine(done: store.binding(key, \.frogDone),
                     text: store.binding(key, \.frog),
                     placeholder: "Die eine Sache, die alles leichter macht")
            Eyebrow("Top 3").padding(.top, 6)
            ForEach(0..<3, id: \.self) { i in
                TaskLine(done: store.binding(key, \DayLog.topDone[i]),
                         text: store.binding(key, \DayLog.top[i]),
                         placeholder: ["z. B. Video für Dienstag schneiden", "z. B. Gym: Oberkörper", "z. B. 2 Agenturen recherchieren"][i])
            }
        }
        .card()
    }

    private var habitsCard: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Eyebrow("Gewohnheiten")
                Spacer()
                Text("\(store.done(key))/\(store.data.habits.count)")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Theme.mut)
                Button("Bearbeiten") { showEditor = true }
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Theme.gold)
                    .padding(.leading, 8)
            }
            ForEach(store.data.habits) { habit in
                HabitRow(habit: habit,
                         on: entry.habits.contains(habit.id),
                         streak: store.streak(habit.id),
                         toggle: {
                             store.toggleHabit(habit.id, key)
                             Haptic.tap()
                         },
                         mini: { miniHabit = habit })
                if habit.id != store.data.habits.last?.id {
                    Divider()
                }
            }
            Text("Keine Lust? Tippe auf den Blitz für die 2-Minuten-Version.")
                .font(.system(size: 13))
                .foregroundStyle(Theme.mut)
                .padding(.top, 6)
        }
        .card()
    }

    // MARK: Wasser und Check-in

    private var waterCard: some View {
        let ml = entry.water
        let fill = CGFloat(min(Double(ml) / 3000, 1))
        let liters = String(format: "%.2f L", Double(ml) / 1000).replacingOccurrences(of: ".", with: ",")
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Eyebrow("Wasser", color: Color(hex: 0x2E5A72))
                Spacer()
                Text("Ziel 3 L").font(.system(size: 13)).foregroundStyle(Color(hex: 0x2E5A72))
            }
            Text(liters)
                .font(.serif(44, .medium))
                .foregroundStyle(Color(hex: 0x163447))
                .frame(maxWidth: .infinity)
            HStack {
                roundButton("minus", label: "250 Milliliter weniger") { store.addWater(-250) }
                Spacer()
                Text("+ 250 ml pro Glas").font(.system(size: 14)).foregroundStyle(Color(hex: 0x1E4256))
                Spacer()
                roundButton("plus", label: "250 Milliliter mehr") {
                    store.addWater(250)
                    Haptic.tap()
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .background(
            ZStack(alignment: .bottom) {
                LinearGradient(colors: [Color(hex: 0xD3E6F0), Color(hex: 0xA9CDE1)], startPoint: .top, endPoint: .bottom)
                GeometryReader { geo in
                    VStack(spacing: 0) {
                        Spacer(minLength: 0)
                        Rectangle()
                            .fill(Color(hex: 0x5A96BE, alpha: 0.45))
                            .frame(height: geo.size.height * fill)
                    }
                }
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .animation(.easeOut(duration: 0.5), value: ml)
    }

    private func roundButton(_ icon: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .medium))
                .frame(width: 48, height: 48)
                .background(Circle().fill(Color.white.opacity(0.6)))
                .foregroundStyle(Color(hex: 0x163447))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private var moodCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Eyebrow("Daily Check-in")
            Text("Wie viel Energie hast du gerade?")
                .font(.system(size: 15))
                .foregroundStyle(Theme.mut)
            HStack(spacing: 6) {
                ForEach(0..<5, id: \.self) { i in
                    MoodButton(index: i, on: entry.mood == i) {
                        let current = entry.mood
                        store.update(key) { $0.mood = (current == i) ? nil : i }
                        Haptic.tap()
                    }
                }
            }
        }
        .card()
    }

    // MARK: Routinen und Journal

    private var routinesCard: some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(Defaults.routines, id: \.title) { routine in
                Eyebrow(routine.title).padding(.top, 8)
                ForEach(Array(routine.items.enumerated()), id: \.offset) { item in
                    let id = routine.prefix + String(item.offset)
                    let on = entry.routine.contains(id)
                    Button {
                        store.update(key) { e in
                            if e.routine.contains(id) {
                                _ = e.routine.remove(id)
                            } else {
                                _ = e.routine.insert(id)
                            }
                        }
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
        }
        .card()
    }

    private var reflectionCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Eyebrow("Abendreflexion")
            ReflectionField(question: "Wofür bin ich heute dankbar?", text: store.binding(key, \.gratitude))
            ReflectionField(question: "Was habe ich heute für mein 2027-Ich getan?", text: store.binding(key, \.did))
            ReflectionField(question: "Was mache ich morgen besser?", text: store.binding(key, \.better))
        }
        .card()
    }
}

// MARK: - Kleine Bausteine

struct TaskLine: View {
    @Binding var done: Bool
    @Binding var text: String
    let placeholder: String

    var body: some View {
        HStack(spacing: 8) {
            Button {
                done.toggle()
                if done { Haptic.success() }
            } label: {
                CheckCircle(on: done).frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(done ? "Erledigt" : "Offen")
            TextField(placeholder, text: $text, axis: .vertical)
                .font(.system(size: 16))
                .foregroundStyle(done ? Theme.mut : Theme.ink)
                .field()
        }
    }
}

struct HabitRow: View {
    let habit: Habit
    let on: Bool
    let streak: Int
    let toggle: () -> Void
    let mini: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Button(action: toggle) {
                HStack(spacing: 12) {
                    CheckCircle(on: on)
                    Text(habit.name)
                        .strikethrough(on, color: Theme.mut)
                        .font(.system(size: 16))
                        .foregroundStyle(on ? Theme.mut : Theme.ink)
                        .multilineTextAlignment(.leading)
                    Spacer(minLength: 4)
                }
                .padding(.vertical, 8)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            if streak > 0 {
                HStack(spacing: 2) {
                    Image(systemName: "flame.fill")
                    Text("\(streak)")
                }
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.gold)
                .accessibilityLabel("\(streak) Tage in Folge")
            }
            Circle().fill(habit.area.color).frame(width: 9, height: 9)
            Button(action: mini) {
                Image(systemName: "bolt")
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.mut)
                    .frame(width: 34, height: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("2-Minuten-Version")
        }
    }
}

struct MoodButton: View {
    let index: Int
    let on: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: Defaults.moodIcons[index])
                    .font(.system(size: 20))
                Text(Defaults.moods[index])
                    .font(.system(size: 11))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .foregroundStyle(on ? Theme.ink : Theme.mut)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(on ? Color(hex: 0xF0E1CF) : Color.clear))
        }
        .buttonStyle(.plain)
    }
}

struct ReflectionField: View {
    let question: String
    @Binding var text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(question).font(.serif(19)).italic()
            TextField("", text: $text, axis: .vertical)
                .lineLimit(2...6)
                .font(.system(size: 16))
                .field()
        }
    }
}

struct MiniSheet: View {
    let habit: Habit
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Eyebrow("2-Minuten-Version")
            Text(habit.name).font(.serif(24, .medium))
            Text(habit.mini).font(.serif(22)).italic().foregroundStyle(Theme.mut)
            Text("Fang einfach an. Wer anfängt, macht oft weiter – und selbst wenn nicht, bleibt deine Serie ganz.")
                .font(.system(size: 14))
                .foregroundStyle(Theme.mut)
            Button("Erledigt – abhaken") {
                store.update(store.todayKey) { e in
                    _ = e.habits.insert(habit.id)
                }
                Haptic.success()
                dismiss()
            }
            .buttonStyle(PillButtonStyle())
            Spacer(minLength: 0)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .foregroundStyle(Theme.ink)
        .background(Theme.bg.ignoresSafeArea())
    }
}

struct HabitEditor: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var newName = ""
    @State private var newMini = ""
    @State private var area: Area = .body

    var body: some View {
        NavigationStack {
            List {
                Section("Deine Gewohnheiten") {
                    ForEach(store.data.habits) { habit in
                        HStack(spacing: 10) {
                            Circle().fill(habit.area.color).frame(width: 9, height: 9)
                            Text(habit.name)
                        }
                    }
                    .onDelete { offsets in store.data.habits.remove(atOffsets: offsets) }
                    .onMove { from, to in store.data.habits.move(fromOffsets: from, toOffset: to) }
                }
                Section("Neue Gewohnheit") {
                    TextField("z. B. 10 Minuten dehnen", text: $newName)
                    TextField("2-Minuten-Version, z. B. eine Dehnung", text: $newMini)
                    Picker("Bereich", selection: $area) {
                        ForEach(Area.allCases) { a in
                            Text(a.name).tag(a)
                        }
                    }
                    Button("Hinzufügen") {
                        let name = newName.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !name.isEmpty else { return }
                        let mini = newMini.trimmingCharacters(in: .whitespacesAndNewlines)
                        store.data.habits.append(Habit(id: UUID().uuidString, name: name, area: area,
                                                       mini: mini.isEmpty ? "Nur 2 Minuten davon – mehr nicht." : mini))
                        newName = ""
                        newMini = ""
                    }
                    .disabled(newName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .navigationTitle("Gewohnheiten")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { EditButton() }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") { dismiss() }
                }
            }
        }
    }
}
