import Foundation
import CoreMotion
import Combine

@MainActor
final class PedometerService: ObservableObject {
    @Published var currentSteps: Int = 0
    @Published var isAvailable: Bool = CMPedometer.isStepCountingAvailable()
    @Published var lastError: String?

    private let pedometer = CMPedometer()
    private var startDate: Date?

    func start() {
        guard CMPedometer.isStepCountingAvailable() else {
            isAvailable = false
            return
        }
        let start = Date()
        startDate = start
        currentSteps = 0
        pedometer.startUpdates(from: start) { [weak self] data, error in
            DispatchQueue.main.async {
                if let error {
                    self?.lastError = error.localizedDescription
                    return
                }
                if let data {
                    self?.currentSteps = data.numberOfSteps.intValue
                }
            }
        }
    }

    func stop() {
        pedometer.stopUpdates()
        startDate = nil
    }
}
