import SwiftUI

/// The three looks for full-screen lyrics.
enum LyricsStyle: String, CaseIterable, Identifiable {
    case singAlong, video, behind
    var id: String { rawValue }
    var label: String {
        switch self { case .singAlong: "Sing-along"; case .video: "Lyric video"; case .behind: "Behind the cover" }
    }
    var symbol: String {
        switch self { case .singAlong: "text.alignleft"; case .video: "play.rectangle"; case .behind: "person.and.background.dotted" }
    }
}

/// Full-screen lyrics (SPEC §6.6): the whole screen becomes the song. Every word fills with light as it's sung,
/// over the cover's colours in motion (Sing-along), or one huge line at a time over the cover (Lyric video), or
/// big lowercase letters resting on the head of the person on the cover (Behind the cover). The controls fade away after a few seconds;
/// touch to bring them back. Tap a line to jump there; hold it to save or share it. Lines are in the album's font
/// when you chose one for it.
struct LyricsView: View {
    @Environment(PlaybackCoordinator.self) var player
    @Environment(LibraryService.self) var library
    @Environment(\.dismiss) var dismiss
    @AppStorage("lyricsStyle") var styleRaw = LyricsStyle.singAlong.rawValue
    @State var lyrics: Lyrics?
    @State var loading = true
    @State var art = PlayerArtwork()
    @State var colours = AlbumColours.black
    @State var cutout: UIImage?
    @State var saved: String?
    @State var sharing: ShareContent?
    /// Choosing lines to share, and the lines chosen (always one unbroken run).
    @State var selecting = false
    @State var picked: ClosedRange<Int>?
    @State var controls = true
    @State var lastTouch = Date.now
    @State var nudge = 0.0
    @State var listening = false
    @State var editing = false
    /// Emoji and little animations for what the lines say (`LyricCue`), in every look; off in the lyrics' •••.
    @AppStorage("lyricGraphics") var graphics = true
    @State var cueStore = LyricCueStore()

    /// Story cards hold a few lines, like Apple Music's.
    static let maxLines = 6, maxCharacters = 220

    var style: LyricsStyle {
        let s = LyricsStyle(rawValue: styleRaw) ?? .singAlong
        return s == .behind && cutout == nil && art.image != nil && !loading ? .singAlong : s
    }

    /// Where the song is, for the words: a touch ahead to make up for the screen, plus your nudge.
    func now() -> Double { player.currentTime + 0.1 + nudge }

    /// The album's font, if you chose one for it.
    var face: AlbumFace? { player.current.flatMap { LookStore.shared.face(for: $0, snapshot: library.snapshot) } }

    /// Lyric type: the album's font when it has one (always bold enough to sing along to), LINER.'s otherwise.
    func lyricFont(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
        face?.font(size, weight: weight) ?? .system(size: size, weight: weight)
    }

    var body: some View {
        ZStack {
            backdrop
            if graphics, !loading, !selecting, let lyrics, lyrics.isSynced {
                LyricGraphicsLayer(lyrics: lyrics, cues: cueStore.cues, clock: now).transition(.opacity)
            }
            content
            chrome.opacity(controls || selecting ? 1 : 0).allowsHitTesting(controls || selecting)
        }
        .contentShape(Rectangle())
        .onTapGesture { touch() }
        .statusBarHidden(!controls)
        .persistentSystemOverlays(controls ? .automatic : .hidden)
        .task(id: "\(player.current?.id ?? "")-\(LyricsEdits.shared.revision)") { await load() }
        .task(id: "\(player.current?.id ?? "")-\(lyrics?.lines.count ?? -1)-\(graphics)") {
            if graphics { await cueStore.load(player.current, lyrics) }
        }
        .task(id: styleRaw) {
            guard styleRaw == LyricsStyle.behind.rawValue, cutout == nil, let img = art.image, let item = player.current else { return }
            cutout = await SubjectMask.cutout(img, key: CoverArt.key(for: item))
            if cutout == nil { flash("This cover has no clear subject, so it stays in Sing-along") }
        }
        .task(id: lastTouch) {
            try? await Task.sleep(for: .seconds(3.5))
            guard !Task.isCancelled, player.isPlaying, !selecting, lyrics?.isSynced == true else { return }
            withAnimation(.easeInOut(duration: 0.6)) { controls = false }
        }
        .safeAreaInset(edge: .bottom) { if selecting { shareBar.transition(.move(edge: .bottom).combined(with: .opacity)) } }
        .animation(.liner, value: selecting)
        .animation(.easeInOut(duration: 0.5), value: style)
        .sheet(isPresented: $editing) {
            if let item = player.current { LyricsEditor(item: item, original: lyrics) }
        }
        .sheet(isPresented: Binding(get: { sharing != nil }, set: { if !$0 { sharing = nil } })) {
            if let sharing { ShareCardSheet(content: sharing) }
        }
        .overlay(alignment: .bottom) {
            if let saved {
                Text(saved).font(.footnote).padding(12).glassEffect(.regular, in: Capsule()).padding(.bottom, 120)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .task { try? await Task.sleep(for: .seconds(2.4)); withAnimation { self.saved = nil } }
            }
        }
        .preferredColorScheme(.dark)
    }

    func touch() {
        lastTouch = .now
        if !controls { withAnimation(.easeInOut(duration: 0.3)) { controls = true } }
    }

    private func load() async {
        loading = true
        lyrics = nil
        cutout = nil
        guard let item = player.current else { loading = false; return }
        nudge = LyricsNudge.offset(item.id)
        await art.load(item)
        if let img = art.image {
            let key = CoverArt.key(for: item)
            let found = await AlbumPalette.colours(for: img, key: key)
            withAnimation(.easeInOut(duration: 0.8)) { colours = found }
            if LyricsStyle(rawValue: styleRaw) == .behind { cutout = await SubjectMask.cutout(img, key: key) }
        }
        lyrics = await LyricsStore.lyrics(for: item)
        withAnimation(.liner) { loading = false }
    }

    // MARK: Background

    @ViewBuilder private var backdrop: some View {
        switch style {
        case .singAlong:
            LyricsBackdrop(colours: colours, playing: player.isPlaying)
        case .video:
            // Dark glass: the cover far behind, blurred and moving slowly, so words read wherever they land.
            ZStack {
                Color.black
                if let img = art.image {
                    TimelineView(.animation(minimumInterval: 1 / 30)) { ctx in
                        let t = ctx.date.timeIntervalSinceReferenceDate
                        FocusedFillImage(image: img, focus: art.look.focus)
                            .scaleEffect(1.25 + 0.08 * sin(t / 9))
                            .offset(x: 18 * sin(t / 13), y: 14 * cos(t / 11))
                            .blur(radius: 26)
                            .opacity(0.55)
                    }
                }
                RadialGradient(colors: [colours.accent.opacity(0.18), .clear], center: .center, startRadius: 0, endRadius: 420)
                Color.black.opacity(0.35)
            }
            .ignoresSafeArea()
        case .behind:
            ZStack {
                colours.background
                if let img = art.image {
                    DroppedCover(image: img, focus: art.look.focus,
                                 top: player.current.flatMap { SubjectMask.top(for: CoverArt.key(for: $0)) } ?? 0.3, fill: true,
                                 colours: DropFill.colours(colours))
                }
                colours.background.opacity(0.25)
            }
            .ignoresSafeArea()
        }
    }

    // MARK: Lyrics

    @ViewBuilder private var content: some View {
        if loading {
            ProgressView().tint(.white)
        } else if let lyrics, lyrics.isSynced, !selecting {
            switch style {
            case .singAlong: singAlong(lyrics)
            case .video: LyricVideoStage(lyrics: lyrics, colours: colours, face: face, interactive: true, clock: now)
            case .behind: BehindCoverStage(lyrics: lyrics, colours: colours, face: face, cutout: cutout,
                                         subjectTop: player.current.flatMap { SubjectMask.top(for: CoverArt.key(for: $0)) }, focus: art.look.focus, clock: now)
            }
        } else if selecting {
            pickList
        } else if let plain = lyrics?.plain {
            ScrollView {
                Text(plain).font(lyricFont(26)).textCase(face?.textCase).lineSpacing(8).padding(24).padding(.top, 90)
                    .frame(maxWidth: .infinity, alignment: .leading).textSelection(.enabled)
            }
        } else {
            EmptyStateView(symbol: "quote.bubble", title: "No lyrics found",
                           message: player.current?.isLibrary == false ? "Add an .lrc file to this mixtape track in its editor." : "LRCLIB doesn't have this song yet.")
        }
    }

    // MARK: Controls

    private var chrome: some View {
        VStack(spacing: 0) {
            header
            Spacer()
            if !selecting {
                VStack(spacing: 14) {
                    Scrubber()
                    TransportControls(tint: colours.accent)
                }
                .padding(.horizontal, 18).padding(.vertical, 14)
                .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 30, style: .continuous))
                .padding(.horizontal, 12).padding(.bottom, 4)
            }
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            if let item = player.current {
                QueueItemArtwork(item: item, cornerRadius: 8).frame(width: 44, height: 44)
                VStack(alignment: .leading, spacing: 3) {
                    Text(item.title).font(lyricFont(16)).lineLimit(1)
                    HStack(spacing: 6) {
                        Text(item.artist).font(.system(size: 13)).foregroundStyle(.white.opacity(0.7)).lineLimit(1)
                        if let lyrics, lyrics.isSynced { badge(lyrics.timing) }
                    }
                }
            }
            Spacer()
            if selecting {
                Button("Cancel") { stopSelecting() }.font(.system(size: 15, weight: .semibold)).buttonStyle(.plain)
            } else {
                LyricsMenu(view: self)
                GlassCircleButton(systemImage: "xmark", label: "Close lyrics", size: 40) { dismiss() }
            }
        }
        .padding(.horizontal, 18).padding(.top, 10)
    }

    private func badge(_ timing: Lyrics.Timing) -> some View {
        Text(timing == .word ? "WORD-TIMED" : "ESTIMATED")
            .font(.system(size: 8.5, weight: .bold)).tracking(1.2)
            .padding(.horizontal, 6).padding(.vertical, 2.5)
            .background(.white.opacity(timing == .word ? 0.28 : 0.14), in: Capsule())
            .accessibilityLabel(timing == .word ? "Word-timed lyrics" : "Word timings estimated")
    }

    func flash(_ text: String) { withAnimation { saved = text } }
}

#Preview {
    LyricsView()
        .environment(PreviewData.player).environment(PreviewData.library).modelContainer(Store.shared.container)
}
