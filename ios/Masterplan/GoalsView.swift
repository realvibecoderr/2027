import SwiftUI
import UIKit

struct GoalsView: View {
    @EnvironmentObject var store: Store
    @State private var copied: String? = nil

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                PageHeader(eyebrow: "2027 Masterplan · Ziele", title: "Meine Ziele 2027")
                checkinCard
                statsGrid
                wheelCard
                feelCard
                ForEach(store.data.goals.indices, id: \.self) { i in
                    GoalCard(index: i)
                }
                letterCard
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 32)
            .foregroundStyle(Theme.ink)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.bg.ignoresSafeArea())
    }

    private var checkinCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Eyebrow("Mit Claude")
            Text("Einmal im Monat schaust du mit Claude, was sich bewegt, feierst deine Erfolge und passt deine Gewohnheiten an. Die App schreibt dir die Nachricht mit all deinen Daten – kopieren, in Claude einfügen, los.")
                .font(.system(size: 15))
            HStack(spacing: 8) {
                Button {
                    copy(store.checkinPrompt, as: "checkin")
                } label: {
                    Label(copied == "checkin" ? "Kopiert" : "Monats-Check-in", systemImage: copied == "checkin" ? "checkmark" : "doc.on.doc")
                }
                .buttonStyle(PillButtonStyle())
                Button {
                    copy(store.ritualPrompt, as: "ritual")
                } label: {
                    Label(copied == "ritual" ? "Kopiert" : "Jahresritual", systemImage: copied == "ritual" ? "checkmark" : "sparkles")
                }
                .buttonStyle(PillButtonStyle(filled: false))
            }
            if let url = URL(string: "https://claude.ai/new") {
                Link(destination: url) {
                    Text("Claude öffnen und einfügen →")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Theme.gold)
                }
            }
        }
        .card()
    }

    private func copy(_ text: String, as id: String) {
        UIPasteboard.general.string = text
        copied = id
        Haptic.success()
    }

    private var statsGrid: some View {
        let msTotal = store.data.goals.reduce(0) { $0 + $1.milestones.count }
        let msDone = store.data.goals.reduce(0) { acc, g in
            acc + g.milestones.filter { store.data.milestonesDone.contains($0.id) }.count
        }
        return LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
            StatTile(value: "\(store.xp)", label: "XP gesammelt")
            StatTile(value: "\(msDone)/\(msTotal)", label: "Meilensteine")
            StatTile(value: "\(store.data.habits.count)", label: "Gewohnheiten")
            StatTile(value: "\(store.imageCount)", label: "Vision-Bilder")
        }
    }

    private var wheelCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Eyebrow("Lebensrad")
            LifeWheel(values: Area.allCases.map { store.progress(store.goal($0)) })
                .frame(maxWidth: 300)
                .frame(maxWidth: .infinity)
        }
        .card()
    }

    private var feelCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Eyebrow("So fühlt sich 2027 an")
            FlowLayout(spacing: 16, lineSpacing: 2) {
                ForEach(Array(Defaults.feelings.enumerated()), id: \.offset) { item in
                    Text(item.element)
                        .font(.serif(26))
                        .italic()
                        .foregroundStyle(item.offset % 3 == 1 ? Theme.mut : Theme.ink)
                }
            }
        }
        .card()
    }

    private var letterCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Eyebrow("Brief von deinem Zukunfts-Ich")
                Spacer()
                Text("31.12.2027").font(.system(size: 12)).foregroundStyle(Theme.mut)
            }
            TextEditor(text: $store.data.letter)
                .font(.serif(19))
                .italic()
                .scrollContentBackground(.hidden)
                .frame(minHeight: 380)
                .padding(8)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color(hex: 0xFFFCF7)))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.line, lineWidth: 1))
            Text("Lies ihn, wenn die Motivation leise wird. Im Jahresritual schreibt Claude ihn mit dir neu – füg ihn dann hier ein.")
                .font(.system(size: 13))
                .foregroundStyle(Theme.mut)
        }
        .card()
    }
}

struct StatTile: View {
    let value: String
    let label: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(.serif(26, .medium))
            Text(label).font(.serif(16)).italic().foregroundStyle(Theme.mut)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Theme.line, lineWidth: 1))
    }
}

struct GoalCard: View {
    @EnvironmentObject var store: Store
    let index: Int

    var body: some View {
        let goal = store.data.goals[index]
        let p = store.progress(goal)
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 14) {
                Ring(progress: p, color: goal.area.color, lineWidth: 5, label: "\(Int((p * 100).rounded()))%", labelSize: 14)
                    .frame(width: 62, height: 62)
                VStack(alignment: .leading, spacing: 2) {
                    Eyebrow(goal.area.name)
                    TextField("Ziel", text: $store.data.goals[index].title, axis: .vertical)
                        .font(.serif(20, .medium))
                }
            }
            TextField("Warum", text: $store.data.goals[index].why, axis: .vertical)
                .font(.serif(18))
                .italic()
                .foregroundStyle(Theme.mut)
            ForEach(goal.kpis) { k in
                KPIRow(kpi: k, color: goal.area.color)
            }
            ForEach(["Q1", "Q2", "Q3", "Q4"], id: \.self) { q in
                let items = goal.milestones.filter { $0.quarter == q }
                if !items.isEmpty {
                    HStack(alignment: .top, spacing: 8) {
                        Text(q)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(Theme.mut)
                            .frame(width: 28, alignment: .leading)
                            .padding(.top, 12)
                        VStack(spacing: 0) {
                            ForEach(items) { m in
                                MilestoneRow(milestone: m)
                            }
                        }
                    }
                }
            }
            if !goal.note.isEmpty {
                Text(goal.note)
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.mut)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.gold.opacity(0.09)))
            }
        }
        .card()
        .overlay(alignment: .top) {
            Capsule().fill(goal.area.color).frame(height: 4).padding(.horizontal, 28)
        }
    }
}

struct KPIRow: View {
    @EnvironmentObject var store: Store
    let kpi: KPI
    let color: Color

    var body: some View {
        let value = store.kpiValue(kpi)
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(kpi.label).font(.system(size: 14))
                Spacer()
                if kpi.auto != nil {
                    Text("\(value.formatted()) / \(kpi.target.formatted())")
                        .font(.system(size: 14, weight: .medium))
                } else {
                    TextField("0", value: Binding(
                        get: { store.data.kpiValues[kpi.id] ?? 0 },
                        set: { store.data.kpiValues[kpi.id] = $0 }
                    ), format: .number)
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 120)
                    .field()
                }
            }
            ProgressBar(value: min(value / max(kpi.target, 1), 1), color: color)
        }
    }
}

struct MilestoneRow: View {
    @EnvironmentObject var store: Store
    let milestone: Milestone

    var body: some View {
        let on = store.data.milestonesDone.contains(milestone.id)
        Button {
            if on {
                _ = store.data.milestonesDone.remove(milestone.id)
            } else {
                _ = store.data.milestonesDone.insert(milestone.id)
                Haptic.success()
            }
        } label: {
            HStack(alignment: .top, spacing: 12) {
                CheckCircle(on: on)
                Text(milestone.text)
                    .strikethrough(on, color: Theme.mut)
                    .font(.system(size: 15))
                    .foregroundStyle(on ? Theme.mut : Theme.ink)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
