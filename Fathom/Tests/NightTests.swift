@testable import FathomCore
import XCTest

final class NightTests: XCTestCase {
    func testLightFollowsTheClock() {
        XCTAssertEqual(Daylight.at(hour: 13), .day)
        let night = Daylight.at(hour: 1.5), dawn = Daylight.at(hour: 6.5), dusk = Daylight.at(hour: 18.5)
        XCTAssertEqual(night.sun, 0, accuracy: 0.001)
        XCTAssertEqual(night.moon, 1, accuracy: 0.001)
        XCTAssertEqual(night.glow, 1, accuracy: 0.001)
        XCTAssertGreaterThan(night.glow, Daylight.at(hour: 21).glow)
        XCTAssertGreaterThan(dawn.dawn, 0.8)
        XCTAssertEqual(dawn.dusk, 0)
        XCTAssertGreaterThan(dusk.dusk, 0.8)
        XCTAssertEqual(dusk.dawn, 0)
    }

    func testLightNeverJumps() {
        for m in 0...1440 {
            let a = Daylight.at(hour: Double(m) / 60), b = Daylight.at(hour: Double(m + 1) / 60)
            for p in [\Daylight.sun, \.dawn, \.dusk, \.moon, \.glow] {
                XCTAssertEqual(a[keyPath: p], b[keyPath: p], accuracy: 0.02)
                XCTAssertTrue((0...1).contains(a[keyPath: p]))
            }
        }
    }

    private func level(_ depth: Double, off: Bool = false) -> (rms: Double, peak: Float, sharp: Double) {
        var d = Drone(), n = Int(Drone.rate) * 6
        defer { d.free() }
        let l = UnsafeMutablePointer<Float>.allocate(capacity: n), r = UnsafeMutablePointer<Float>.allocate(capacity: n)
        defer { l.deallocate(); r.deallocate() }
        d.fill(l, r, n, Drone.wish(depth: depth))
        if off { d.fill(l, r, n / 2, Drone.Wish()); n /= 2 }
        var sum = 0.0, peak: Float = 0, step = 0.0
        for i in (n / 2)..<n {
            sum += Double(l[i] * l[i])
            step += Double((l[i] - l[i - 1]) * (l[i] - l[i - 1]))
            peak = max(peak, abs(l[i]), abs(r[i]))
        }
        return ((sum / Double(n - n / 2)).squareRoot(), peak, (step / sum).squareRoot())
    }

    func testDeeperIsDarkerAndQuieter() {
        let zones = [0.0, 600, 2_500, 5_000, 8_000].map { level($0) }
        for (a, b) in zip(zones, zones.dropFirst()) {
            XCTAssertGreaterThan(a.rms, b.rms)
            XCTAssertGreaterThan(a.sharp, b.sharp)
        }
        XCTAssertLessThan(zones[0].peak, 0.5)
        XCTAssertGreaterThan(zones[0].rms, 0.02)
        XCTAssertGreaterThan(zones[4].rms, 0.005)
        print(zones)
        XCTAssertLessThan(level(0, off: true).rms, 0.0005)
    }

    private func guest(_ n: UInt8) -> World.Guest {
        let id = UUID(uuid: (n, 2, 3, n, 5, 6, 7, 8, 9, 1, 2, 3, 4, 5, 6, 7))
        return .init(id: id, look: StrayLook(id: id, stage: 3, color: "#5CC8FF"))
    }

    func testAStrayBecomesAPetWithoutVanishing() {
        let w = World(), g = guest(1)
        w.mode = .arrived
        w.invite([g])
        w.keep([g])
        XCTAssertTrue(w.pets.isEmpty, "Still beside you on the landing, so there's only one of it")
        w.settle()
        let at = w.strays[0].at
        w.mode = .drifting
        w.invite([])
        w.keep([g])
        XCTAssertTrue(w.strays.isEmpty)
        XCTAssertEqual(w.pets.map(\.guest.id), [g.id])
        XCTAssertEqual(w.pets[0].at, at)
        XCTAssertEqual(w.pets[0].here, 1)
    }

    func testOnlyThreeTagAlongAndTheyKeepClear() {
        let w = World()
        w.words = 330
        w.keep((1...5).map { guest($0) })
        XCTAssertEqual(w.pets.count, 3)
        w.settle()
        for p in w.pets {
            XCTAssertGreaterThan(p.at.y - p.radius, 330)
            XCTAssertLessThan(p.at.y, w.size.y * 0.8)
            XCTAssertGreaterThan((p.at - w.sub).length, 56 + p.radius)
            XCTAssertEqual(w.hit(p.at), .pet(p.guest.id))
        }
        w.mode = .reading
        w.settle()
        XCTAssertTrue(w.pets.allSatisfy { $0.at.y < 0 })
        w.keep([])
        w.settle()
        XCTAssertTrue(w.pets.isEmpty)
    }
}
