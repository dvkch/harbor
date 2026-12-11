//
//  CommandLogs.swift
//
//
//  Created by syan on 16/02/2023.
//

import Foundation
import ArgumentParser

struct CommandLogs: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "logs",
        abstract: "Show log stream for a docker service"
    )
    
    @Argument(help: "Environment", completion: .custom({ _, _, prefix in Environment.generateEnvironmentCompletion(prefix) }))
    var env: String?
    
    @Argument(help: "Service", completion: .custom({ words, index, prefix in
        await Environment.generateServiceCompletion(prefix, env: words[index - 1], filters: [])
    }))
    var service: String!
    
    @Option(help: "Tail")
    var tail: Int = 50

    @Flag(help: "Tail")
    var noStream: Bool = false

    mutating func run() async throws {
        let environment: Environment
        let service: any Serviceable
        (environment, service) = await Environment.selectService(env: env, service: self.service, filters: [])

        print("")
        print("Streaming logs from \(environment.name)/\(service.serviceDisplayName)...")
        await environment.logs(service: service, follow: !noStream, tail: tail)
    }
}

