import SwiftUI
import PhotosUI
import UIKit

struct WallpaperItem: Identifiable {
    let id = UUID()
    let image: UIImage
    let url: URL
}

struct VisionView: View {
    @EnvironmentObject var store: Store
    @State private var boardID = "cover"
    @State private var pickerShown = false
    @State private var pickSlot: Int? = nil
    @State private var pickItems: [PhotosPickerItem] = []
    @State private var showMode = false
    @State private var wallpaper: WallpaperItem? = nil

    private var board: VisionBoard {
        Defaults.boards.first(where: { $0.id == boardID }) ?? Defaults.boards[0]
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                PageHeader(eyebrow: "2027 Masterplan · Vision", title: "Meine Vision Boards")
                Text("Das Fundament deiner Vision. Tippe auf einen Rahmen und füge ein Bild hinzu, das dir das Gefühl gibt, es schon geschafft zu haben.")
                    .font(.system(size: 15))
                    .foregroundStyle(Theme.mut)
                    .multilineTextAlignment(.center)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(Defaults.boards) { b in
                            Chip(title: b.chip, on: b.id == boardID) {
                                withAnimation(.easeInOut(duration: 0.25)) { boardID = b.id }
                            }
                        }
                    }
                    .padding(.horizontal, 2)
                    .padding(.vertical, 2)
                }
                collage
                HStack(spacing: 8) {
                    Button {
                        showMode = true
                    } label: {
                        Label("Vision-Modus", systemImage: "play.fill")
                    }
                    .buttonStyle(PillButtonStyle())
                    Button {
                        makeWallpaper()
                    } label: {
                        Label("Als Wallpaper", systemImage: "iphone")
                    }
                    .buttonStyle(PillButtonStyle(filled: false))
                }
                Button {
                    pickSlot = nil
                    pickerShown = true
                } label: {
                    Label("Mehrere Bilder auf einmal hinzufügen", systemImage: "photo.on.rectangle.angled")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Theme.gold)
                }
                .buttonStyle(.plain)
                identityCard
                tipsCard
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 32)
            .foregroundStyle(Theme.ink)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.bg.ignoresSafeArea())
        .photosPicker(isPresented: $pickerShown, selection: $pickItems, maxSelectionCount: pickSlot == nil ? 6 : 1, matching: .images)
        .onChange(of: pickItems) { _, items in
            load(items)
        }
        .fullScreenCover(isPresented: $showMode) {
            VisionMode(board: board).environmentObject(store)
        }
        .sheet(item: $wallpaper) { item in
            WallpaperSheet(item: item)
        }
    }

    // MARK: Collage

    private var collage: some View {
        GeometryReader { geo in
            ZStack(alignment: .topLeading) {
                ForEach(0..<Defaults.layout.count, id: \.self) { i in
                    let r = Defaults.layout[i]
                    let rect = CGRect(x: r[0] / 100 * geo.size.width,
                                      y: r[1] / 100 * geo.size.height,
                                      width: r[2] / 100 * geo.size.width,
                                      height: r[3] / 100 * geo.size.height).insetBy(dx: 3, dy: 3)
                    tile(i)
                        .frame(width: rect.width, height: rect.height)
                        .position(x: rect.midX, y: rect.midY)
                }
                titleBand
                    .frame(width: geo.size.width * 0.86)
                    .position(x: geo.size.width / 2, y: geo.size.height / 2)
            }
        }
        .aspectRatio(1179.0 / 2556.0, contentMode: .fit)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color(hex: 0xEDE3D7)))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: Color(hex: 0x50321E, alpha: 0.18), radius: 24, x: 0, y: 16)
        .frame(maxWidth: 420)
    }

    @ViewBuilder
    private func tile(_ i: Int) -> some View {
        if let img = store.image(board: board.id, slot: i) {
            Image(uiImage: img)
                .resizable()
                .scaledToFill()
                .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
                .clipped()
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .onTapGesture {
                    pickSlot = i
                    pickerShown = true
                }
                .contextMenu {
                    Button {
                        pickSlot = i
                        pickerShown = true
                    } label: {
                        Label("Bild ersetzen", systemImage: "photo")
                    }
                    Button(role: .destructive) {
                        store.removeImage(board: board.id, slot: i)
                    } label: {
                        Label("Entfernen", systemImage: "trash")
                    }
                }
                .accessibilityLabel("Vision-Bild: \(board.prompts[i])")
        } else {
            Button {
                pickSlot = i
                pickerShown = true
            } label: {
                VStack(spacing: 8) {
                    Image(systemName: "plus")
                        .font(.system(size: 15, weight: .medium))
                        .frame(width: 30, height: 30)
                        .background(Circle().fill(Color.white.opacity(0.6)))
                    Text(board.prompts[i])
                        .font(.serif(14))
                        .italic()
                        .multilineTextAlignment(.center)
                        .foregroundStyle(Color(hex: 0x6E5E52))
                }
                .padding(10)
                .padding(.top, 8)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(LinearGradient(colors: [board.color.opacity(0.55), board.color.opacity(0.2)],
                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Bild hinzufügen: \(board.prompts[i])")
        }
    }

    private var titleBand: some View {
        VStack(spacing: 6) {
            Text(board.title)
                .font(.serif(30, .medium))
                .italic()
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.6)
            Text(store.identity(for: board))
                .font(.system(size: 13))
                .foregroundStyle(Theme.mut)
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, 14)
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 6).fill(Color(hex: 0xFAF5EE, alpha: 0.8)))
        .allowsHitTesting(false)
    }

    // MARK: Karten

    private var identityCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Eyebrow("Dein Satz für dieses Board")
            TextField("Ich bin jemand, der …", text: Binding(
                get: { store.identity(for: board) },
                set: { store.data.identity[board.id] = $0 }
            ), axis: .vertical)
            .font(.serif(19))
            .italic()
            .field()
            Text("Er steht auf dem Board, im Vision-Modus und auf deinem Wallpaper.")
                .font(.system(size: 13))
                .foregroundStyle(Theme.mut)
        }
        .card()
    }

    private var tipsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Eyebrow("So wählst du deine Bilder")
            ForEach(Array(Defaults.tips.enumerated()), id: \.offset) { item in
                HStack(alignment: .top, spacing: 10) {
                    Text("\(item.offset + 1).")
                        .font(.serif(17, .medium))
                        .foregroundStyle(Theme.gold)
                    (Text(item.element.0 + ": ").bold() + Text(item.element.1))
                        .font(.system(size: 15))
                }
            }
        }
        .card()
    }

    // MARK: Aktionen

    private func load(_ items: [PhotosPickerItem]) {
        guard !items.isEmpty else { return }
        let slot = pickSlot
        let target = boardID
        Task {
            var datas: [Data] = []
            for item in items {
                if let data = try? await item.loadTransferable(type: Data.self) {
                    datas.append(data)
                }
            }
            await MainActor.run {
                store.addImages(datas, board: target, slot: slot)
                pickItems = []
                pickSlot = nil
                Haptic.success()
            }
        }
    }

    private func makeWallpaper() {
        let image = store.wallpaper(for: board)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("Vision-Board-\(board.id).png")
        if let png = image.pngData() {
            try? png.write(to: url, options: .atomic)
        }
        wallpaper = WallpaperItem(image: image, url: url)
    }
}

// MARK: - Wallpaper teilen

struct WallpaperSheet: View {
    let item: WallpaperItem
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                Image(uiImage: item.image)
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .shadow(color: Color.black.opacity(0.15), radius: 14, x: 0, y: 8)
                    .padding(.horizontal, 48)
                Text("Tippe auf „Teilen“ und dann auf „Bild sichern“. In den iPhone-Einstellungen unter „Hintergrundbild“ kannst du es dann als Sperrbildschirm wählen.")
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.mut)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
                ShareLink(item: item.url, preview: SharePreview("Vision Board", image: Image(uiImage: item.image))) {
                    Label("Teilen", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(PillButtonStyle())
            }
            .padding(.vertical, 20)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("Wallpaper")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Vision-Modus

struct VisionMode: View {
    let board: VisionBoard
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var index = 0
    @State private var zoomed = false
    private let timer = Timer.publish(every: 5, on: .main, in: .common).autoconnect()

    private var images: [UIImage] {
        (0..<Defaults.layout.count).compactMap { store.image(board: board.id, slot: $0) }
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if images.isEmpty {
                VStack(spacing: 12) {
                    Text(board.title).font(.serif(40)).italic()
                    Text("Füge Bilder zu diesem Board hinzu, damit der Vision-Modus lebendig wird.")
                        .font(.system(size: 15))
                        .multilineTextAlignment(.center)
                        .opacity(0.7)
                        .padding(.horizontal, 40)
                }
                .foregroundStyle(Color.white)
            } else {
                GeometryReader { geo in
                    Image(uiImage: images[index % images.count])
                        .resizable()
                        .scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.height)
                        .scaleEffect(zoomed ? 1.12 : 1.0)
                        .clipped()
                        .id(index)
                        .transition(.opacity)
                }
                .ignoresSafeArea()
            }
            LinearGradient(colors: [Color.clear, Color.black.opacity(0.6)], startPoint: .center, endPoint: .bottom)
                .ignoresSafeArea()
                .allowsHitTesting(false)
            VStack(spacing: 10) {
                Spacer()
                Text(store.identity(for: board))
                    .font(.serif(30))
                    .italic()
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 28)
                Text("Tippe, um zu schließen")
                    .font(.system(size: 13))
                    .opacity(0.6)
                    .padding(.bottom, 24)
            }
            .foregroundStyle(Color.white)
            .allowsHitTesting(false)
        }
        .contentShape(Rectangle())
        .onTapGesture { dismiss() }
        .onAppear {
            withAnimation(.linear(duration: 5)) { zoomed = true }
        }
        .onReceive(timer) { _ in
            guard images.count > 1 else { return }
            zoomed = false
            withAnimation(.easeInOut(duration: 1.2)) { index += 1 }
            withAnimation(.linear(duration: 5)) { zoomed = true }
        }
        .statusBarHidden()
    }
}
