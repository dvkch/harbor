//
//  Prompt.swift
//  
//
//  Created by syan on 16/02/2023.
//

import Foundation
import ConsoleKit
import LineNoise

struct Prompt {

    // a prompt needs someone to answer it, fail right away instead of waiting forever
    private static func ensureInteractive(_ title: String) {
        guard isatty(FileHandle.standardInput.fileDescriptor) != 0 else {
            print("Cannot ask \"\(title)\" without an interactive terminal, pass the value as an argument instead")
            exit(1)
        }
    }

    static func choice<T: CustomStringConvertible>(_ title: String, options: [T]) -> T {
        if options.count == 1 {
            return options[0]
        }
        
        ensureInteractive(title)
        return Terminal().showOptions(title: title, options: options, display: { $0.description })
    }

    static func choice(_ title: String, services: [any Serviceable]) -> any Serviceable {
        if services.count == 1 {
            return services[0]
        }
        
        ensureInteractive(title)
        return Terminal().showOptions(title: title, options: services, display: { $0.serviceDisplayName })
    }

    static func choice<E: CaseIterable & RawRepresentable & CustomStringConvertible>(_ title: String, options: E.Type) -> E {
        return choice(title, options: E.allCases.map { $0 })
    }
    
    static func choice<V>(_ title: String, optionsWithTitleKeys options: [String: V]) -> V {
        let keys = options.keys.sorted { key1, key2 in
            key1.description < key2.description
        }
        
        let selectedKey = choice(title, options: keys)
        return options[selectedKey]!
    }
    
    static func input(_ title: String, default: String? = nil) -> String {
        ensureInteractive(title)
        let history = Config.shared.readInputHistory()

        let ln = LineNoise()
        ln.setHistoryMaxLength(100)
        ln.preserveHistoryEdits = true
        history.forEach { ln.addHistory($0) }

        ln.setCompletionCallback { input in
            return history.filter { $0.hasPrefix(input) }.reversed()
        }
        ln.setHintsCallback { input in
            if let bestMatch = history.last(where: { $0.hasPrefix(input) })?.dropFirst(input.count), bestMatch.isNotEmpty {
                return (String(bestMatch), (127, 0, 127))
            }
            else {
                return (nil, nil)
            }
        }
        
        let input: String
        do {
            let prompt = `default`.map { "\(title) [\($0)]" } ?? title
            input = try ln.getLine(prompt: prompt + " ")
        }
        catch {
            exit(0)
        }
        print("")

        let value = input.isEmpty ? (`default` ?? "") : input
        Config.shared.writeInputHistory(history + [value], maxItems: 200)
        return value
    }
    
    static func confirm(_ title: String) -> Bool {
        ensureInteractive(title)
        return Terminal().confirm("\(title)")
    }
}
