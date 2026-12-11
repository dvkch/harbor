//
//  Environment+Completion.swift
//
//
//  Created by syan on 23/01/2024.
//

import Foundation

extension Environment {
    static func generateEnvironmentCompletion(_ input: String?) -> [String] {
        return Config.shared.environments.map(\.alias).filter { $0.starts(with: input ?? "") }
    }
    
    static func generateServiceCompletion(_ input: String?, env: String?, filters: [Filter]) async -> [String] {
        let environment = Config.shared.environments.first(where: { $0.alias == env })
        return await environment?.services(filters: filters, matching: input)
            .map(\.serviceDisplayName)
            .filter { $0.starts(with: input ?? "") } ?? []
    }
}
