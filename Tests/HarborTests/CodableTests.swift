//
//  CodableTests.swift
//
//
//  Created by syan on 23/01/2024.
//

import Foundation
import Testing
@testable import Harbor

struct CodableTests {
    enum Fixtures: String, CaseIterable {
        case dockerContainer        = "DockerContainer"
        case dockerService          = "DockerService"
        case kubernetesDeployments  = "KubernetesDeployments"
        case herokuApp              = "HerokuApp"
        case herokuAddon            = "HerokuAddon"
        case herokuDyno             = "HerokuDyno"

        func decode(_ data: Data) throws {
            let decoder = JSONDecoder()
            switch self {
            case .dockerContainer:          _ = try decoder.decode([DockerContainer].self, from: data)
            case .dockerService:            _ = try decoder.decode([DockerService].self, from: data)
            case .kubernetesDeployments:    _ = try decoder.decode(KubernetesList<KubernetesDeployment>.self, from: data)
            case .herokuApp:                _ = try decoder.decode([HerokuApp].self, from: data)
            case .herokuAddon:              _ = try decoder.decode([HerokuAddon].self, from: data)
            case .herokuDyno:               _ = try decoder.decode([HerokuDyno].self, from: data)
            }
        }
    }

    @Test(arguments: Fixtures.allCases)
    func decodesFixtures(_ fixtures: Fixtures) throws {
        let folder = try #require(Bundle.module.resourceURL)
            .appendingPathComponent("Fixtures", isDirectory: true)
            .appendingPathComponent(fixtures.rawValue, isDirectory: true)
        let files = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "json" }
        #expect(files.isNotEmpty)

        for file in files {
            do {
                try fixtures.decode(Data(contentsOf: file))
            }
            catch {
                Issue.record(error, "\(file.lastPathComponent)")
            }
        }
    }
}
