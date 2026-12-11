//
//  PipeOutput.swift
//  Harbor
//
//  Created by syan on 11/12/2026.
//

import Foundation

internal final class PipeOutput: @unchecked Sendable {
    private let lock = NSLock()
    private var data = ""

    func append(_ string: String) {
        lock.lock()
        defer { lock.unlock() }
        data += string
    }

    var string: String {
        lock.lock()
        defer { lock.unlock() }
        return data
    }
}
