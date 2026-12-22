# AiWriter — agent rules

iOS AI writing keyboard (container app + keyboard extension). Read `README.md` for
architecture and `complaints.md` for why we build what we build.

## How agents work here
- Start a session by naming your role: "You're the builder. Read agents/builder.md and start."
- Briefs live in `agents/`: researcher, builder, tester, pricing, growth.
- Agents hand work to each other through files. `complaints.md` is the shared source of truth.
- Human approval is required before anything that spends money, publishes, or is submitted to Apple.

## Rules (all agents)
- Before any task, read this file and `complaints.md`.
- Build in SwiftUI with Apple's standard controls. No custom tab bars or invented buttons.
- Follow the feature pattern in README (`<Feature>View` / `ViewModel` / `ViewComponents`,
  single `@Published var viewState`, `loading/data/failure` enums, switch-based component views).
- Core/ and KeyboardUI/ compile into BOTH targets. Keep them extension-safe (no app-only APIs).
- Give every button, field and screen an accessibility identifier so tests can find it by name.
- Keep the demo mode / `DummyRefineService` working so previews and screenshots are never empty.
- Never edit `project.pbxproj` by hand.
- Build one screen at a time. After each, ask how to make it simpler, then do that.
- After every change: build, run in the simulator, screenshot it, and look before saying it works.
  Never claim something works until you have seen it running.
- Every user-facing feature must still work, or fail politely, without Full Access and without
  Apple Intelligence.
- Never use another app's name, logo or branding in the app, keywords or store page.
- Ask before deleting files, changing prices, touching entitlements/App Group, or submitting to Apple.
- Keep secrets (API keys) out of the repo.
