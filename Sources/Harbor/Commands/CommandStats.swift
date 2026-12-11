//
//  CommandStats.swift
//
//
//  Created by syan on 18/02/2023.
//

import Foundation
import ArgumentParser

struct CommandStats: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "stats",
        abstract: "Obtain container stats for an environment",
        discussion: "For a Docker Swarm environment, this will only show the stats for a single node"
    )
    
    @Argument(help: "Environment", completion: .custom({ _, _, prefix in Environment.generateEnvironmentCompletion(prefix) }))
    var env: String?
    
    @Flag(help: "Print only first output instead of streaming")
    var noStream: Bool = false
    
    mutating func run() async throws {
        var environment = Environment.selectEnvironment(env: env)
        
        let dockerStreamFlag = noStream ? "--no-stream" : ""
        
        let command: String

        switch environment.provider {
        case .compose:
            command = "docker stats \(dockerStreamFlag)"

        case .swarm:
            command = "docker stats \(dockerStreamFlag)"
            let nodeHost = Prompt.choice("Select your node:", options: Set((environment.nodes ?? [:]).values).sorted())
            environment = environment.copy(newHost: nodeHost)

        case .k3s:
            command = "k3s kubectl top pod --all-namespaces"
            
        case .heroku:
            CommandStats.exit(withError: HarborError.unsupported(.heroku))
        }
        
        await environment.sshInteractive(command)
    }
}

