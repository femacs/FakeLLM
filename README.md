<div align="center">
  <img src="assets/logo.svg" alt="FakeLLM emblem" width="92">
  <br>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/wordmark-dark.svg">
    <img src="assets/wordmark-light.svg" alt="FakeLLM" width="240">
  </picture>

  <p><strong>Tool-Driven Multi-Provider LLM API Simulator &amp; Fault-Injection Harness</strong></p>

  <p>
    <img src="https://img.shields.io/badge/Eliscript-0.1.6-7F5AB6?style=flat-square" alt="Eliscript 0.1.6">
    <img src="https://img.shields.io/badge/Protocols-OpenAI%20%7C%20Anthropic%20%7C%20Gemini%20%7C%20DeepSeek-0284C7?style=flat-square" alt="Protocols">
    <img src="https://img.shields.io/badge/Driving-Virtual%20%7C%20MCP%20%7C%20Open%20Driver-0D9488?style=flat-square" alt="Driving Modes">
    <img src="https://img.shields.io/badge/Runtime-Bun%20%7C%20Node%2024%2B-4B5563?style=flat-square" alt="Runtime">
    <a href="LICENSE"><img src="https://img.shields.io/badge/License-1PL--1.0-4B5563?style=flat-square" alt="License 1PL-1.0"></a>
  </p>

  <p>
    <a href="#quick-start">Quick Start</a> ·
    <a href="#two-ended-architecture">Two-Ended Architecture</a> ·
    <a href="#features">Features</a> ·
    <a href="#record--replay">Record &amp; Replay</a> ·
    <a href="#design-boundary">Design Boundary</a> ·
    <a href="#mcp--tool-driving">MCP &amp; Tool Driving</a> ·
    <a href="#development">Development</a>
  </p>
</div>

---

**FakeLLM** is a local, multi-provider LLM HTTP/SSE API simulator written in **Eliscript**. It speaks the native streaming, non-streaming, tool-calling, reasoning, multimodal, structured-JSON, embeddings, and error wire protocols of **OpenAI (Chat &amp; Responses)**, **Anthropic Messages**, **Google Gemini**, and **DeepSeek** — so you can thoroughly test agent loops, SDK integrations, UIs, retries, and error handling offline with zero external API quota.

## Quick Start

```sh
bun install
make build
./bin/fakellm serve --port 8787
```

Open `http://127.0.0.1:8787/__fake/ui` for the live Control Console (traffic table, clickable request inspector, quick enqueue, draft-preserving pending replies, and one-click scenario export).

Verify all protocols end-to-end on loopback anytime:

```sh
./bin/fakellm smoke
```

### Quick `curl` Check

```sh
curl -sS http://127.0.0.1:8787/v1/chat/completions \
  -H 'Content-Type: application/json' \
  -d '{"model":"gpt-4.1","messages":[{"role":"user","content":"Hello"}]}'
```

### Run with a Scenario

```sh
./bin/fakellm serve --port 8787 --scenario scenarios/coding-loop.json
```

### Generate Local Tool &amp; SDK Snippets

```sh
./bin/fakellm connect openai-sdk
./bin/fakellm connect anthropic-sdk
./bin/fakellm connect claude-code
./bin/fakellm connect codex
./bin/fakellm connect opencode
./bin/fakellm connect pi
```

---

## Two-Ended Architecture

FakeLLM cleanly separates **what API your client talks to**, **how requests are routed and shaped**, and **where responses come from**:

```text
Client / Agent Under Test
   (OpenAI Chat / Responses, Anthropic Messages, Gemini, DeepSeek, Embeddings)
            │
            ▼  Frontend Provider API Facade (X-FakeLLM-Simulated: true)
┌─────────────────────────────────────────────────────────────────────────┐
│                       Middle Bridge (src/bridge.eli)                    │
│  • Routes by provider / protocol / model / path / x-fakellm-backend     │
│  • Free pairing: backend tool, model, reasoning_effort, thinking_budget │
│  • Pair-preserving context shaping (full / sliding_window / head_tail)  │
│  • Optional fallback: "virtual" when an MCP/external backend errors     │
└──────────────┬──────────────────────────┬───────────────────────────────┘
               │                          │
               ▼                          ▼
  Zero-AI Programmatic Presets     External AI Tool Backends
  (src/virtual.eli)                (MCP / CLI JSON / Webhook JSON)
  smart | coder | reviewer         opencode | pi | codex | claude-code
  concise | echo | chaos           or any user-supplied tool adapter
```

### Zero-AI Smart Presets (`--preset <name>`)

Run FakeLLM with zero external AI dependencies:

- `smart` *(default)*: safe arithmetic evaluator (no `eval`), JSON Schema property population, schema-aware agent tool-call synthesis (`read`, `glob`, `grep`, `bash`, `write`) + tool-result summaries, vision image counting, review/audit templates, multi-language code snippets, rich Markdown/CJK/LaTeX stress fixture, multi-turn fact recall, and `[TEST_REFUSAL]`.
- `coder`: code-first fenced snippets across Eliscript, TypeScript, Python, Rust, Go, SQL, Shell, and HTML.
- `reviewer`: structured `Verdict` / `Findings` / `Suggested Fixes` code reviews.
- `concise`: terse single-line outputs and bare numeric math answers.
- `echo`: raw echo without synthetic reasoning traces.
- `chaos`: deterministic `429` (`Retry-After: 1`) every 4th step for offline retry validation.

### Pairing Frontend APIs with Backend Tools &amp; Parameters

```sh
# Load a two-ended routing scenario (OpenAI/DeepSeek/Anthropic/Gemini -> custom backends)
./bin/fakellm serve --port 8787 --scenario scenarios/two-ended-bridge.json

# Or configure default bridge overrides directly via CLI flags
./bin/fakellm serve --port 8787 --mode virtual --preset coder \
  --backend-tool builtin --backend-model deepseek-reasoner \
  --context-window 16000 --reasoning-effort high
```

Backends and routes can also be managed live via `/__fake/backends`, `/__fake/routes`, `/__fake/preset`, the `/__fake/ui` Control Console, or MCP (`fakellm_register_backend`, `fakellm_list_backends`, `fakellm_set_route`, `fakellm_list_routes`, `fakellm_set_preset`).

---

## Features

- **5 Major Wire Protocols (Streaming SSE &amp; Non-Streaming JSON)**
  - **OpenAI Chat Completions**: `POST /v1/chat/completions`, `GET /v1/models`, `GET /v1/models/:id`, `POST /v1/embeddings` (chunked `tool_calls`, `reasoning_content`, multimodal `image_url`, `response_format` JSON mode, `prompt_tokens_details.cached_tokens`, deterministic unit-norm embeddings)
  - **OpenAI Responses API**: `POST /v1/responses` (full lifecycle: `response.created`, `response.in_progress`, `response.output_item.added`, `response.content_part.added`, `response.output_text.delta`/`done`, `response.reasoning_summary_text.delta`, `function_call`/`function_call_output`, `response.output_item.done`, `response.completed`, `input_image`, `reasoning.effort`, `text.format`)
  - **Anthropic Messages API**: `POST /v1/messages`, `POST /v1/messages/count_tokens` (`thinking_delta`, `signature_delta`, `tool_use`/`input_json_delta`, mixed `tool_result` + `text` user turns, `cache_control` breakpoint detection, `cache_read_input_tokens`, `image/base64`)
  - **Google Gemini API**: `POST /v1beta/models/{model}:generateContent`, `:streamGenerateContent` (both `?alt=sse` and JSON array streaming), and `:countTokens` (`camelCase` and `snake_case` request fields, `thought`, `functionCall`/`functionResponse`, `inlineData`, `responseMimeType`, `usageMetadata`)
  - **DeepSeek API**: `POST /deepseek/v1/chat/completions` (and automatic for `deepseek-*` models; native `reasoning_content`, `prompt_cache_hit_tokens` / `prompt_cache_miss_tokens`, `402` balance error envelope)
- **Authentic Fault &amp; Error Injection**
  - Native provider error envelopes for `400`, `401`, `402`, `403`, `404`, `413` (including oversized bodies), `422`, `429` (with `Retry-After`), `500`, `502`, `503`, `529`
  - Stateful `fail_times` (fail N times, then succeed with scripted response or fall through)
  - Streaming faults across text, reasoning, and tool-call chunks: `mid-stream-drop`, `sse-error`, `malformed-json`, `ttft_delay_ms`, `chunk_delay_ms`, invalid tool JSON
  - Header triggers: `x-fakellm-fault` and `x-fakellm-delay-ms`
- **Tool-Driven &amp; Model-Agnostic Modes**
  - **Virtual / Scenario**: FIFO queue, regex/step/tool-result rules, deterministic SHA-256 prefix-cache hits, valid JSON replies for `response_format` (`json_object` / `json_schema` / `application/json`), smart Markdown &amp; tool-result echoes
  - **MCP Server (stdio + Streamable HTTP `/mcp`)**: 20 tools with protocol version negotiation (`2024-11-05`, `2025-03-26`, `2025-06-18`); hold incoming requests in `mcp` mode (with optional `backend_id` filtering on `fakellm_wait_pending` / `fakellm_list_pending`), respond live with `fakellm_respond`, manage presets/backends/routes live, export captured traffic via `fakellm_export_scenario`, and register model-agnostic driver peers via `fakellm_register_driver`
  - **Open External Driver Contract**: user-supplied `--driver-cmd` (JSON stdin→stdout) or `--driver-url` (JSON HTTP POST webhook) receiving the enriched `bridge` envelope — zero hardcoded vendor CLI wrappers
- **Control API &amp; Built-in Console**: `GET /healthz`, `/__fake/health`, `/__fake/requests`, `/__fake/requests/:id`, `/__fake/pending`, `/__fake/drivers`, `/__fake/backends`, `/__fake/routes`, `/__fake/preset`, `/__fake/queue`, `/__fake/rules`, `/__fake/fault`, `/__fake/mode`, `/__fake/scenario`, `/__fake/export?format=queue|rules&download=1`, `/__fake/reset`, and the live Web UI at `/__fake/ui` (or `/`) featuring preset buttons, backend/route management, bridge metadata badges, draft-preserving polling, pause/resume refresh, quick enqueue, quick fault replies, and clickable JSON request inspection

---

## Record &amp; Replay

Capture any session (from `virtual`, `mcp`, or `external` mode) and export it directly as a deterministic replayable scenario:

```sh
# Download as FIFO queue scenario
curl -sS "http://127.0.0.1:8787/__fake/export?format=queue" -o captured.json

# Or as step/provider/model rules
curl -sS "http://127.0.0.1:8787/__fake/export?format=rules" -o captured-rules.json

# Replay offline anytime
./bin/fakellm serve --port 8787 --scenario captured.json
```

The same export is available via the `fakellm_export_scenario` MCP tool and one-click buttons inside `/__fake/ui`.

---

## Design Boundary

FakeLLM is a **local, tool-facing simulator and test harness**, NOT a subscription-quota extraction or credential-relay proxy:

- It **never** wraps vendor subscription CLIs (or harvests OAuth tokens/cookies/credentials) to convert flat-rate plans into API endpoints.
- Every simulated LLM HTTP response carries the explicit header `X-FakeLLM-Simulated: true`.
- It faces **AI tools** through open local protocols (MCP stdio / Streamable HTTP `/mcp`, Control API `/__fake/*`, or user-supplied JSON driver contracts), completely decoupled from what underlying model a tool uses — tools such as `opencode` or `pi` with **zero models configured** can connect seamlessly both as clients under test and as registered driver peers (`has_model: false`).

---

## MCP &amp; Tool Driving

### Integrated HTTP + stdio MCP Server

```sh
./bin/fakellm mcp --port 8787
```

### Proxy stdio MCP to a Running Server

```sh
./bin/fakellm mcp --server http://127.0.0.1:8787
```

### Open External Driver Mode (User-Supplied JSON Contract)

```sh
./bin/fakellm serve --port 8787 --mode external --driver-cmd "your-open-json-driver"
# or webhook:
./bin/fakellm serve --port 8787 --mode external --driver-url http://127.0.0.1:9000/respond
```

---

## Persistent Service, Backend Switching &amp; macOS Menu Bar

Run FakeLLM continuously with a persistent JSON configuration (`~/.config/fakellm/config.json` by default, override with `--config` or `FAKELLM_CONFIG`):

```sh
# Install macOS LaunchAgent service + native menu bar status icon app
./bin/fakellm service install --with-menubar

# Manage the background service
./bin/fakellm service status
./bin/fakellm service restart
./bin/fakellm service stop      # disables & boots out (KeepAlive will not respawn)
./bin/fakellm service start

# Inspect & hot-switch the active backend
./bin/fakellm backends
./bin/fakellm switch <backend-id>
```

Backends can be switched live from four surfaces:

- **Config file**: edit `~/.config/fakellm/config.json` and send `SIGHUP` or `POST /__fake/reload-config`.
- **Web Console**: click any backend button in `http://127.0.0.1:8787/__fake/ui`.
- **HTTP Admin API**: `GET /__fake/active-backend` and `POST /__fake/active-backend` with `{"backend_id":"<id>","persist":true}`.
- **MCP Tools**: `fakellm_get_active_backend` and `fakellm_switch_backend` (so connected AI tools can inspect and switch backends themselves).
- **macOS Menu Bar**: `FakeLLM Control.app` displays live service status and one-click backend switching; quitting the menu bar icon leaves the background service running.

---

## Development

```sh
make check   # Eliscript static check
make build   # Compile src/*.eli -> dist/
make test    # Run integration & unit tests (node:test via eliscript-test)
make smoke   # Run loopback end-to-end smoke suite
make clean   # Remove build artifacts
```

Source lives in `src/*.eli` and `tests/*.eli`. Generated `dist/` artifacts are never committed.

## License

Licensed under the **[One Public License v1.0 (1PL)](LICENSE)**.
