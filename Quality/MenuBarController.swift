//
//  MenuBarController.swift
//  LosslessSwitcher
//
//  Created by Vincent Neo on 18/6/25.
//

import Combine
import SwiftUI

final class MenuBarController: ObservableObject {
    static let shared = MenuBarController()

    let outputDevices: OutputDevices
    private let mrController: MediaRemoteController
    private var cancellables = Set<AnyCancellable>()

    @Published private(set) var statusBarTitle = "Unknown"

    private init() {
        let outputDevices = OutputDevices()
        self.outputDevices = outputDevices
        self.mrController = MediaRemoteController(outputDevices: outputDevices)

        Publishers.CombineLatest3(
            outputDevices.$currentSampleRate,
            outputDevices.$currentBitDepth,
            Defaults.shared.$userPreferBitDepthDetection
        )
        .receive(on: DispatchQueue.main)
        .sink { [weak self] sampleRate, bitDepth, bitDepthEnabled in
            self?.statusBarTitle = Self.makeTitle(
                sampleRate: sampleRate,
                bitDepth: bitDepth,
                bitDepthEnabled: bitDepthEnabled
            )
        }
        .store(in: &cancellables)
    }

    private static func makeTitle(sampleRate: Float64?, bitDepth: Int?, bitDepthEnabled: Bool) -> String {
        guard let sampleRate else { return "Unknown" }
        if bitDepthEnabled {
            if let bitDepth {
                return String(format: "%.1f kHz / %d bit", sampleRate, bitDepth)
            }
            return String(format: "%.1f kHz / ? bit", sampleRate)
        }
        return String(format: "%.1f kHz", sampleRate)
    }
}
