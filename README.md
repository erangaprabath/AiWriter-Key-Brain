# AiWriter — AI Writing Keyboard

An iOS custom keyboard that refines what you type: grammar fixes, rephrasing,
tone changes, shorten/expand, and **Singlish → English**. Modes are switchable
right on the keyboard's action bar. Ships with an offline **demo model** so you
can try the whole flow before wiring in your real API.

## Targets

| Target | What it is |
|---|---|
| **AiWriter** | Container app — setup guide, a live in-app keyboard preview, a Playground, and Settings. |
| **AiWriterKeyboard** | The system keyboard extension (`UIInputViewController` hosting the shared SwiftUI keyboard). |

## Architecture (clean, layered)

```
Core/                     shared code, compiled into BOTH targets
  Domain/
    Models/               RefineMode, RefineRequest/Response
    Services/             AIRefineService (protocol) + RefineServiceFactory
  Data/
    Networking/           APIClient, APIConfig, APIError, HTTPMethod
    Remote/               RemoteRefineService   ← your real API plugs in here
    Local/                DummyRefineService     ← offline demo model
    Settings/             AppSettingsStore, AppGroup (shared App Group storage)

KeyboardUI/               shared keyboard UI, compiled into BOTH targets
  KeyboardView / KeyboardViewModel / KeyboardViewComponents
  Support/                KeyLayout, ProxyTextEditor (+ DocumentProxyEditor, PreviewTextEditor)

AiWriter/                 container-app target
  App/                    AiWriterApp, RootView
  Features/               Home, KeyboardPreview, Playground, Settings
                          (each: <Feature>View / <Feature>ViewModel / <Feature>ViewComponents)

AiWriterKeyboard/         extension target
  KeyboardViewController.swift, Info.plist
```

Every screen follows the same feature pattern: a single `@Published var viewState`,
`XxxState` enums (`loading` / `data` / `failure`), and switch-based component views.
ViewModels depend on the `AIRefineService` **protocol**, injected via `init` — so the
real vs. demo backend swaps with zero presentation changes.

## Plugging in your real API

Everything is already wired; you only adjust the request/response shape:

1. **`Core/Data/Remote/RemoteRefineService.swift`** — adjust `makeBody(...)` and
   `headers` to match your endpoint's JSON contract. The response decoder already
   accepts `text` / `result` / `output` / `completion`.
2. In the app: **Settings tab → Engine → Remote API**, enter the endpoint URL,
   API key, and (optional) model, then **Save**. Settings are stored in the shared
   App Group so the keyboard sees them too.
3. That's it — `RefineServiceFactory` routes to `RemoteRefineService` automatically.

To change the model/endpoint in code instead, edit `APIConfig` defaults or the
factory in `Core/Domain/Services/RefineServiceFactory.swift`.

## Enabling the keyboard on device/simulator

Settings ▸ General ▸ Keyboard ▸ Keyboards ▸ Add New Keyboard ▸ **AiWriter**, then
tap it and enable **Allow Full Access** (required for the keyboard to make network
calls to your API). The offline demo model works without Full Access.

## App Group

Both targets share `group.com.mihcm.AiWriter` (see `Core/Data/Settings/AppGroup.swift`
and the two `.entitlements` files). Rename it in all three places if needed.

## Building

Full Xcode is required. If `xcode-select` points at the Command Line Tools, either:

```bash
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
```

or prefix builds with `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`.
