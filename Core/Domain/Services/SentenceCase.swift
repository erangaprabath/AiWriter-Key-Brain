//
//  SentenceCase.swift
//  AiWriter — Core
//
//  Capitalizes the first letter of every sentence and leaves the rest as it is,
//  so a casual "omw, there in 10. u coming?" becomes "Omw, there in 10. U coming?".
//  Android keeps the same rules in SentenceCase.kt.
//

import Foundation

enum SentenceCase {
    static func capitalizingSentences(_ text: String) -> String {
        var output = ""
        output.reserveCapacity(text.count)
        var atSentenceStart = true
        var previous: Character?
        var beforePrevious: Character?
        for character in text {
            if atSentenceStart, character.isLetter {
                output += character.isLowercase ? character.uppercased() : String(character)
                atSentenceStart = false
            } else {
                output.append(character)
                if character.isLetter || character.isNumber {
                    atSentenceStart = false
                }
            }
            // A new sentence starts after . ! ? and a space, or after a new line.
            // An ellipsis ("lol... ok") carries on the same sentence.
            if character.isNewline {
                atSentenceStart = true
            } else if character.isWhitespace, let previous, "!?".contains(previous)
                        || (previous == "." && beforePrevious != ".") {
                atSentenceStart = true
            }
            if !character.isWhitespace {
                beforePrevious = previous
                previous = character
            }
        }
        return output
    }
}
