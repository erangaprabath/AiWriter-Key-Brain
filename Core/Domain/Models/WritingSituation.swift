//
//  WritingSituation.swift
//  Core — Domain/Models
//
//  "Write for a situation": the user types a short idea ("sick tmrw cant
//  come"), picks one of these, and the AI writes the whole message.
//

import Foundation

enum WritingSituation: String, CaseIterable, Identifiable, Sendable {
    case leaveRequest, runningLate, apology, thankYou, askToMeet, followUp
    case sayNo, complaint, refund, congratulations, introduce, birthday
    /// A full social media post (LinkedIn, Facebook, Instagram) from rough
    /// notes. Own Gemini or ChatGPT key only: never runs on Key Brain AI.
    case socialPost

    var id: String { rawValue }

    /// Shown on the keyboard (short: two lines at most).
    var title: String {
        switch self {
        case .leaveRequest:    return String(localized: "Leave request", comment: "Write for a situation: asking for time off")
        case .runningLate:     return String(localized: "Running late", comment: "Write for a situation")
        case .apology:         return String(localized: "Apology", comment: "Write for a situation")
        case .thankYou:        return String(localized: "Thank you", comment: "Write for a situation")
        case .askToMeet:       return String(localized: "Ask to meet", comment: "Write for a situation")
        case .followUp:        return String(localized: "Follow up", comment: "Write for a situation: a reminder about something pending")
        case .sayNo:           return String(localized: "Say no politely", comment: "Write for a situation")
        case .complaint:       return String(localized: "Complaint", comment: "Write for a situation")
        case .refund:          return String(localized: "Refund request", comment: "Write for a situation")
        case .congratulations: return String(localized: "Congrats", comment: "Write for a situation: congratulations")
        case .introduce:       return String(localized: "Introduce myself", comment: "Write for a situation")
        case .birthday:        return String(localized: "Birthday wish", comment: "Write for a situation")
        case .socialPost:      return String(localized: "Social media post", comment: "Write for a situation: a post for LinkedIn, Facebook or Instagram")
        }
    }

    /// One short line for the keyboard's tile.
    var shortTitle: String {
        switch self {
        case .leaveRequest:    return String(localized: "Leave", comment: "Short tile name: write a leave request (time off)")
        case .runningLate:     return String(localized: "Late", comment: "Short tile name: write a running-late message")
        case .apology:         return String(localized: "Sorry", comment: "Short tile name: write an apology")
        case .thankYou:        return String(localized: "Thanks", comment: "Short tile name: write a thank-you message")
        case .askToMeet:       return String(localized: "Meet", comment: "Short tile name: ask to meet")
        case .followUp:        return String(localized: "Follow up", comment: "Write for a situation: a reminder about something pending")
        case .sayNo:           return String(localized: "Say no", comment: "Short tile name: decline politely")
        case .complaint:       return String(localized: "Complaint", comment: "Write for a situation")
        case .refund:          return String(localized: "Refund", comment: "Short tile name: ask for a refund")
        case .congratulations: return String(localized: "Congrats", comment: "Write for a situation: congratulations")
        case .introduce:       return String(localized: "Intro", comment: "Short tile name: introduce myself")
        case .birthday:        return String(localized: "Birthday", comment: "Short tile name: birthday wish")
        case .socialPost:      return String(localized: "Post", comment: "Short tile name: write a social media post")
        }
    }

    /// Sent to the AI (English).
    var instruction: String {
        switch self {
        case .leaveRequest:    return "a polite leave request to a manager or teacher, giving the reason and the day(s)"
        case .runningLate:     return "a short message saying the writer is running late, with an apology and when they'll arrive"
        case .apology:         return "a sincere, polite apology"
        case .thankYou:        return "a warm thank-you message"
        case .askToMeet:       return "a polite request to meet or have a call, suggesting a time if the idea gives one"
        case .followUp:        return "a polite follow-up about something still pending (a reply, a payment, a document)"
        case .sayNo:           return "a polite, kind way to say no or decline"
        case .complaint:       return "a firm but polite complaint that explains the problem and what the writer wants done"
        case .refund:          return "a polite request for a refund that explains why"
        case .congratulations: return "a warm congratulations message"
        case .introduce:       return "a short, friendly self-introduction"
        case .birthday:        return "a warm birthday wish"
        case .socialPost:      return "a social media post"
        }
    }

    /// Runs only on the user's own Gemini or ChatGPT key, never on Key Brain AI.
    var needsOwnKey: Bool { self == .socialPost }

    /// The server's name for it (type "Compose", `situation`).
    var serverName: String { rawValue }
}
