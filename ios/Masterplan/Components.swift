import SwiftUI
import UIKit

// MARK: - Farben und Schrift

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: alpha)
    }
}

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255,
                  green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255,
                  alpha: alpha)
    }
}

enum Theme {
    static let bg = Color(hex: 0xF6F0E8)
    static let card = Color(hex: 0xFFFCF8)
    static let ink = Color(hex: 0x3A2F28)
    static let mut = Color(hex: 0x86766A)
    static let pill = Color(hex: 0x5E4E42)
    static let pillInk = Color(hex: 0xFBF6F0)
    static let gold = Color(hex: 0xB98C62)
    static let line = Color(hex: 0x5C4430, alpha: 0.12)
    static let warn = Color(hex: 0xB4655F)
}

extension Font {
    static func serif(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }
}

// MARK: - Datum

enum D {
    static let cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.locale = Locale(identifier: "de_DE")
        c.firstWeekday = 2
        return c
    }()

    static let keyFormatter: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone.current
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static let wd: [String] = ["Mo", "Di", "Mi", "Do", "Fr", "Sa", "So"]

    static var today: Date { cal.startOfDay(for: Date()) }

    static func key(_ d: Date) -> String { keyFormatter.string(from: d) }

    static func date(_ key: String) -> Date { keyFormatter.date(from: key) ?? today }

    static func add(_ d: Date, _ days: Int) -> Date { cal.date(byAdding: .day, value: days, to: d) ?? d }

    static func monday(_ d: Date) -> Date {
        let start = cal.startOfDay(for: d)
        let weekday = cal.component(.weekday, from: start)
        return add(start, -((weekday + 5) % 7))
    }

    static func format(_ d: Date, _ pattern: String) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "de_DE")
        f.dateFormat = pattern
        return f.string(from: d)
    }

    static func time(_ d: Date) -> String { format(d, "HH:mm") }
}

// MARK: - Haptik

enum Haptic {
    static func tap() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}

// MARK: - Bausteine

struct CardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Theme.card))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(Theme.line, lineWidth: 1))
            .shadow(color: Color(hex: 0x6E4628, alpha: 0.08), radius: 16, x: 0, y: 10)
    }
}

struct FieldStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white.opacity(0.75)))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.line, lineWidth: 1))
    }
}

extension View {
    func card() -> some View { modifier(CardStyle()) }
    func field() -> some View { modifier(FieldStyle()) }
}

struct Eyebrow: View {
    let text: String
    let color: Color

    init(_ text: String, color: Color = Theme.mut) {
        self.text = text
        self.color = color
    }

    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 12, weight: .medium))
            .tracking(1.8)
            .foregroundStyle(color)
    }
}

struct PageHeader: View {
    let eyebrow: String
    let title: String

    var body: some View {
        VStack(spacing: 8) {
            Eyebrow(eyebrow)
            Text(title)
                .font(.serif(36, .medium))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 12)
    }
}

struct PillButtonStyle: ButtonStyle {
    var filled: Bool = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .medium))
            .padding(.horizontal, 20)
            .frame(minHeight: 46)
            .foregroundStyle(filled ? Theme.pillInk : Theme.ink)
            .background(Capsule().fill(filled ? Theme.pill : Color.clear))
            .overlay(Capsule().stroke(filled ? Color.clear : Theme.line, lineWidth: 1))
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

struct Chip: View {
    let title: String
    let on: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14, weight: .medium))
                .padding(.horizontal, 16)
                .frame(minHeight: 40)
                .foregroundStyle(on ? Theme.pillInk : Theme.mut)
                .background(Capsule().fill(on ? Theme.pill : Theme.card))
                .overlay(Capsule().stroke(on ? Color.clear : Theme.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

struct CheckCircle: View {
    let on: Bool

    var body: some View {
        ZStack {
            Circle().fill(on ? Theme.gold : Color.clear)
            Circle().strokeBorder(on ? Theme.gold : Color(hex: 0xCDB9A6), lineWidth: 1.5)
            if on {
                Image(systemName: "checkmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Color.white)
            }
        }
        .frame(width: 26, height: 26)
        .animation(.easeOut(duration: 0.15), value: on)
    }
}

struct Ring: View {
    let progress: Double
    let color: Color
    var lineWidth: CGFloat = 8
    var label: String? = nil
    var labelSize: CGFloat = 18

    var body: some View {
        ZStack {
            Circle().stroke(Theme.line, lineWidth: lineWidth)
            if progress > 0 {
                Circle()
                    .trim(from: 0, to: CGFloat(min(progress, 1)))
                    .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            if let label = label {
                Text(label).font(.serif(labelSize, .medium))
            }
        }
        .padding(lineWidth / 2)
        .animation(.easeOut(duration: 0.4), value: progress)
    }
}

struct ProgressBar: View {
    let value: Double
    let color: Color

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.line)
                Capsule()
                    .fill(color)
                    .frame(width: geo.size.width * CGFloat(min(max(value, 0), 1)))
            }
        }
        .frame(height: 6)
    }
}

/// Knopf, den man gedrückt halten muss – für das tägliche Versprechen.
struct HoldButton: View {
    let title: String
    let action: () -> Void
    @State private var pressing = false

    var body: some View {
        ZStack {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.pill.opacity(0.12))
                    Capsule()
                        .fill(Theme.pill)
                        .frame(width: pressing ? geo.size.width : 0)
                }
            }
            HStack(spacing: 8) {
                Image(systemName: "hand.raised.fill")
                Text(title).font(.system(size: 16, weight: .medium))
            }
            .foregroundStyle(pressing ? Theme.pillInk : Theme.ink)
        }
        .frame(height: 56)
        .contentShape(Capsule())
        .onLongPressGesture(minimumDuration: 1.2, maximumDistance: 40, perform: {
            action()
        }, onPressingChanged: { isPressing in
            withAnimation(isPressing ? .linear(duration: 1.2) : .easeOut(duration: 0.25)) {
                pressing = isPressing
            }
            if isPressing { Haptic.tap() }
        })
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { action() }
    }
}

/// Einfacher Zeilenumbruch für Wörter und Chips.
struct FlowLayout: Layout {
    var spacing: CGFloat = 10
    var lineSpacing: CGFloat = 4

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var lineHeight: CGFloat = 0
        var widest: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > maxWidth {
                y += lineHeight + lineSpacing
                x = 0
                lineHeight = 0
            }
            x += size.width + spacing
            lineHeight = max(lineHeight, size.height)
            widest = max(widest, x - spacing)
        }
        return CGSize(width: min(widest, maxWidth), height: y + lineHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var lineHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > bounds.minX && x + size.width > bounds.maxX {
                y += lineHeight + lineSpacing
                x = bounds.minX
                lineHeight = 0
            }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }
    }
}

// MARK: - Lebensrad

struct Wedge: Shape {
    let center: CGPoint
    let radius: CGFloat
    let startDegrees: Double
    let endDegrees: Double

    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: center)
        let steps = 24
        for s in 0...steps {
            let deg = startDegrees + (endDegrees - startDegrees) * Double(s) / Double(steps)
            let rad = deg * Double.pi / 180
            let point = CGPoint(x: center.x + radius * CGFloat(cos(rad)),
                                y: center.y + radius * CGFloat(sin(rad)))
            p.addLine(to: point)
        }
        p.closeSubpath()
        return p
    }
}

struct WheelSlice: View {
    let area: Area
    let value: Double
    let index: Int
    let size: CGSize

    var body: some View {
        let r: CGFloat = min(size.width, size.height) / 2
        let c = CGPoint(x: size.width / 2, y: size.height / 2)
        let start: Double = -90 + Double(index) * 72 + 1.5
        let end: Double = start + 69
        let inner: CGFloat = r * CGFloat(0.16 + 0.84 * max(value, 0.03))
        let mid: Double = (start + 34.5) * Double.pi / 180
        let labelX: CGFloat = c.x + CGFloat(cos(mid)) * r * 0.64
        let labelY: CGFloat = c.y + CGFloat(sin(mid)) * r * 0.64
        ZStack {
            Wedge(center: c, radius: r, startDegrees: start, endDegrees: end)
                .fill(area.color.opacity(0.2))
            Wedge(center: c, radius: inner, startDegrees: start, endDegrees: end)
                .fill(area.color.opacity(0.9))
            VStack(spacing: 1) {
                Text("\(Int((value * 100).rounded()))%")
                    .font(.serif(15, .medium))
                Text(area.short.uppercased())
                    .font(.system(size: 9, weight: .medium))
                    .tracking(1.2)
                    .opacity(0.75)
            }
            .position(x: labelX, y: labelY)
        }
    }
}

struct LifeWheel: View {
    let values: [Double]

    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(Array(Area.allCases.enumerated()), id: \.offset) { item in
                    WheelSlice(area: item.element,
                               value: item.offset < values.count ? values[item.offset] : 0,
                               index: item.offset,
                               size: geo.size)
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Lebensrad")
    }
}
