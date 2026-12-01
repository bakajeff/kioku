nonisolated struct SchedulerConfiguration: Equatable, Sendable {
    var desiredRetention: Double
    var maximumInterval: Int

    init(desiredRetention: Double = 0.90, maximumInterval: Int = 36_500) throws {
        guard desiredRetention > 0, desiredRetention < 1 else {
            throw SchedulerConfigurationError.invalidDesiredRetention
        }
        guard maximumInterval > 0 else {
            throw SchedulerConfigurationError.invalidMaximumInterval
        }

        self.desiredRetention = desiredRetention
        self.maximumInterval = maximumInterval
    }
}
