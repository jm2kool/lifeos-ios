import CoreMotion

/// How the phone is being held, so the sub can hang the way it would. Only listens while there's something to see.
final class Tilt {
    private let motion = CMMotionManager()

    func listen(_ yes: Bool) {
        guard motion.isDeviceMotionAvailable, yes != motion.isDeviceMotionActive else { return }
        motion.deviceMotionUpdateInterval = 1 / 30
        if yes { motion.startDeviceMotionUpdates() } else { motion.stopDeviceMotionUpdates() }
    }

    /// -1 is tipped all the way left, 1 all the way right.
    var lean: Double { motion.isDeviceMotionActive ? max(-1, min(1, (motion.deviceMotion?.gravity.x ?? 0) * 1.4)) : 0 }
}
