import Testing
@testable import Kioku

struct SchedulerConfigurationTests {
    @Test func createsValidConfiguration() throws {
        let configuration = try SchedulerConfiguration(desiredRetention: 0.85, maximumInterval: 1_000)

        #expect(configuration.desiredRetention == 0.85)
        #expect(configuration.maximumInterval == 1_000)
    }

    @Test func usesDefaultValues() throws {
        let configuration = try SchedulerConfiguration()

        #expect(configuration.desiredRetention == 0.90)
        #expect(configuration.maximumInterval == 36_500)
    }

    @Test func rejectsInvalidRetention() {
        #expect(throws: SchedulerConfigurationError.invalidDesiredRetention) {
            try SchedulerConfiguration(desiredRetention: 1, maximumInterval: 1_000)
        }

        #expect(throws: SchedulerConfigurationError.invalidDesiredRetention) {
            try SchedulerConfiguration(desiredRetention: 0, maximumInterval: 1_000)
        }
    }

    @Test func rejectsInvalidMaximumInterval() {
        #expect(throws: SchedulerConfigurationError.invalidMaximumInterval) {
            try SchedulerConfiguration(desiredRetention: 0.90, maximumInterval: 0)
        }
    }
}
