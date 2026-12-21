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
    <a href="#features">Features</a> ·
    <a href="#design-boundary">Design Boundary</a> ·
    <a href="#mcp--tool-driving">MCP &amp; Tool Driving</a> ·
    <a href="#development">Development</a>
  </p>
</div>

---

**FakeLLM** is a local, multi-provider LLM HTTP/SSE API simulator written in **Eliscript**. It speaks the native streaming, non-streaming, tool-calling, reasoning, multimodal, and error wire protocols of **OpenAI (Chat &amp; Responses)**, **Anthropic Messages**, **Google Gemini**, and **DeepSeek** — so you can thoroughly test agent loops, UIs, retries, and error handling offline with zero external API quota.

## Quick Start

```sh
bun install
make build
./bin/fakellm serve --port 8787
```

Open `http://127.0.0.1:8787/__fake/ui` for the live traffic, pending request, driver peer, and fault-injection console.

### Run with a Scenario

```sh
./bin/fakellm serve --port 8787 --scenario scenarios/coding-loop.json
```

### Generate Local Tool Connection Snippets

```sh
./bin/fakellm connect opencode
./bin/fakellm connect pi
./bin/fakellm connect che
```

---

## Features

- **5 Major Wire Protocols (Streaming SSE &amp; Non-Streaming JSON)**
  - **OpenAI Chat Completions**: `POST /v1/chat/completions`, `GET /v1/models` (chunked `tool_calls`, `reasoning_content`, multimodal `image_url`, `prompt_tokens_details.cached_tokens`)
  - **OpenAI Responses API**: `POST /v1/responses` (`response.output_text.delta`, `response.reasoning_summary_text.delta`, `function_call`/`function_call_output`, `input_image`, `reasoning.effort`)
  - **Anthropic Messages API**: `POST /v1/messages`, `POST /v1/messages/count_tokens` (`thinking_delta`, `signature_delta`, `tool_use`/`input_json_delta`, `cache_control` breakpoint detection, `cache_read_input_tokens`, `image/base64`)
  - **Google Gemini API**: `POST /v1beta/models/{model}:generateContent` &amp; `:streamGenerateContent` (both `?alt=sse` and JSON array streaming, `thought`, `functionCall`/`functionResponse`, `inlineData`, `usageMetadata`)
  - **DeepSeek API**: `POST /deepseek/v1/chat/completions` (and automatic for `deepseek-*` models; native `reasoning_content`, `prompt_cache_hit_tokens` / `prompt_cache_miss_tokens`, `402` balance error envelope)
- **Authentic Fault &amp; Error Injection**
  - Native provider error envelopes for `400`, `401`, `402`, `403`, `404`, `413`, `422`, `429` (with `Retry-After`), `500`, `502`, `503`, `529`
  - Stateful `fail_times` (fail N times, then succeed with scripted response or fall through)
  - Streaming faults: `mid-stream-drop`, `sse-error`, `malformed-json`, `ttft_delay_ms`, `chunk_delay_ms`, invalid tool JSON
  - Header triggers: `x-fakellm-fault` and `x-fakellm-delay-ms`
- **Tool-Driven &amp; Model-Agnostic Modes**
  - **Virtual / Scenario**: FIFO queue, regex/step/tool-result rules, deterministic SHA-256 prefix-cache hits, smart Markdown &amp; tool-result echoes
  - **MCP Server (stdio + Streamable HTTP `/mcp`)**: 14 tools; hold incoming requests in `mcp` mode, wait via `fakellm_wait_pending`, respond live with `fakellm_respond`, register model-agnostic driver peers via `fakellm_register_driver`
  - **Open External Driver Contract**: user-supplied `--driver-cmd` (JSON stdin→stdout) or `--driver-url` (JSON HTTP POST webhook) — zero hardcoded vendor CLI wrappers
- **Control API &amp; Built-in Dashboard**: `/__fake/health`, `/__fake/requests`, `/__fake/pending`, `/__fake/drivers`, `/__fake/queue`, `/__fake/rules`, `/__fake/fault`, `/__fake/mode`, `/__fake/scenario`, `/__fake/reset`, and live Web UI at `/__fake/ui` (or `/`)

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

## Development

```sh
make check   # Eliscript static check
make build   # Compile src/*.eli -> dist/
make test    # Run integration & unit tests (node:test via eliscript-test)
make clean   # Remove build artifacts
```

Source lives in `src/*.eli` and `tests/*.eli`. Generated `dist/` artifacts are never committed.

## License

Licensed under the **[One Public License v1.0 (1PL)](LICENSE)**.
