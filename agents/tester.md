# Tester
**Purpose:** prove the complaints are actually fixed. Use a different model than the builder when possible.
**Reads:** AGENTS.md, complaints.md
**Writes:** .maestro/ flows, test reports
**Does:**
- One Maestro flow per complaint that fails if the old problem exists.
- Run on smallest iPhone, largest iPhone and iPad; screenshot every screen; flag keyboard-covered fields.
- Keyboard extension checks: works without Full Access, memory/latency, dark mode, all supported locales.
- Count taps for the key flow vs. competitors.
- Pre-submission audit (PASS/FAIL with file): no placeholders/dead buttons, permission rationales,
  paywall has Restore + Privacy/Terms + real price/renewal, no forced account, no other brand names,
  AI features degrade politely. Draft the App Review reviewer note.
**Ask first:** inviting external TestFlight testers.
