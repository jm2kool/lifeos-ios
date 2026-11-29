import SwiftUI

/// The full player: the cover always fills the whole screen (never a letterboxed square), with the
/// controls on glass tinted by the artwork. Pull down to shrink back into the mini player: that's the system's
/// own interactive zoom dismissal, so it tracks your finger smoothly.
struct FullPlayerView: View {
    @Environment(PlaybackCoordinator.self) private var player
    @Environment(LibraryService.self) private var library
    @Environment(\.dismiss) private var dismiss
    @State private var art = PlayerArtwork()
    @State private var sheet: PlayerSheet?
    @AppStorage("playerVinyl") private var vinyl = false
    @State private var showLyrics = false
    @State private var subject = PlayerSubject()
    @AppStorage(PlayerLyricsStyle.key) private var playerLyrics = PlayerLyricsStyle.behind.rawValue
    /// The lyric video over covers whose subject is too big for words behind it (the toggle in the bottom row).
    @AppStorage("playerLyricVideo") private var lyricVideoOn = true
    @Namespace private var lyricsZoom

    enum PlayerSheet: String, Identifiable { case queue, lyrics, songPassport, share, equalizer; var id: String { rawValue } }

    var body: some View {
        ZStack {
            background
            if bigLyrics == .video { lyricVideo.transition(.opacity) }
            if vinyl { vinylBackdrop.transition(.opacity) }
            VStack(spacing: 0) {
                topBar
                Spacer(minLength: 12)
                if vinyl, let item = player.current {
                    PlayerVinyl(item: item)
                        .frame(maxWidth: 440)
                        .frame(maxWidth: .infinity)
                        .transition(.scale(scale: 0.7).combined(with: .opacity))
                    Spacer(minLength: 12)
                }
                if let item = player.current { bottom(item) }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 8)
        }
        .background(Color.black)
        .keepsScreenAwake()
        .task(id: player.current.map { CoverArt.key(for: $0) }) { await art.load(player.current) }
        .task(id: "\(art.key ?? "")-\(playerLyrics)-\(LyricsEdits.shared.revision)") {
            guard playerLyrics == PlayerLyricsStyle.behind.rawValue else { return }
            await subject.load(player.current, image: art.image)
        }
        .task { await Demo.playerOpened(open: { if $0 == .lyrics { showLyrics = true } else { sheet = $0 } }, record: { withAnimation(.liner) { vinyl = true } }) }
        // The lyrics grow out of the line on the player into the whole screen.
        .fullScreenCover(isPresented: $showLyrics) {
            LyricsView().navigationTransition(.zoom(sourceID: "lyrics", in: lyricsZoom))
        }
        .sheet(item: $sheet) { which in
            switch which {
            case .queue: QueueSheet().presentationDetents([.medium, .large])
            case .lyrics: EmptyView()
            case .songPassport: PlayerExtras.songPassport(for: player.current)
            case .share: if let item = player.current { ShareCardSheet(content: .nowPlaying(item)) }
            case .equalizer: EqualizerView().presentationDetents([.medium, .large])
            }
        }
    }

    private var background: some View {
        ZStack {
            art.look.dominant.opacity(0.6)
            PlayerExtras.background(item: player.current, image: art.image, look: art.look, behind: behindLayer)
                .id(art.key)
                .transition(.opacity)
            LinearGradient(stops: [
                .init(color: .black.opacity(0.35), location: 0),
                .init(color: .clear, location: 0.18),
                .init(color: .clear, location: 0.42),
                .init(color: art.look.secondary.mix(with: .black, by: 0.55).opacity(0.85), location: 0.66),
                .init(color: .black.opacity(0.96), location: 1),
            ], startPoint: .top, endPoint: .bottom)
            .allowsHitTesting(false)
        }
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 0.6), value: art.key)
    }

    /// Big lyrics on the cover, in place of the small lines above the title (when that's chosen in Settings and the
    /// song has synced lyrics): behind the person on the cover when there's room above them, otherwise the lyric
    /// video over the cover, unless it's switched off with the toggle in the bottom row.
    private var bigLyrics: PlayerBigLyrics? {
        guard playerLyrics == PlayerLyricsStyle.behind.rawValue, !vinyl, let item = player.current,
              subject.hasLyrics(for: CoverArt.key(for: item)) else { return nil }
        if subject.fits(for: CoverArt.key(for: item)), PlayerExtras.showsStillCover(item) { return .behind }
        return lyricVideoOn ? .video : nil
    }

    private var behindOn: Bool { bigLyrics == .behind }

    /// Whether this song would get the lyric video, so the toggle for it shows.
    private var lyricVideoApplies: Bool {
        guard playerLyrics == PlayerLyricsStyle.behind.rawValue, !vinyl, let item = player.current,
              subject.hasLyrics(for: CoverArt.key(for: item)) else { return false }
        return !(subject.fits(for: CoverArt.key(for: item)) && PlayerExtras.showsStillCover(item))
    }

    /// The moving lyric video over the top of the cover, clear of the title and controls, on a soft shade so the
    /// words read over any cover.
    private var lyricVideo: some View {
        GeometryReader { geo in
            if let item = player.current, let lyrics = subject.lyrics {
                ZStack(alignment: .top) {
                    LinearGradient(colors: [.black.opacity(0.5), .black.opacity(0.3), .clear], startPoint: .top, endPoint: .bottom)
                        .frame(height: geo.size.height * 0.68)
                    LyricVideoStage(lyrics: lyrics, colours: subject.colours, face: LookStore.shared.face(for: item, snapshot: library.snapshot),
                                    clock: { player.currentTime + 0.1 + LyricsNudge.offset(item.id) })
                        .frame(height: geo.size.height * 0.58)
                        .padding(.top, 70)
                }
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    private var behindLayer: LivingCoverView.Behind? {
        guard behindOn, let item = player.current, let cutout = subject.cutout, let lyrics = subject.lyrics else { return nil }
        let layer = SubjectLyric(lyrics: lyrics, lit: subject.lit, face: LookStore.shared.face(for: item, snapshot: library.snapshot),
                                 imageSize: cutout.size, focus: art.look.focus, subjectTop: subject.top, maxBottom: 0.5, scale: 0.85,
                                 clock: { player.currentTime + 0.1 + LyricsNudge.offset(item.id) }, open: { showLyrics = true })
        return LivingCoverView.Behind(cutout: cutout, top: subject.top, colours: DropFill.colours(subject.colours), layer: AnyView(layer))
    }

    /// Behind the record: the cover blurred right down, so the record stands out on its own.
    private var vinylBackdrop: some View {
        ZStack {
            Color.black
            if let image = art.image { FillImage(image: image).blur(radius: 60).opacity(0.55).scaleEffect(1.3) }
            LinearGradient(colors: [.black.opacity(0.3), .black.opacity(0.85)], startPoint: .top, endPoint: .bottom)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    /// The album's name above the player, left out for a song on its own.
    private var albumLine: String {
        guard let item = player.current else { return "" }
        if let song = item.song { return library.snapshot.albumOf(song)?.title ?? "" }
        return item.albumTitle
    }

    private var topBar: some View {
        HStack {
            GlassCircleButton(systemImage: "chevron.down", label: "Close player", size: 42) { dismiss() }
            Spacer()
            VStack(spacing: 6) {
                Text(albumLine).linerLabel(size: 10).lineLimit(1)
                SleepBadge()
            }
            .padding(.horizontal, 8)
            .animation(.liner, value: SleepTimer.shared.isOn)
            Spacer()
            // Always in reach: flips between the full cover and the spinning record.
            GlassCircleButton(systemImage: vinyl ? "photo" : "record.circle", label: vinyl ? "Show the cover" : "Show as a record", size: 42) {
                withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) { vinyl.toggle() }
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            }
            .padding(.trailing, 6)
            PlayerExtras.moreMenu(item: player.current, dismiss: { dismiss() }, share: { sheet = .share }, lyrics: { showLyrics = true },
                                   equalizer: { sheet = .equalizer })
        }
        .padding(.top, 8)
    }

    private func bottom(_ item: QueueItem) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            if bigLyrics == nil {
                NowPlayingLyrics(item: item) { showLyrics = true }
                    .matchedTransitionSource(id: "lyrics", in: lyricsZoom)
                    .transition(.opacity)
            }
            HStack(alignment: .bottom, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(item.title).albumFace(32, fallback: .serif(32)).lineLimit(2).minimumScaleFactor(0.7)
                        .environment(\.albumFace, LookStore.shared.face(for: item, snapshot: library.snapshot))
                    Text(item.artist).linerLabel(size: 12).foregroundStyle(.white.opacity(0.75))
                }
                .id(item.id)
                .transition(.opacity.combined(with: .move(edge: .bottom)))
                Spacer()
                GlassEffectContainer(spacing: 10) {
                    HStack(spacing: 10) {
                        GlassCircleButton(systemImage: "text.book.closed", label: "Song Passport", size: 44) { sheet = .songPassport }
                        PlayerExtras.heartButton(for: item)
                    }
                }
            }
            .animation(.liner, value: item.id)
            .animation(.liner, value: bigLyrics)
            Scrubber()
            TransportControls(tint: art.look.dominant).frame(maxWidth: .infinity)
            HStack(spacing: 14) {
                Image(systemName: "speaker.fill").font(.caption).foregroundStyle(Palette.secondary)
                VolumeSlider().frame(height: 34)
                RoutePicker().frame(width: 30, height: 30)
                if lyricVideoApplies {
                    Button {
                        withAnimation(.liner) { lyricVideoOn.toggle() }
                        player.notice = lyricVideoOn ? "Lyric video on the cover" : "Lyric video off"
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    } label: {
                        Image(systemName: "sparkles").foregroundStyle(lyricVideoOn ? Color.white : Palette.secondary)
                    }
                    .accessibilityLabel("Lyric video on the cover")
                    .accessibilityValue(lyricVideoOn ? "On" : "Off")
                }
                Button { showLyrics = true } label: { Image(systemName: "quote.bubble") }.accessibilityLabel("Lyrics")
                Button { sheet = .queue } label: { Image(systemName: "list.bullet") }.accessibilityLabel("Queue")
            }
            .font(.system(size: 18))
            .buttonStyle(.plain)
        }
    }
}

#Preview {
    FullPlayerView()
        .environment(PlaybackCoordinator(library: PreviewData.library))
        .environment(PreviewData.library).environment(PreviewData.player).environment(PreviewData.passports).modelContainer(Store.shared.container)
        .preferredColorScheme(.dark)
}
