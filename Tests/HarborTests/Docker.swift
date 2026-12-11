//
//  Docker.swift
//  Harbor
//
//  Created by syan on 11/12/2026.
//

import Foundation
import Subprocess
import Testing
#if canImport(System)
import System
#else
import SystemPackage
#endif

// Runs `docker compose` against the integration hosts defined in Tests/Integration
enum Docker {
    struct Output {
        let code: Int32
        let text: String

        var lines: [String] {
            text.split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
        }
    }

    struct Failure: Error, CustomStringConvertible {
        let arguments: [String]
        let output: Output

        var description: String {
            "`docker compose \(arguments.joined(separator: " "))` returned \(output.code):\n\(output.text)"
        }
    }

    private static let composeFile = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appendingPathComponent("Integration/docker-compose.yml")

    // tests started from Xcode don't always get the shell's PATH
    private static let executable: Executable = {
        let path = ["/usr/local/bin/docker", "/opt/homebrew/bin/docker"].first { FileManager.default.isExecutableFile(atPath: $0) }
        return path.map { .path(FilePath($0)) } ?? .name("docker")
    }()

    // stdout and stderr together, without the \r added by remote terminals
    static func compose(_ arguments: [String]) async throws -> Output {
        let result = try await Subprocess.run(
            executable,
            arguments: Arguments(["compose", "--file", composeFile.path] + arguments),
            output: .string(limit: .max),
            error: .combinedWithOutput
        )
        let code: Int32
        if case .exited(let value) = result.terminationStatus {
            code = value
        }
        else {
            code = -1
        }
        return Output(code: code, text: result.standardOutput.replacingOccurrences(of: "\r", with: ""))
    }

    @discardableResult
    static func succeed(_ arguments: [String]) async throws -> String {
        let output = try await compose(arguments)
        guard output.code == 0 else {
            throw Failure(arguments: arguments, output: output)
        }
        return output.text
    }

    static func harbor(_ arguments: String...) async throws -> Output {
        return try await compose(["exec", "-T", "runner", "/build/debug/harbor"] + arguments)
    }

    static func shell(on host: String, _ command: String) async throws -> Output {
        return try await compose(["exec", "-T", host, "sh", "-c", command])
    }
}

// Starts the hosts and builds harbor before the suite, stops the hosts after it. Every step is a no-op
// on hosts that are already up, so HARBOR_INTEGRATION=keep leaves them running to rerun the tests faster
struct IntegrationHosts: SuiteTrait, TestScoping {
    private var keep: Bool {
        ProcessInfo.processInfo.environment["HARBOR_INTEGRATION"] == "keep"
    }

    func provideScope(for test: Test, testCase: Test.Case?, performing function: @Sendable () async throws -> Void) async throws {
        do {
            try await start()
            try await function()
        }
        catch {
            try await stop()
            throw error
        }
        try await stop()
    }

    private func start() async throws {
        try await Docker.succeed([
            "up", "--detach", "--build", "--wait"
        ])

        try await Docker.succeed([
            "exec", "-T", "compose",
            "docker", "compose", "--project-name", "demo", "--file", "/fixtures/compose.yml", "up", "--detach", "--wait", "--quiet-pull"
        ])

        let inSwarm = "docker info --format '{{.Swarm.LocalNodeState}}' | grep -qx active"
        try await Docker.succeed([
            "exec", "-T", "swarm-manager", "sh", "-c", "\(inSwarm) || docker swarm init"
        ])
        let token = try await Docker.succeed([
            "exec", "-T", "swarm-manager", "docker", "swarm", "join-token", "--quiet", "worker"
        ]).trimmingCharacters(in: .whitespacesAndNewlines)
        try await Docker.succeed([
            "exec", "-T", "swarm-worker", "sh", "-c", "\(inSwarm) || docker swarm join --token \(token) swarm-manager:2377"
        ])
        try await Docker.succeed([
            "exec", "-T", "swarm-manager",
            "docker", "stack", "deploy", "--detach=false", "--quiet", "--compose-file", "/fixtures/stack.yml", "demo"
        ])

        try await Docker.succeed(["exec", "-T", "runner", "swift", "build", "--scratch-path", "/build"])
    }

    private func stop() async throws {
        guard !keep else { return }
        try await Docker.succeed(["down", "--volumes", "--remove-orphans"])
    }
}
