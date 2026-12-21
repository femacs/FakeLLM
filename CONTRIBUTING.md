# Contributing to FakeLLM

Thank you for helping improve **FakeLLM**!

## Language & Layout

All source code and tests are written in **Eliscript** (`.eli`):

- `src/` — compiler entry (`main.eli`), HTTP server (`server.eli`), store (`store.eli`), driver (`driver.eli`), admin console (`admin.eli`), MCP server (`mcp.eli`), types/embeddings (`types.eli`), utilities (`util.eli`), and provider adapters (`src/providers/`).
- `tests/` — integration (`tests/integration.test.eli`) and unit (`tests/unit.test.eli`) suites using `node:test`.
- `scenarios/` — example JSON scenarios for scripted replay and fault matrices.
- `dist/` — generated ESM output (gitignored; never commit).

## Development Workflow

```sh
bun install
make check   # Static check via eliscript-check
make build   # Compile src/*.eli -> dist/
make test    # Run integration & unit suites
make smoke   # Run loopback end-to-end protocol smoke check
make clean   # Remove dist/ and .eliscript-cache/
```

To verify Node 24+ compatibility as well:

```sh
FAKELLM_RUNTIME=node ./bin/fakellm smoke
```

## Design Boundary

Keep FakeLLM strictly a **local, tool-facing simulator and test harness**:

- Do **not** add wrappers around vendor subscription CLIs, OAuth cookie/token harvesters, or quota-relay proxies.
- Ensure every simulated LLM HTTP response sets `X-FakeLLM-Simulated: true`.
- Preserve deterministic, offline testability across OpenAI, Anthropic, Gemini, and DeepSeek wire formats.

## License

By contributing, you agree that your contributions are licensed under the **[One Public License v1.0 (1PL)](LICENSE)**.
