//
//  String+Harbor.swift
//
//
//  Created by syan on 18/02/2023.
//

import Foundation

extension String {
    private static let slugSafeCharacters = CharacterSet(
        charactersIn: "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-"
    )

    // https://www.hackingwithswift.com/example-code/strings/how-to-convert-a-string-to-a-safe-format-for-url-slugs-and-filenames
    var slugified: String {
        guard isNotEmpty else {
            fatalError("Slugified strings shouldn't be empty")
        }

        let regex = try! NSRegularExpression(pattern: "[^a-zA-Z0-9]+", options: [])
        let latin = regex.stringByReplacingMatches(in: self, range: NSRange(location: 0, length: self.count), withTemplate: "-")
        let components = latin.components(separatedBy: String.slugSafeCharacters.inverted)
        return components.filter(\.isNotEmpty).joined(separator: "-")
    }
}

extension String {
    private static let commandSafeCharacters = CharacterSet(
        charactersIn: "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz@%+=:,./_-"
    )

    // quotes the string so that a POSIX shell reads it back as a single, unchanged argument
    var commandEscaped: String {
        if isNotEmpty && rangeOfCharacter(from: String.commandSafeCharacters.inverted) == nil {
            return self
        }
        return "'" + replacingOccurrences(of: "'", with: "'\\''") + "'"
    }
}

extension String {
    static func randomAlphaNumeric(length: Int) -> String {
      let letters = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
      return String((0..<length).map{ _ in letters.randomElement()! })
    }
}
