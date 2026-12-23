//
//  GrammarEvalRunner.swift
//  AiWriter — App (DEBUG only)
//
//  Runs the grammar regression set (Scripts/grammar_eval/cases.json) through
//  the real Fix Grammar path: same prompts, routing and clean-up as users
//  get. Started by Scripts/grammar_eval/run.sh with:
//    KB_GRAMMAR_EVAL=<cases.json>  KB_GRAMMAR_OUT=<results.json>
//    KB_GRAMMAR_ENGINE=keybrain | gemini | openai   (default: the current one)
//    KB_GRAMMAR_MODE=transliterate   another tool (Scripts/to_english_eval)
//  Writes the outputs to KB_GRAMMAR_OUT; score.py marks them.
//

#if DEBUG
import SwiftUI

enum GrammarEvalRunner {

    private struct CaseFile: Decodable { let cases: [Case] }
    private struct Case: Decodable {
        let id: String
        let input: String
        /// To English: how this writer usually types (nil: the saved profile).
        let source_hint: String?
    }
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
        let mode = env["KB_GRAMMAR_MODE"].flatMap(RefineMode.init(rawValue:)) ?? .grammar

        do {
            let file = try JSONDecoder().decode(CaseFile.self, from: Data(contentsOf: URL(fileURLWithPath: casesPath)))
            // One message starts every 4.5 seconds (under 15 requests a minute)
            // without waiting for the answers before it.
            let results = await withTaskGroup(of: (Int, Result).self) { group in
                for (index, item) in file.cases.enumerated() {
                    group.addTask {
                        try? await Task.sleep(for: .milliseconds(4500 * index))
                        return (index, await answer(item, mode: mode))
                    }
                }
                var done: [(Int, Result)] = []
                for await result in group {
                    done.append(result)
                    print("GRAMMAR_EVAL \(done.count)/\(file.cases.count) \(result.1.id)")
                }
                return done.sorted { $0.0 < $1.0 }.map(\.1)
            }
            let report = Report(engine: settings.aiEngine.storedValue, date: Date(), results: results)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .withoutEscapingSlashes]
            encoder.dateEncodingStrategy = .iso8601
            try encoder.encode(report).write(to: URL(fileURLWithPath: outPath))
            settings.aiEngine = previous   // before DONE: run.sh stops the app then
            print("GRAMMAR_EVAL DONE")
        } catch {
            print("GRAMMAR_EVAL FAILED \(error)")
        }
    }

    /// A "busy" answer is retried after a pause, so it isn't marked as a fail.
    private static func answer(_ item: Case, mode: RefineMode) async -> Result {
        var result = Result(id: item.id, output: nil, error: "not run")
        for attempt in 0..<3 {
            do {
                let output = try await AppServices.refine.refine(item.input, mode: mode, targetLanguage: nil, source: item.source_hint)
                return Result(id: item.id, output: output, error: nil)
            } catch {
                result = Result(id: item.id, output: nil, error: "\(error)")
                guard (error as? APIError)?.isRateLimited == true || (error as? OwnKeyError).map({ if case .rateLimited = $0 { true } else { false } }) == true,
                      attempt < 2 else { break }
                print("GRAMMAR_EVAL busy, waiting")
                try? await Task.sleep(for: .seconds(30))
            }
        }
        return result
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
