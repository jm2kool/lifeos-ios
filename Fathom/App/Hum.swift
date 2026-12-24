import AVFoundation

/// Plays the sea. It's made up as it goes along by `Drone`, so there's no recording in the app. It's an ambient sound to
/// the phone: it goes under your music, keeps quiet when the silent switch is on, and stops when you leave the app.
///
/// Starting an audio engine can take a moment, so everything about it happens on `queue`, never on the main thread.
final class Hum: @unchecked Sendable {
    static let shared = Hum()
    static let key = "oceanSound"
    static var wanted: Bool { UserDefaults.standard.bool(forKey: key) }

    /// What the sound itself holds on to. Plain memory that's never given back, so the audio thread can't be left without it.
    private struct Wire: @unchecked Sendable {
        let drone: UnsafeMutablePointer<Drone>
        let wish: UnsafeMutablePointer<Drone.Wish>
    }
    private let wire: Wire

    /// Only touched by the app's side, on the main thread.
    @MainActor private var asked = false

    // Only touched on `queue`.
    private let queue = DispatchQueue(label: "com.jm2kool.fathom.hum", qos: .userInitiated)
    private var engine: AVAudioEngine?
    private var on = false
    private var stopping: DispatchWorkItem?

    private init() {
        let drone = UnsafeMutablePointer<Drone>.allocate(capacity: 1), wish = UnsafeMutablePointer<Drone.Wish>.allocate(capacity: 1)
        drone.initialize(to: Drone())
        wish.initialize(to: Drone.Wish())
        wire = Wire(drone: drone, wish: wish)
        listen()
    }

    /// Says how the sea should sound now. Cheap enough to call whenever the depth changes.
    @MainActor func play(_ yes: Bool, depth: Double) {
        // The sound eases towards this by itself, over about a second.
        let w = Drone.wish(depth: depth)
        wire.wish.pointee.cutoff = w.cutoff
        wire.wish.pointee.loud = yes ? w.loud : 0
        guard yes != asked else { return }
        asked = yes
        queue.async { [self] in
            on = yes
            stopping?.cancel()
            stopping = nil
            if yes { return start() }
            guard engine != nil else { return }
            // Once it has died away there's nothing left to run.
            let stop = DispatchWorkItem { [weak self] in self?.stop() }
            stopping = stop
            queue.asyncAfter(deadline: .now() + 2, execute: stop)
        }
    }

    // MARK: On the queue

    private func start() {
        guard on else { return }
        if let engine, engine.isRunning { return }
        // Always a new one: after a change of headphones or a phone call, the old one's connections can't be trusted.
        engine?.stop()
        engine = nil
        do {
            let session = AVAudioSession.sharedInstance()
            // Ambient sound mixes with music by itself.
            try session.setCategory(.ambient, mode: .default)
            try session.setActive(true)
            guard let format = AVAudioFormat(standardFormatWithSampleRate: Drone.rate, channels: 2) else { return }
            let e = AVAudioEngine(), sea = Self.source(wire, format)
            e.attach(sea)
            e.connect(sea, to: e.mainMixerNode, format: format)
            e.prepare()
            try e.start()
            engine = e
        } catch {
            // No sound this time. It tries again next time the app opens.
            engine = nil
        }
    }

    private func stop() {
        stopping = nil
        guard !on else { return }
        engine?.stop()
        engine = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    /// Made away from any actor, because it's the audio thread that calls it.
    private static func source(_ wire: Wire, _ format: AVAudioFormat) -> AVAudioSourceNode {
        AVAudioSourceNode(format: format) { _, _, count, list in
            let out = UnsafeMutableAudioBufferListPointer(list)
            guard out.count > 1, let l = out[0].mData, let r = out[1].mData else { return noErr }
            wire.drone.pointee.fill(l.assumingMemoryBound(to: Float.self), r.assumingMemoryBound(to: Float.self), Int(count), wire.wish.pointee)
            return noErr
        }
    }

    // MARK: Things that get in the way

    private func listen() {
        let centre = NotificationCenter.default
        // A call, an alarm or Siri. The phone stops the sound; when it's over it can come back.
        _ = centre.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: nil) { [weak self] n in
            let kind = (n.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt).flatMap { AVAudioSession.InterruptionType(rawValue: $0) }
            if kind == .ended { self?.again() }
        }
        // Different headphones, or a different sample rate. The engine has stopped itself.
        _ = centre.addObserver(forName: .AVAudioEngineConfigurationChange, object: nil, queue: nil) { [weak self] _ in self?.again() }
        // Headphones pulled out: it shouldn't suddenly come from the speaker in a quiet room. It's back next time you open the app.
        _ = centre.addObserver(forName: AVAudioSession.routeChangeNotification, object: nil, queue: nil) { [weak self] n in
            let why = (n.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt).flatMap { AVAudioSession.RouteChangeReason(rawValue: $0) }
            if why == .oldDeviceUnavailable { self?.hush() }
        }
        // The phone's whole sound system started over.
        _ = centre.addObserver(forName: AVAudioSession.mediaServicesWereResetNotification, object: nil, queue: nil) { [weak self] _ in
            self?.queue.async { [weak self] in
                self?.engine = nil
                self?.start()
            }
        }
    }

    private func again() { queue.async { [weak self] in self?.start() } }

    private func hush() {
        queue.async { [weak self] in
            self?.on = false
            self?.stop()
        }
    }
}
