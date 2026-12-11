//
//  IntegrationTests.swift
//  Harbor
//
//  Created by syan on 11/12/2026.
//

import Foundation
import Testing

// Runs harbor against throwaway hosts, see Tests/Integration. Slow, so only enabled with HARBOR_INTEGRATION=1 (or keep)
@Suite(.enabled(if: ProcessInfo.processInfo.environment["HARBOR_INTEGRATION"] != nil), IntegrationHosts())
struct IntegrationTests {
    enum Env: String, CaseIterable {
        case compose, swarm, k3s

        // services deployed from Tests/Integration/fixtures
        var app: String     { self == .swarm ? "demo_app"     : "demo-app" }
        var db: String      { self == .swarm ? "demo_db"      : "demo-db" }
        var restart: String { self == .swarm ? "demo_restart" : "demo-restart" }

        // prints something that changes when the restart service is reloaded
        var restartMarker: (host: String, command: String) {
            switch self {
            case .compose:  return ("compose", "docker inspect --format '{{.State.StartedAt}}' demo-restart-1")
            case .swarm:    return ("swarm-manager", "docker service inspect --format '{{.UpdatedAt}}' demo_restart")
            case .k3s:      return ("k3s", "k3s kubectl get deployment demo-restart -n demo --output jsonpath='{.spec.template.metadata.annotations}'")
            }
        }
    }

    @Test(arguments: Env.allCases)
    func stats(_ env: Env) async throws {
        let output: Docker.Output
        switch env {
        case .compose:
            output = try await Docker.harbor("stats", "compose", "--no-stream")
        case .swarm:
            // asks for a node: answer the prompt through a terminal, once it's displayed
            output = try await Docker.compose([
                "exec", "-T", "runner", "sh", "-c",
                "(sleep 2; printf '\\r') | script --quiet --return --command 'stty cols 120 rows 40; /build/debug/harbor stats swarm --no-stream' /dev/null"
            ])
        case .k3s:
            output = try await Docker.harbor("stats", "k3s")
        }
        #expect(output.code == 0, "\(output.text)")
        #expect(output.text.contains("demo"), "\(output.text)")
    }

    @Test(arguments: Env.allCases)
    func logs(_ env: Env) async throws {
        let output = try await Docker.harbor("logs", env.rawValue, env.app, "--no-stream")
        #expect(output.code == 0, "\(output.text)")
        #expect(output.text.contains("harbor-test-app started"), "\(output.text)")
    }

    @Test(arguments: Env.allCases)
    func execPassesLiteralArguments(_ env: Env) async throws {
        let output = try await Docker.harbor("exec", env.rawValue, env.app, "echo", "$HOSTNAME")
        #expect(output.lines.contains("$HOSTNAME"), "\(output.text)")
    }

    @Test(arguments: Env.allCases)
    func execRunsSnippets(_ env: Env) async throws {
        let output = try await Docker.harbor("exec", env.rawValue, env.app, "echo a b c | wc -w")
        #expect(output.lines.contains("3"), "\(output.text)")
    }

    // on swarm the db runs on the worker, so harbor has to hop there
    @Test(arguments: Env.allCases)
    func execReturnsExitCode(_ env: Env) async throws {
        let output = try await Docker.harbor("exec", env.rawValue, env.db, "exit 3")
        #expect(output.code == 3, "\(output.text)")
    }

    @Test(arguments: Env.allCases)
    func refusesPromptsWithoutTerminal(_ env: Env) async throws {
        let output = try await Docker.harbor("exec", env.rawValue)
        #expect(output.code != 0)
        #expect(output.text.contains("without an interactive terminal"), "\(output.text)")
    }

    @Test(arguments: Env.allCases)
    func reload(_ env: Env) async throws {
        let marker = env.restartMarker
        let before = try await Docker.shell(on: marker.host, marker.command)
        let output = try await Docker.harbor("reload", env.rawValue, env.restart)
        let after = try await Docker.shell(on: marker.host, marker.command)
        #expect(output.code == 0, "\(output.text)")
        #expect(before.text != after.text, "\(before.text) -> \(after.text)")
    }

    @Test(arguments: Env.allCases)
    func dbBackup(_ env: Env) async throws {
        let path = "/tmp/\(env.rawValue).dump"
        let output = try await Docker.harbor("db-backup", env.rawValue, env.db, path)
        #expect(output.code == 0, "\(output.text)")

        let header = try await Docker.compose(["exec", "-T", "runner", "head", "-c", "5", path])
        #expect(header.text == "PGDMP", "\(output.text)")
    }
}
