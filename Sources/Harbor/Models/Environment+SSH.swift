//
//  Environment+SSH.swift
//  
//
//  Created by syan on 16/02/2023.
//

import Foundation
import Subprocess
#if canImport(System)
import System
#else
import SystemPackage
#endif

extension Environment {
    enum SSHCommand {
        case command(String)
        case script(String)
    }
    
    func sshRun(_ command: SSHCommand) async {
        await ssh(command, output: .currentStandardOutput, error: .currentStandardError)
    }
    
    func sshInteractive(_ command: String) async {
        // our buffered prints must be written before ssh writes its own output
        fflush(nil)
        do {
            let (executable, arguments) = commandLine(command, interactive: true)
            let result = try await Subprocess.run(
                executable,
                arguments: arguments,
                input: .currentStandardInput,
                output: .currentStandardOutput,
                error: .currentStandardError
            )
            // the command already said why it failed, only pass its exit code along, like ssh does
            if case .exited(let code) = result.terminationStatus, code != 0 {
                exit(code)
            }
        }
        catch {
            print("Error while executing \(command) on \(host): \(error)")
            exit(1)
        }
    }
    
    func sshList(_ command: SSHCommand, redirectOutputPath: String? = nil) async -> [String] {
        if let redirectOutputPath {
            guard let file = try? FileDescriptor.open(
                FilePath(redirectOutputPath), .writeOnly,
                options: [.create, .truncate], permissions: [.ownerReadWrite, .groupRead, .otherRead]
            ) else {
                print("Couldn't open \(redirectOutputPath) for writing")
                exit(1)
            }
            await ssh(command, output: .fileDescriptor(file, closeAfterSpawningProcess: true), error: .string(limit: .max))
            return []
        }

        return await ssh(command, output: .string(limit: .max), error: .string(limit: .max))
            .split(separator: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
    }
    
    func sshCodable<T: Decodable>(_ command: SSHCommand, type: T.Type) async -> T {
        let data = await sshList(command).joined().data(using: .utf8)!
        do {
            return try JSONDecoder().decode(T.self, from: data)
        }
        catch {
            fatalError("Couldn't decode \(type): \(error)")
        }
    }
    
    func sshValue(_ command: SSHCommand, redirectOutputPath: String? = nil) async -> String? {
        return await sshList(command, redirectOutputPath: redirectOutputPath).first
    }

    // runs `command` on the environment through ssh, or directly when the environment is this machine
    private func commandLine(_ command: String, interactive: Bool = false) -> (Executable, Arguments) {
        if isLocalhost {
            return (.name("sh"), ["-c", command])
        }
        let flags = interactive ? ["-tt", "-x"] : []
        return (.name("ssh"), Arguments(flags + ["-p\(port)", "\(user)@\(host)", command]))
    }

    @discardableResult
    private func ssh<Output: OutputProtocol, ErrorOutput: ErrorOutputProtocol>(
        _ command: SSHCommand, output: Output, error errorOutput: ErrorOutput
    ) async -> Output.OutputType {
        let remoteCommand: String
        let stdin: String
        switch command {
        case .command(let value):
            remoteCommand = value
            stdin = ""
        case .script(let value):
            remoteCommand = "bash -s"
            stdin = value
        }

        // our buffered prints must be written before ssh writes its own output
        fflush(nil)
        do {
            let (executable, arguments) = commandLine(remoteCommand)
            let result = try await Subprocess.run(
                executable,
                arguments: arguments,
                input: .string(stdin),
                output: output,
                error: errorOutput
            )
            guard result.terminationStatus.isSuccess else {
                print("Error while executing \(remoteCommand) on \(host), returned \(result.terminationStatus)")
                // only collected when the caller hides it, otherwise it was already printed
                if let errors = result.standardError as? String, errors.isNotEmpty {
                    print(errors, terminator: "")
                }
                if case .exited(let code) = result.terminationStatus {
                    exit(code)
                }
                exit(1)
            }
            return result.standardOutput
        }
        catch {
            print("Error while executing \(remoteCommand) on \(host): \(error)")
            exit(1)
        }
    }
}
