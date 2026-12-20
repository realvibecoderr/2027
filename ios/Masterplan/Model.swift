import SwiftUI

// MARK: - Lebensbereiche

enum Area: String, Codable, CaseIterable, Identifiable {
    case body, social, model, money, mind

    var id: String { rawValue }

    var name: String {
        switch self {
        case .body: return "Körper & Gesundheit"
        case .social: return "Social Media"
        case .model: return "Modeln"
        case .money: return "Geld & Kooperationen"
        case .mind: return "Mindset & Disziplin"
        }
    }

    var short: String {
        switch self {
        case .body: return "Körper"
        case .social: return "Social"
        case .model: return "Modeln"
        case .money: return "Geld"
        case .mind: return "Mindset"
        }
    }

    var hex: UInt32 {
        switch self {
        case .body: return 0xE2A3A6
        case .social: return 0xEDBB93
        case .model: return 0xB7A3DA
        case .money: return 0xA3C29A
        case .mind: return 0xE3C878
        }
    }

    var color: Color { Color(hex: hex) }
}

// MARK: - Daten

struct Habit: Codable, Identifiable, Hashable {
    var id: String
    var name: String
    var area: Area
    var mini: String
}

struct Milestone: Codable, Identifiable, Hashable {
    var id: String
    var quarter: String
    var text: String
}

struct KPI: Codable, Identifiable, Hashable {
    var id: String
    var label: String
    var target: Double
    var auto: String?
}

struct Goal: Codable, Identifiable {
    var area: Area
    var title: String
    var why: String
    var kpis: [KPI]
    var milestones: [Milestone]
    var note: String

    var id: String { area.rawValue }
}

struct Review: Codable {
    var good: String = ""
    var brake: String = ""
    var focus: String = ""
}

struct DayLog: Codable {
    var habits: Set<String> = []
    var routine: Set<String> = []
    var frog: String = ""
    var frogDone: Bool = false
    var top: [String] = ["", "", ""]
    var topDone: [Bool] = [false, false, false]
    var water: Int = 0
    var mood: Int? = nil
    var committedAt: Date? = nil
    var focus: Int = 0
    var gratitude: String = ""
    var did: String = ""
    var better: String = ""

    init() {}

    enum CodingKeys: String, CodingKey {
        case habits, routine, frog, frogDone, top, topDone, water, mood, committedAt, focus, gratitude, did, better
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        habits = try c.decodeIfPresent(Set<String>.self, forKey: .habits) ?? []
        routine = try c.decodeIfPresent(Set<String>.self, forKey: .routine) ?? []
        frog = try c.decodeIfPresent(String.self, forKey: .frog) ?? ""
        frogDone = try c.decodeIfPresent(Bool.self, forKey: .frogDone) ?? false
        top = try c.decodeIfPresent([String].self, forKey: .top) ?? ["", "", ""]
        topDone = try c.decodeIfPresent([Bool].self, forKey: .topDone) ?? [false, false, false]
        water = try c.decodeIfPresent(Int.self, forKey: .water) ?? 0
        mood = try c.decodeIfPresent(Int.self, forKey: .mood)
        committedAt = try c.decodeIfPresent(Date.self, forKey: .committedAt)
        focus = try c.decodeIfPresent(Int.self, forKey: .focus) ?? 0
        gratitude = try c.decodeIfPresent(String.self, forKey: .gratitude) ?? ""
        did = try c.decodeIfPresent(String.self, forKey: .did) ?? ""
        better = try c.decodeIfPresent(String.self, forKey: .better) ?? ""
        while top.count < 3 { top.append("") }
        while topDone.count < 3 { topDone.append(false) }
    }
}

struct AppData: Codable {
    var name: String = ""
    var start: String? = nil
    var habits: [Habit] = Defaults.habits
    var days: [String: DayLog] = [:]
    var goals: [Goal] = Defaults.goals
    var milestonesDone: Set<String> = []
    var kpiValues: [String: Double] = [:]
    var slots: [String: String] = [:]
    var identity: [String: String] = [:]
    var letter: String = Defaults.letter
    var weekPlan: [String] = Defaults.weekPlan
    var resets: [String: Set<Int>] = [:]
    var reviews: [String: Review] = [:]

    init() {}

    enum CodingKeys: String, CodingKey {
        case name, start, habits, days, goals, milestonesDone, kpiValues, slots, identity, letter, weekPlan, resets, reviews
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? ""
        start = try c.decodeIfPresent(String.self, forKey: .start)
        habits = try c.decodeIfPresent([Habit].self, forKey: .habits) ?? Defaults.habits
        days = try c.decodeIfPresent([String: DayLog].self, forKey: .days) ?? [:]
        goals = try c.decodeIfPresent([Goal].self, forKey: .goals) ?? Defaults.goals
        milestonesDone = try c.decodeIfPresent(Set<String>.self, forKey: .milestonesDone) ?? []
        kpiValues = try c.decodeIfPresent([String: Double].self, forKey: .kpiValues) ?? [:]
        slots = try c.decodeIfPresent([String: String].self, forKey: .slots) ?? [:]
        identity = try c.decodeIfPresent([String: String].self, forKey: .identity) ?? [:]
        letter = try c.decodeIfPresent(String.self, forKey: .letter) ?? Defaults.letter
        weekPlan = try c.decodeIfPresent([String].self, forKey: .weekPlan) ?? Defaults.weekPlan
        resets = try c.decodeIfPresent([String: Set<Int>].self, forKey: .resets) ?? [:]
        reviews = try c.decodeIfPresent([String: Review].self, forKey: .reviews) ?? [:]
        while weekPlan.count < 7 { weekPlan.append("") }
    }
}

struct VisionBoard: Identifiable {
    let id: String
    let chip: String
    let title: String
    let hex: UInt32
    let prompts: [String]

    var color: Color { Color(hex: hex) }
}

struct Routine {
    let title: String
    let prefix: String
    let items: [String]
}

struct LevelInfo {
    let index: Int
    let name: String
    let progress: Double
    let toNext: Int
}

struct WeekStat {
    let done: Int
    let possible: Int
    let pct: Double
    let best: Int?
}

// MARK: - Startinhalte

enum Defaults {
    static let habits: [Habit] = [
        Habit(id: "train", name: "Training: Gym, Boxen oder Laufen", area: .body, mini: "Schuhe an und ein Satz Liegestütze."),
        Habit(id: "steps", name: "10.000 Schritte", area: .body, mini: "10 Minuten rausgehen – jetzt."),
        Habit(id: "protein", name: "Protein zu jeder Mahlzeit", area: .body, mini: "Ein Skyr oder ein Glas Milch."),
        Habit(id: "water", name: "3 Liter Wasser", area: .body, mini: "Ein großes Glas, sofort."),
        Habit(id: "nosnack", name: "Nach 20 Uhr kein Snacken", area: .body, mini: "Zähne putzen – dann ist die Küche zu."),
        Habit(id: "content", name: "Content gefilmt oder gepostet", area: .social, mini: "Einen 10-Sekunden-Clip filmen."),
        Habit(id: "model", name: "15 Min. Model-Arbeit: Posing, Walk, Digitals", area: .model, mini: "2 Minuten Posing vor dem Spiegel."),
        Habit(id: "money", name: "Geld-Schritt: Brand angeschrieben oder Einnahmen getrackt", area: .money, mini: "Eine einzige Mail an eine Brand."),
        Habit(id: "phone", name: "Handy erst nach der Morgenroutine", area: .mind, mini: "Handy in einen anderen Raum legen."),
        Habit(id: "sleep", name: "7–8 Stunden Schlaf", area: .mind, mini: "Licht 15 Minuten früher aus."),
        Habit(id: "journal", name: "Abendreflexion im Journal", area: .mind, mini: "Einen einzigen Satz aufschreiben.")
    ]

    static let goals: [Goal] = [
        Goal(area: .body,
             title: "Flacher, definierter Bauch und ein fitter, gesunder Körper",
             why: "Ich will mich in meinem Körper stark fühlen – vor der Kamera und im Alltag.",
             kpis: [KPI(id: "trainings", label: "Trainings seit Start", target: 180, auto: "train")],
             milestones: ms("body", [("Q1", "8 Wochen am Stück: 3× Gym plus Boxen pro Woche"),
                                     ("Q1", "Ernährung steht: Protein zu jeder Mahlzeit, abends kein Snacken"),
                                     ("Q2", "Fortschrittsfotos zeigen einen sichtbaren Unterschied zum Januar"),
                                     ("Q2", "10.000 Schritte sind Alltag"),
                                     ("Q3", "Bauchmuskeln sichtbar, Taille deutlich schmaler"),
                                     ("Q4", "Shooting-ready – und die Gewohnheiten laufen von allein")]),
             note: "Bauchfett lässt sich nicht gezielt wegtrainieren: Es geht über den ganzen Körper runter – mit Training, genug Protein, einem leichten Kaloriendefizit und gutem Schlaf. Bauchtraining macht die Muskeln dann sichtbar. Langsam ist nachhaltig: kein Crash, sondern jede Woche ein bisschen."),
        Goal(area: .social,
             title: "100.000 Follower auf TikTok und 100.000 auf Instagram",
             why: "Reichweite öffnet Türen: für Modeljobs, Kooperationen und mein eigenes Ding.",
             kpis: [KPI(id: "tiktok", label: "TikTok-Follower", target: 100_000, auto: nil),
                    KPI(id: "insta", label: "Instagram-Follower", target: 100_000, auto: nil)],
             milestones: ms("social", [("Q1", "Nische und 3 Content-Säulen festgelegt"),
                                       ("Q1", "60 Videos gepostet, also 4–5 pro Woche"),
                                       ("Q2", "Die ersten 10.000 auf einer Plattform"),
                                       ("Q2", "Ein Video mit über 100.000 Aufrufen"),
                                       ("Q3", "50.000 auf einer Plattform"),
                                       ("Q4", "100.000 auf TikTok"),
                                       ("Q4", "100.000 auf Instagram")]),
             note: "100.000 auf zwei Plattformen in einem Jahr ist ein großes Traumziel. Steuern kannst du die Routine: regelmäßig posten, aus jedem Video lernen, dranbleiben. Die Zahlen folgen dem."),
        Goal(area: .model,
             title: "Erste bezahlte Modeljobs und eine internationale Agentur",
             why: "Ich will zeigen, was in mir steckt – auf Fotos, die in anderen Ländern gesehen werden.",
             kpis: [KPI(id: "apps", label: "Bewerbungen an Agenturen", target: 15, auto: nil)],
             milestones: ms("model", [("Q1", "Digitals (natürliche Fotos ohne Filter) und Maße aktuell"),
                                      ("Q1", "3 TFP-Shootings für das Portfolio"),
                                      ("Q2", "Bei 15 seriösen Agenturen beworben"),
                                      ("Q2", "Eine Mutteragentur gefunden"),
                                      ("Q3", "Erster bezahlter Job"),
                                      ("Q4", "Vertreten von einer internationalen Agentur")]),
             note: "Seriöse Agenturen verlangen kein Geld im Voraus – keine Gebühren für Aufnahme, Kurse oder Pflicht-Shootings. Der Weg ins Ausland läuft meist über eine Mutteragentur, die dich vermittelt."),
        Goal(area: .money,
             title: "Mindestens 1.000 € durch Kooperationen verdienen",
             why: "Eigenes Geld durch meine Arbeit – das macht mich unabhängig.",
             kpis: [KPI(id: "euro", label: "Eingenommen in €", target: 1000, auto: nil)],
             milestones: ms("money", [("Q1", "Media Kit und Preisliste fertig"),
                                      ("Q2", "Erste bezahlte Kooperation"),
                                      ("Q2", "Jede Woche 3 Brands angeschrieben"),
                                      ("Q3", "500 € erreicht"),
                                      ("Q4", "1.000 € erreicht"),
                                      ("Q4", "Von jeder Einnahme einen festen Teil zurückgelegt")]),
             note: ""),
        Goal(area: .mind,
             title: "Disziplin, die nicht von Motivation abhängt",
             why: "Ich will mir selbst vertrauen können: Was ich mir vornehme, mache ich.",
             kpis: [KPI(id: "strong", label: "Tage mit mindestens 80 % Gewohnheiten", target: 200, auto: "strong")],
             milestones: ms("mind", [("Q1", "30 Tage Morgenroutine ohne Handy"),
                                     ("Q1", "Bildschirmzeit unter 3 Stunden am Tag"),
                                     ("Q2", "66 Tage Serie bei meiner wichtigsten Gewohnheit"),
                                     ("Q3", "Keinen Monats-Check-in ausgelassen"),
                                     ("Q4", "12 von 12 Monats-Check-ins gemacht")]),
             note: "Neue Gewohnheiten brauchen laut einer bekannten Studie im Schnitt gut zwei Monate, bis sie automatisch laufen – nicht 21 Tage. Ein verpasster Tag ist kein Problem, zwei hintereinander schon.")
    ]

    static func ms(_ area: String, _ items: [(String, String)]) -> [Milestone] {
        var out: [Milestone] = []
        for (i, item) in items.enumerated() {
            out.append(Milestone(id: "\(area)-\(i)", quarter: item.0, text: item.1))
        }
        return out
    }

    static let boards: [VisionBoard] = [
        VisionBoard(id: "cover", chip: "Cover", title: "Mein 2027", hex: 0xE0BB9C,
                    prompts: ["Du an deinem stärksten Tag", "Ein Ort, an dem du 2027 sein willst", "Dein Lieblingsbild von dir", "Ein Detail, das nach Erfolg aussieht", "Licht, das dich ruhig macht", "Das Gefühl von Freiheit"]),
        VisionBoard(id: "body", chip: "Körper", title: "Körper & Gesundheit", hex: Area.body.hex,
                    prompts: ["Du nach dem Boxtraining", "Ein Gericht, das dich stark macht", "Dein Gym im Morgenlicht", "Ein Körper, der dich inspiriert", "Deine Laufstrecke", "Erholung: Schlaf, Sauna, Ruhe"]),
        VisionBoard(id: "social", chip: "Social", title: "Social Media", hex: Area.social.hex,
                    prompts: ["Dein Filming-Set-up", "Ein Thumbnail, auf das du stolz bist", "Die Zahl 100k", "Eine Brand, mit der du arbeiten willst", "Eine Stadt als Kulisse", "Das Gefühl: gesehen werden"]),
        VisionBoard(id: "model", chip: "Modeln", title: "Modeln", hex: Area.model.hex,
                    prompts: ["Ein Look aus einem Shooting, das du liebst", "Studio, Licht, Kamera", "Backstage-Moment", "Die Stadt deiner internationalen Agentur", "Deine Digitals: schlicht und ehrlich", "Das Gefühl: selbstbewusst"]),
        VisionBoard(id: "money", chip: "Geld", title: "Geld & Kooperationen", hex: Area.money.hex,
                    prompts: ["Dein erster unterschriebener Deal", "Etwas, das du dir davon kaufst", "Ein ruhiger Arbeitsplatz", "Eine Reise, selbst bezahlt", "Dein Media Kit", "Das Gefühl: unabhängig"]),
        VisionBoard(id: "mind", chip: "Mindset", title: "Mindset & Disziplin", hex: Area.mind.hex,
                    prompts: ["Morgenlicht ohne Handy", "Dein Journal", "Ein aufgeräumtes Zimmer", "Eine ruhige Landschaft", "Ein Satz, der dich trägt", "Das Gefühl: Kontrolle"])
    ]

    static let identity: [String: String] = [
        "cover": "Ich bin jemand, der dranbleibt.",
        "body": "Ich bin stark, gesund und stolz auf meinen Körper.",
        "social": "Ich erschaffe Content, den Menschen lieben.",
        "model": "Ich stehe selbstbewusst vor jeder Kamera.",
        "money": "Ich verdiene Geld mit dem, was ich liebe.",
        "mind": "Ich halte meine Versprechen an mich selbst."
    ]

    /// Collage im iPhone-Format, Angaben in Prozent: x, y, Breite, Höhe
    static let layout: [[CGFloat]] = [
        [0, 0, 55, 34], [55, 0, 45, 24], [0, 34, 55, 30],
        [55, 24, 45, 40], [0, 64, 55, 36], [55, 64, 45, 36]
    ]

    static let tips: [(String, String)] = [
        ("Gefühl vor Gegenstand", "Nimm Bilder, die sich so anfühlen, wie du dich 2027 fühlen willst."),
        ("Du gehörst ins Bild", "Eigene Fotos – vom Training, von Shootings, von dir – wirken stärker als fremde."),
        ("Konkret statt vage", "Zeig das Ergebnis: das Studio, die Stadt, die Zahl."),
        ("Ein Stil, ruhige Farben", "Dann wirkt das Board wie aus einem Guss."),
        ("Jeden Tag sehen", "Als Sperrbildschirm schaust du es ganz automatisch an.")
    ]

    static let affirmations: [String] = [
        "Meine Träume dürfen leicht wahr werden.",
        "Ich bin diszipliniert, auch wenn die Motivation leise ist.",
        "Mein Körper wird jeden Tag stärker.",
        "Ich bin bereit, gesehen zu werden.",
        "Jeder Tag, an dem ich auftauche, zählt.",
        "Ich halte meine Versprechen an mich selbst.",
        "Ich werde die Person, die 2027 alles erreicht."
    ]

    static func affirmation(for date: Date) -> String {
        let day = D.cal.ordinality(of: .day, in: .year, for: date) ?? 0
        return affirmations[day % affirmations.count]
    }

    static let feelings: [String] = ["stark", "frei", "diszipliniert", "selbstbewusst", "gesehen", "ruhig", "stolz", "fokussiert", "energiegeladen", "unabhängig", "dankbar", "bereit"]

    static let ifThen: [(String, String)] = [
        ("Keine feste Routine", "Wenn ich aufwache, dann trinke ich Wasser und öffne zuerst diese App – nicht Instagram."),
        ("Essen und Snacks", "Wenn ich nach 20 Uhr Hunger bekomme, dann trinke ich Tee oder esse Skyr. Chips kommen gar nicht erst ins Zimmer."),
        ("Motivation schwankt", "Wenn ich keine Lust habe, dann mache ich die 2-Minuten-Version. Nie zweimal hintereinander auslassen."),
        ("Handy und Ablenkung", "Wenn ich eine App öffnen will, die nicht im Plan steht, dann starte ich stattdessen den Fokus-Timer.")
    ]

    static let routines: [Routine] = [
        Routine(title: "Morgenroutine", prefix: "m", items: ["Ein großes Glas Wasser", "App öffnen, Frosch festlegen", "10 Minuten Tageslicht oder kurzer Spaziergang", "Erst jetzt das Handy entsperren"]),
        Routine(title: "Abendroutine", prefix: "e", items: ["10-Minuten-Zimmer-Reset", "Sporttasche und Outfit für morgen", "Journal: drei Fragen", "Handy um 22:30 weg vom Bett"])
    ]

    static let resetItems: [String] = ["Meal-Prep für drei Tage", "Wäsche und Zimmer", "Content-Plan und Batch-Filming", "Wochenreview ausfüllen", "Fortschrittsfoto (erster Sonntag im Monat)"]

    static let weekPlan: [String] = [
        "Boxen um 19 Uhr · Videos für die Woche filmen",
        "Gym: Oberkörper · Video posten",
        "Lockerer Lauf · 20 Min. Posing-Session",
        "Gym: Rücken und Core · Video posten",
        "Gym: Beine · 3 Brands anschreiben",
        "Shooting oder Outdoor-Content · Video posten",
        "Sonntags-Reset · Wochenreview · Batch-Filming"
    ]

    static let moods: [String] = ["Erschöpft", "Schlapp", "Okay", "Gut", "Strahlend"]
    static let moodIcons: [String] = ["battery.0percent", "battery.25percent", "battery.50percent", "battery.75percent", "battery.100percent.bolt"]

    static let meditation: [String] = [
        "Setz dich bequem hin. Schließe die Augen, wenn du magst.",
        "Atme vier Sekunden ein … und vier Sekunden aus. Ganz ruhig.",
        "Stell dir vor: Es ist Dezember 2027. Du schaust zurück auf dein Jahr.",
        "Du siehst dich im Spiegel – stark, definiert, gesund. Spür, wie stolz du bist.",
        "Dein Handy vibriert: eine neue Kooperationsanfrage. So viele Menschen sehen deine Videos, weil du drangeblieben bist.",
        "Du stehst in einem hellen Studio. Deine Agentur hat dich gebucht. Du weißt genau, was du tust.",
        "Spür dieses Gefühl: ruhig, sicher, verdient. Es gehört schon jetzt zu dir.",
        "Atme tief ein. Nimm dieses Gefühl mit in deinen Tag. Öffne langsam die Augen."
    ]

    static let levelXP: [Int] = [0, 300, 800, 1600, 3000, 5000, 8000, 12000, 17000, 25000]
    static let levelNames: [String] = ["Startklar", "Dranbleiber", "Routine-Bauer", "Fokus-Maschine", "Unaufhaltbar", "Bestform", "Vorbild", "Legende", "Dein 2027-Ich", "Masterplan erfüllt"]

    static let letter: String = """
    Hey du,

    ich schreibe dir vom 31. Dezember 2027. Ich will, dass du weißt: Es hat funktioniert. Nicht, weil jeder Tag perfekt war – sondern weil du an den schlechten Tagen trotzdem die 2-Minuten-Version gemacht hast.

    Erinnerst du dich an die Abende, an denen du keine Lust aufs Training hattest? Du bist trotzdem hingegangen. Heute fühle ich mich in meinem Körper zu Hause. Das Boxen hat mich stark gemacht, und ich esse so, dass ich Energie habe.

    Unsere Videos haben Menschen erreicht – mehr, als wir uns damals vorstellen konnten. Dann kam die erste Kooperation, dann die nächste. Und das Gefühl, als die Agentur sich gemeldet hat … das wirst du nie vergessen.

    Du musst nicht jeden Tag motiviert sein. Du musst nur heute auftauchen.

    Ich warte hier auf dich.
    Dein 2027-Ich
    """
}
