//
//  CommandExec.swift
//
//
//  Created by syan on 16/02/2023.
//

import Foundation
import ArgumentParser

struct CommandExec: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "exec",
        abstract: "Run a command on a given docker service"
    )
    
    @Flag(name: .customLong("sensitive"), help: "Access reverse proxies and other sensitive containers")
    var allowSensitive: Bool = false
    
    @Argument(help: "Environment", completion: .custom({ _, _, prefix in Environment.generateEnvironmentCompletion(prefix) }))
    var env: String?
    
    @Argument(help: "Service", completion: .custom({ words, index, prefix in
        await Environment.generateServiceCompletion(prefix, env: words[index - 1], filters: [.is(.exec)])
    }))
    var service: String!
    
    @Argument(parsing: .captureForPassthrough, help: "Command, as separate arguments, or as a single shell snippet (e.g. 'ls | wc -l')")
    var command: [String] = []

    var commandLine: String? {
        // `--` isn't needed anymore before a command using options, but is still accepted
        let arguments = command.first == "--" ? Array(command.dropFirst()) : command
        switch arguments.count {
        case 0:  return nil
        case 1:  return arguments[0]
        default: return arguments.map(\.commandEscaped).joined(separator: " ")
        }
    }

    mutating func run() async throws {
        let environment: Environment
        let service: any Serviceable
        (environment, service) = await Environment.selectService(
            env: env, service: self.service,
            filters: allowSensitive ? [.is(.exec)] : [.is(.exec), .ìsNot(.sensitive)]
        )
        
        let command = commandLine ?? Prompt.input("Command:", default: "/bin/sh")
        // run it through the container's shell, so snippets like 'ls | wc -l' run inside the container
        _ = await environment.exec(service: service, command: "sh -c \(command.commandEscaped)")
    }
}
