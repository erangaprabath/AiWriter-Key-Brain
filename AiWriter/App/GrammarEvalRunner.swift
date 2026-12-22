//
//  GrammarEvalRunner.swift
//  AiWriter — App (DEBUG only)
//
//  Runs the grammar regression set (Scripts/grammar_eval/cases.json) through
//  the real Fix Grammar path: same prompts, routing and clean-up as users
//  get. Started by Scripts/grammar_eval/run.sh with:
//    KB_GRAMMAR_EVAL=<cases.json>  KB_GRAMMAR_OUT=<results.json>
//    KB_GRAMMAR_ENGINE=keybrain | gemini | openai   (default: the current one)
//  Writes the outputs to KB_GRAMMAR_OUT; score.py marks them.
//

#if DEBUG
import SwiftUI

enum GrammarEvalRunner {

    private struct CaseFile: Decodable { let cases: [Case] }
    private struct Case: Decodable { let id: String; let input: String }
    private struct Result: Encodable { let id: String; let output: String?; let error: String? }
    private struct Report: Encodable { let engine: String; let date: Date; let results: [Result] }

    static func run() async {
        let env = ProcessInfo.processInfo.environment
        guard let casesPath = env["KB_GRAMMAR_EVAL"], let outPath = env["KB_GRAMMAR_OUT"] else { return }
        let settings = AppSettingsStore.shared
        let previous = settings.aiEngine
        switch env["KB_GRAMMAR_ENGINE"] {
        case "keybrain": settings.aiEngine = .keyBrain
        case "gemini": settings.aiEngine = .own(.gemini)
        case "openai": settings.aiEngine = .own(.openAI)
        default: break
        }
        defer { settings.aiEngine = previous }

        do {
            let file = try JSONDecoder().decode(CaseFile.self, from: Data(contentsOf: URL(fileURLWithPath: casesPath)))
            var results: [Result] = []
            for item in file.cases {
                // Paced under Key Brain AI's 15 requests a minute; a "busy"
                // answer is retried after the minute, so it isn't marked as a fail.
                var result = Result(id: item.id, output: nil, error: "not run")
                for attempt in 0..<3 {
                    do {
                        let output = try await AppServices.refine.refine(item.input, mode: .grammar, targetLanguage: nil, source: nil)
                        result = Result(id: item.id, output: output, error: nil)
                        break
                    } catch {
                        result = Result(id: item.id, output: nil, error: "\(error)")
                        guard (error as? APIError)?.isRateLimited == true || (error as? OwnKeyError).map({ if case .rateLimited = $0 { true } else { false } }) == true,
                              attempt < 2 else { break }
                        print("GRAMMAR_EVAL busy, waiting")
                        try? await Task.sleep(for: .seconds(30))
                    }
                }
                results.append(result)
                print("GRAMMAR_EVAL \(results.count)/\(file.cases.count) \(item.id)")
                try? await Task.sleep(for: .milliseconds(4500))
            }
            let report = Report(engine: settings.aiEngine.storedValue, date: Date(), results: results)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .withoutEscapingSlashes]
            encoder.dateEncodingStrategy = .iso8601
            try encoder.encode(report).write(to: URL(fileURLWithPath: outPath))
            print("GRAMMAR_EVAL DONE")
        } catch {
            print("GRAMMAR_EVAL FAILED \(error)")
        }
    }
}

struct GrammarEvalView: View {
    @State private var done = false
    var body: some View {
        Text(verbatim: done ? "Grammar check done" : "Running the grammar check…")
            .task { await GrammarEvalRunner.run(); done = true }
    }
}
#endif
