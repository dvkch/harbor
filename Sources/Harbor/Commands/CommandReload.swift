//
//  CommandReload.swift
//
//
//  Created by syan on 16/02/2023.
//

import Foundation
import ArgumentParser

struct CommandReload: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "reload",
        abstract: "Restart a service"
    )
    
    @Argument(help: "Environment", completion: .custom({ _, _, prefix in Environment.generateEnvironmentCompletion(prefix) }))
    var env: String?
    var environment: Environment!
    
    @Argument(help: "Service", completion: .custom({ words, index, prefix in
        Environment.generateServiceCompletion(prefix, env: words[index - 1], filters: [.is(.reloadable)])
    }))
    var service: String!
    
    mutating func run() throws {
        let environment: Environment
        let service: any Serviceable
        (environment, service) = Environment.selectService(env: env, service: self.service, filters: [.is(.reloadable)])
        
        print("")
        print("Will now restart \(environment.name)/\(service.serviceDisplayName)...")
        environment.reload(service: service)
    }
}

