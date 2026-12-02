//
//  RefinePayloads.swift
//  AiWriter — Core/Domain/Models
//
//  Request / response models exchanged with the refine API. Shaped to be
//  forgiving so the real endpoint slots in with minimal changes.
//

import Foundation

/// Sent to the backend to transform a piece of text.
struct RefineRequest: Codable, Sendable {
    let text: String
    /// Stable identifier for the transform, e.g. "grammar".
    let mode: String
    /// Human-readable instruction for prompt-based backends.
    let instruction: String

    init(text: String, mode: RefineMode) {
        self.text = text
        self.mode = mode.rawValue
        self.instruction = mode.instruction
    }
}

/// Returned by the backend. `text` is the transformed result.
///
/// Decoding is tolerant: it accepts `text`, `result`, `output`, or
/// `completion` as the field carrying the refined string, so most real
/// APIs decode without a custom mapping.
struct RefineResponse: Codable, Sendable {
    let text: String

    private enum CodingKeys: String, CodingKey {
        case text, result, output, completion
    }

    init(text: String) {
        self.text = text
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let value = try container.decodeIfPresent(String.self, forKey: .text) {
            text = value
        } else if let value = try container.decodeIfPresent(String.self, forKey: .result) {
            text = value
        } else if let value = try container.decodeIfPresent(String.self, forKey: .output) {
            text = value
        } else if let value = try container.decodeIfPresent(String.self, forKey: .completion) {
            text = value
        } else {
            throw DecodingError.dataCorrupted(
                .init(codingPath: decoder.codingPath,
                      debugDescription: "No refined text field found in response")
            )
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(text, forKey: .text)
    }
}
