import SwiftUI
import UIKit

/// Hält alle Daten der App und speichert sie als JSON-Datei auf dem iPhone.
final class Store: ObservableObject {
    @Published var data: AppData {
        didSet { scheduleSave() }
    }

    private var pendingSave: DispatchWorkItem?
    private let cache = NSCache<NSString, UIImage>()

    static let docs: URL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    static let file: URL = docs.appendingPathComponent("masterplan.json")
    static let visionDir: URL = {
        let url = docs.appendingPathComponent("vision", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }()

    init() {
        var loaded = AppData()
        if let raw = try? Data(contentsOf: Store.file),
           let decoded = try? JSONDecoder().decode(AppData.self, from: raw) {
            loaded = decoded
        }
        _data = Published(initialValue: loaded)
    }

    // MARK: Speichern

    private func scheduleSave() {
        pendingSave?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.save() }
        pendingSave = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: work)
    }

    func save() {
        pendingSave?.cancel()
        pendingSave = nil
        do {
            let raw = try JSONEncoder().encode(data)
            try raw.write(to: Store.file, options: .atomic)
        } catch {
            print("Speichern fehlgeschlagen: \(error)")
        }
    }

    // MARK: Tage

    var todayKey: String { D.key(D.today) }

    func log(_ key: String) -> DayLog {
        data.days[key] ?? DayLog()
    }

    func update(_ key: String, _ change: (inout DayLog) -> Void) {
        var entry = data.days[key] ?? DayLog()
        change(&entry)
        data.days[key] = entry
        let first = min(key, todayKey)
        if let start = data.start, start <= first {
            return
        }
        data.start = first
    }

    func binding<T>(_ key: String, _ path: WritableKeyPath<DayLog, T>) -> Binding<T> {
        Binding(
            get: { self.log(key)[keyPath: path] },
            set: { newValue in self.update(key) { $0[keyPath: path] = newValue } }
        )
    }

    func toggleHabit(_ id: String, _ key: String) {
        update(key) { entry in
            if entry.habits.contains(id) {
                _ = entry.habits.remove(id)
            } else {
                _ = entry.habits.insert(id)
            }
        }
    }

    func addWater(_ ml: Int) {
        update(todayKey) { entry in
            entry.water = max(0, min(8000, entry.water + ml))
            if entry.water >= 3000 {
                entry.habits.insert("water")
            }
        }
    }

    func done(_ key: String) -> Int {
        let ticked = log(key).habits
        return data.habits.filter { ticked.contains($0.id) }.count
    }

    func dayPct(_ key: String) -> Double {
        guard !data.habits.isEmpty else { return 0 }
        return Double(done(key)) / Double(data.habits.count)
    }

    func streak(_ id: String) -> Int {
        var day = D.today
        if !log(D.key(day)).habits.contains(id) {
            day = D.add(day, -1)
        }
        var count = 0
        while log(D.key(day)).habits.contains(id) && count < 3000 {
            count += 1
            day = D.add(day, -1)
        }
        return count
    }

    var startKey: String { data.start ?? todayKey }

    func missedYesterday() -> [Habit] {
        let yesterday = D.key(D.add(D.today, -1))
        guard yesterday >= startKey else { return [] }
        let ticked = log(yesterday).habits
        return data.habits.filter { !ticked.contains($0.id) }
    }

    // MARK: Punkte und Level

    private func points(of entry: DayLog) -> Int {
        var points = entry.habits.count * 10
        points += entry.frogDone ? 20 : 0
        points += entry.topDone.filter { $0 }.count * 10
        points += entry.focus * 15
        points += entry.committedAt != nil ? 5 : 0
        return points
    }

    var xp: Int {
        let days = data.days.values.reduce(0) { $0 + self.points(of: $1) }
        return days + data.milestonesDone.count * 100
    }

    var xpToday: Int { points(of: log(todayKey)) }

    var level: LevelInfo {
        let points = xp
        let steps = Defaults.levelXP
        var i = 0
        while i + 1 < steps.count && points >= steps[i + 1] {
            i += 1
        }
        if i + 1 >= steps.count {
            return LevelInfo(index: i, name: Defaults.levelNames[i], progress: 1, toNext: 0)
        }
        let low = steps[i]
        let high = steps[i + 1]
        return LevelInfo(index: i, name: Defaults.levelNames[i],
                         progress: Double(points - low) / Double(high - low),
                         toNext: high - points)
    }

    // MARK: Ziele

    func goal(_ area: Area) -> Goal {
        if let g = data.goals.first(where: { $0.area == area }) { return g }
        return Defaults.goals.first(where: { $0.area == area }) ?? Defaults.goals[0]
    }

    func kpiValue(_ k: KPI) -> Double {
        switch k.auto ?? "" {
        case "train":
            return Double(data.days.values.filter { $0.habits.contains("train") }.count)
        case "strong":
            return Double(data.days.keys.filter { dayPct($0) >= 0.8 }.count)
        default:
            return data.kpiValues[k.id] ?? 0
        }
    }

    func progress(_ g: Goal) -> Double {
        var milestones = 0.0
        if !g.milestones.isEmpty {
            let reached = g.milestones.filter { data.milestonesDone.contains($0.id) }.count
            milestones = Double(reached) / Double(g.milestones.count)
        }
        if g.kpis.isEmpty { return milestones }
        var sum = 0.0
        for k in g.kpis {
            sum += min(kpiValue(k) / max(k.target, 1), 1)
        }
        return milestones * 0.5 + (sum / Double(g.kpis.count)) * 0.5
    }

    // MARK: Woche

    func weekKeys(_ offset: Int) -> [String] {
        let monday = D.add(D.monday(D.today), 7 * offset)
        return (0..<7).map { D.key(D.add(monday, $0)) }
    }

    func weekStats(_ keys: [String]) -> WeekStat {
        let today = todayKey
        let start = startKey
        var done = 0
        var counted = 0
        var best: Int? = nil
        var bestValue = 0
        for (i, k) in keys.enumerated() where k <= today && k >= start {
            let v = self.done(k)
            done += v
            counted += 1
            if v > bestValue {
                bestValue = v
                best = i
            }
        }
        let possible = counted * data.habits.count
        return WeekStat(done: done, possible: possible, pct: possible > 0 ? Double(done) / Double(possible) : 0, best: best)
    }

    func areaWeekPct(_ area: Area, _ keys: [String]) -> Double {
        let habits = data.habits.filter { $0.area == area }
        let past = keys.filter { $0 <= todayKey && $0 >= startKey }
        guard !habits.isEmpty, !past.isEmpty else { return 0 }
        var ticks = 0
        for k in past {
            let ticked = log(k).habits
            ticks += habits.filter { ticked.contains($0.id) }.count
        }
        return Double(ticks) / Double(habits.count * past.count)
    }

    func habitWeekPct(_ id: String, _ keys: [String]) -> Double {
        let past = keys.filter { $0 <= todayKey && $0 >= startKey }
        guard !past.isEmpty else { return 0 }
        let n = past.filter { log($0).habits.contains(id) }.count
        return Double(n) / Double(past.count)
    }

    struct WeekCell: Identifiable {
        let id: Int
        let pct: Double?
        let current: Bool
    }

    func yearWeeks() -> [WeekCell] {
        var comps = DateComponents()
        comps.year = 2027
        comps.month = 1
        comps.day = 1
        let jan1 = D.cal.date(from: comps) ?? D.today
        let first = D.monday(jan1)
        let today = todayKey
        var cells: [WeekCell] = []
        for w in 0..<52 {
            let monday = D.add(first, 7 * w)
            let keys = (0..<7).map { D.key(D.add(monday, $0)) }
            let stat = weekStats(keys)
            let isCurrent = keys.contains(today)
            let future = keys[0] > today
            cells.append(WeekCell(id: w, pct: (future || stat.possible == 0) ? nil : stat.pct, current: isCurrent))
        }
        return cells
    }

    func weekKeyBinding(_ week: String, _ path: WritableKeyPath<Review, String>) -> Binding<String> {
        Binding(
            get: { (self.data.reviews[week] ?? Review())[keyPath: path] },
            set: { newValue in
                var r = self.data.reviews[week] ?? Review()
                r[keyPath: path] = newValue
                self.data.reviews[week] = r
            }
        )
    }

    // MARK: Vision Boards

    func identity(for board: VisionBoard) -> String {
        data.identity[board.id] ?? Defaults.identity[board.id] ?? ""
    }

    var imageCount: Int { data.slots.count }

    func image(_ name: String) -> UIImage? {
        if let cached = cache.object(forKey: name as NSString) { return cached }
        let url = Store.visionDir.appendingPathComponent(name)
        guard let img = UIImage(contentsOfFile: url.path) else { return nil }
        cache.setObject(img, forKey: name as NSString)
        return img
    }

    func image(board: String, slot: Int) -> UIImage? {
        guard let name = data.slots["\(board)-\(slot)"] else { return nil }
        return image(name)
    }

    func addImages(_ datas: [Data], board: String, slot: Int?) {
        var targets: [Int] = []
        if let slot = slot {
            targets = [slot]
        } else {
            targets = (0..<Defaults.layout.count).filter { data.slots["\(board)-\($0)"] == nil }
        }
        for (raw, target) in zip(datas, targets) {
            guard let img = UIImage(data: raw) else { continue }
            let scaled = img.scaledDown(maxSide: 1600)
            guard let jpg = scaled.jpegData(compressionQuality: 0.85) else { continue }
            let name = UUID().uuidString + ".jpg"
            do {
                try jpg.write(to: Store.visionDir.appendingPathComponent(name), options: .atomic)
            } catch {
                continue
            }
            let key = "\(board)-\(target)"
            if let old = data.slots[key] { deleteFile(old) }
            data.slots[key] = name
        }
    }

    func removeImage(board: String, slot: Int) {
        let key = "\(board)-\(slot)"
        guard let name = data.slots[key] else { return }
        data.slots[key] = nil
        deleteFile(name)
    }

    private func deleteFile(_ name: String) {
        cache.removeObject(forKey: name as NSString)
        try? FileManager.default.removeItem(at: Store.visionDir.appendingPathComponent(name))
    }

    /// Baut ein Sperrbildschirm-Bild (1179 × 2556) aus dem Board.
    func wallpaper(for board: VisionBoard) -> UIImage {
        let size = CGSize(width: 1179, height: 2556)
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        format.opaque = true
        let statement = identity(for: board)
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        return renderer.image { ctx in
            UIColor(hex: 0xEDE3D7).setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
            for (i, r) in Defaults.layout.enumerated() {
                let rect = CGRect(x: r[0] / 100 * size.width,
                                  y: r[1] / 100 * size.height,
                                  width: r[2] / 100 * size.width,
                                  height: r[3] / 100 * size.height).insetBy(dx: 7, dy: 7)
                ctx.cgContext.saveGState()
                UIBezierPath(roundedRect: rect, cornerRadius: 28).addClip()
                if let img = image(board: board.id, slot: i) {
                    Store.drawCover(img, in: rect)
                } else {
                    UIColor(hex: 0xF8F2EB).setFill()
                    UIRectFill(rect)
                    UIColor(hex: board.hex, alpha: 0.45).setFill()
                    UIRectFill(rect)
                }
                ctx.cgContext.restoreGState()
            }
            let band = CGRect(x: 80, y: size.height / 2 - 170, width: size.width - 160, height: 340)
            UIColor(hex: 0xFAF5EE, alpha: 0.8).setFill()
            UIBezierPath(roundedRect: band, cornerRadius: 14).fill()
            Store.drawCentered(board.title, font: Store.serifItalic(size: 120), color: UIColor(hex: 0x3A2F28),
                               in: CGRect(x: band.minX + 30, y: band.minY + 40, width: band.width - 60, height: 170))
            Store.drawCentered(statement, font: UIFont.systemFont(ofSize: 40), color: UIColor(hex: 0x6E5E52),
                               in: CGRect(x: band.minX + 30, y: band.minY + 215, width: band.width - 60, height: 90))
        }
    }

    static func drawCover(_ img: UIImage, in rect: CGRect) {
        guard img.size.width > 0, img.size.height > 0 else { return }
        let scale = max(rect.width / img.size.width, rect.height / img.size.height)
        let w = img.size.width * scale
        let h = img.size.height * scale
        img.draw(in: CGRect(x: rect.midX - w / 2, y: rect.midY - h / 2, width: w, height: h))
    }

    static func drawCentered(_ text: String, font: UIFont, color: UIColor, in rect: CGRect) {
        var f = font
        let para = NSMutableParagraphStyle()
        para.alignment = .center
        para.lineBreakMode = .byTruncatingTail
        var attrs: [NSAttributedString.Key: Any] = [.font: f, .foregroundColor: color, .paragraphStyle: para]
        let string = text as NSString
        var width = string.size(withAttributes: attrs).width
        while width > rect.width && f.pointSize > 20 {
            f = f.withSize(f.pointSize * 0.94)
            attrs[.font] = f
            width = string.size(withAttributes: attrs).width
        }
        let height = string.size(withAttributes: attrs).height
        string.draw(in: CGRect(x: rect.minX, y: rect.midY - height / 2, width: rect.width, height: height + 4), withAttributes: attrs)
    }

    static func serifItalic(size: CGFloat) -> UIFont {
        let base = UIFont.systemFont(ofSize: size, weight: .regular)
        var descriptor = base.fontDescriptor
        if let serif = descriptor.withDesign(.serif) { descriptor = serif }
        if let italic = descriptor.withSymbolicTraits(.traitItalic) { descriptor = italic }
        return UIFont(descriptor: descriptor, size: size)
    }

    // MARK: Nachrichten für Claude

    var checkinPrompt: String {
        intro("""
        Du bist mein warmer, ehrlicher Coach für meinen 2027 Masterplan. Sprich Deutsch und duze mich. Schreib kurz (höchstens 120 Wörter pro Nachricht) und stell immer nur EINE Frage.
        Führe mich durch meinen Monats-Check-in in vier Schritten: 1) Erfolge feiern, 2) Was bewegt sich, was hakt – schau dafür auf meine Daten, 3) Gewohnheiten für den nächsten Monat anpassen (höchstens drei Änderungen), 4) Mein Fokus: drei Dinge für den nächsten Monat. Fass am Ende alles als kurze Liste zusammen.
        Sei ehrlich, wenn ein Ziel gerade unrealistisch wirkt, und schlag den nächsten machbaren Schritt vor. Beim Abnehmen: keine Crash-Diäten und keine Kalorienzahlen – langsam, über Gewohnheiten, Training, Protein und Schlaf.
        """)
    }

    var ritualPrompt: String {
        intro("""
        Du bist mein warmer, ehrlicher Coach. Sprich Deutsch und duze mich. Schreib kurz (höchstens 120 Wörter pro Nachricht) und stell immer nur EINE Frage.
        Führe mich durch mein Jahresritual für 2027, Schritt für Schritt: 1) Rückblick 2026: drei Erfolge und eine Lektion. 2) Wie soll sich 2027 anfühlen – drei Worte. 3) Meine Ziele pro Lebensbereich schärfen. 4) Meine drei wichtigsten Schlüsselgewohnheiten. 5) Eine kurze Visualisierung meines Dezembers 2027. 6) Zum Schluss schreibst du mir einen Brief von meinem Zukunfts-Ich vom 31. Dezember 2027 (etwa 180 Wörter), der mit „Hey du,“ beginnt.
        Bleib bei Gesundheit verantwortungsvoll: keine Crash-Diäten, keine Kalorienzahlen.
        """)
    }

    private func intro(_ instructions: String) -> String {
        let last30 = (0..<30).map { D.key(D.add(D.today, -$0)) }
        let avg = last30.map { dayPct($0) }.reduce(0, +) / 30
        var lines: [String] = [instructions, "", "Meine Daten (Stand \(D.format(Date(), "d. MMMM yyyy"))):"]
        lines.append("Level \(level.index + 1) – \(level.name), \(xp) XP")
        lines.append("Gewohnheiten der letzten 30 Tage: im Schnitt \(Int((avg * 100).rounded())) %")
        for h in data.habits {
            let n = last30.filter { log($0).habits.contains(h.id) }.count
            lines.append("- \(h.name): \(n)/30 Tage, Serie \(streak(h.id)) Tage")
        }
        lines.append("")
        lines.append("Meine Ziele 2027:")
        for g in data.goals {
            lines.append("\(g.area.name) (\(Int((progress(g) * 100).rounded())) %): \(g.title)")
            for k in g.kpis {
                lines.append("  \(k.label): \(Int(kpiValue(k))) von \(Int(k.target))")
            }
            for m in g.milestones {
                lines.append("  [\(data.milestonesDone.contains(m.id) ? "x" : " ")] \(m.quarter): \(m.text)")
            }
        }
        lines.append("")
        lines.append("Meine Bremsen: keine feste Routine, Essen und Snacks, schwankende Motivation, Handy und Ablenkung.")
        lines.append("")
        lines.append("Bitte beginne jetzt.")
        return lines.joined(separator: "\n")
    }
}

extension UIImage {
    func scaledDown(maxSide: CGFloat) -> UIImage {
        let longest = max(size.width, size.height)
        guard longest > maxSide, longest > 0 else { return self }
        let factor = maxSide / longest
        let newSize = CGSize(width: size.width * factor, height: size.height * factor)
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        return UIGraphicsImageRenderer(size: newSize, format: format).image { _ in
            draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
}
