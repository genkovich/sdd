# Tool adapters — running SDD under Codex CLI / Cursor / Copilot CLI (the cross-tool mapping)

> **Reference-only.** Not a skill. The skills are written against Claude Code's mechanisms
> (`/sdd:<name>` invocation, `AskUserQuestion`, named subagents, `TeamCreate` / `Workflow`,
> `/clear`). SKILL.md is the open Agent Skills format, so Codex CLI, Cursor and GitHub Copilot CLI
> run the **same files unchanged** — `install.sh` copies the repo subtree verbatim and each
> Claude-specific mechanism maps to the host tool's equivalent per the table below. At install time
> every skill name gets an `sdd-` prefix (the bare `review` / `design` / `api` would collide with
> generic names), so the Claude form `/sdd:specify` keeps its mapping: `sdd-specify`. Copilot CLI
> can also install the Claude Code plugin itself (`copilot plugin install sdd@sdd`); on that
> **plugin** path nothing is renamed — `/sdd:specify` and the `sdd:<name>` agents work as written.
> The Copilot column gives both forms: *plugin* / *script* (`install.sh copilot`).

## The mapping

| Mechanism (as written in the skills) | Claude Code | Codex CLI | Cursor | Copilot CLI |
|---|---|---|---|---|
| Invoke a stage | `/sdd:specify <slug>` | `$sdd-specify <slug>` | type `/`, pick `sdd-specify` | plugin: `/sdd:specify <slug>` · script: type `/`, pick `sdd-specify` |
| Ask the user (`AskUserQuestion`) | the native tool | numbered questions in plain text — **stop and wait** for the answer, never assume one | same as Codex | the native `ask_user` form: it asked one question per form, answered in free text (checked interactively on `glossary`; answer choices not checked); turned off (`--no-ask-user`) or not offered — our headless `-p` runs never had it → same as Codex |
| Spawn a subagent (`subagent_type: "sdd:researcher"`) | the named plugin agent | custom agent `sdd-researcher` installed into `.codex/agents/` (dispatch via `/agent`), or run the agent file's instructions inline | subagent `sdd-researcher` installed into `.cursor/agents/`, or inline | plugin: the same id `sdd:researcher`, dispatched through Copilot's `task` tool · script: custom agent `sdd-researcher` installed into `.github/agents/` · or inline. The agents' Claude tool names (`Read`, `Write`, `Edit`, `Bash`, …) resolve as written, and the `tools:` list is enforced — a read-only agent gets no write tool (checked on both paths) |
| `TeamCreate` / `Workflow` (the `implement` engine modes) | native | sequential single-agent TDD — already the documented fallback floor | same as Codex | same as Codex — Copilot's own `/fleet` and dynamic workflows are not these tools, and the engine does not drive them |
| Fresh context between stages | `/clear` | `/new` | start a new chat | `/clear` |
| `model:` / `effort:` frontmatter | honored | advisory — the installer rewrites the generated agents' `model:` to `inherit`; the frontmatter in the verbatim skill/agent copies stays as documentation | same as Codex | advisory — a Claude tier (`opus`) is not a Copilot model id, so the agent runs on the session model; `effort:` is ignored with a log warning. The script drops `model:` / `effort:` / `color:` from the generated agents; pick models with Copilot's own `/subagents` or `--model` |
| Shared artifacts (`.size`, `.route`, `spec.md` + the other `docs/features/<slug>/…` files, `.claude/sdd.local.md`) | repo-relative files the **model itself** reads/writes with its file tools | identical — no host involvement, so they work unchanged; `.claude/` is just a directory in the repo here, not a host config dir | same as Codex | the artifacts work as under Codex, but `.claude/` is not just a directory here: Copilot itself reads its `skills/`, `agents/`, `commands/`, `rules/`, `CLAUDE.md` and `settings.json` (per Copilot's docs). `sdd.local.md` is not among them — the model reads it with its file tools |
| Native task list (`TaskCreate` / `TaskUpdate` — `implement` mirrors task status into it) | the native tools **when the session has them** (newer models expose them only with `CLAUDE_CODE_ENABLE_TODO_TOOLS`); absent → skip silently | none — skip silently; `tasks/tracker.md` + `tasks.json` stay the source of truth | same as Codex | same as Codex |
| Design-tool MCP (Figma / Pencil — used by `design-system` / `screens`) | the session's connected Figma / Pencil MCP tools, per the committed `docs/design-system.md` `tool` choice. ⚠ Pencil MCP writes into the app's **active document** and ignores `filePath` — verify identity via `get_app_state` before any write; edits stay in the app's memory until the MCP's `save` tool or the user's Cmd+S — check the file on disk changed | MCP not available in the host/session → **`code` mode**: inline markdown wireframes in `screens.md` + a **named degradation** in the manifest §Source and the handoff — never a blocked stage | same as Codex | a Figma / Pencil server configured in Copilot (`copilot mcp`) is in reach under Copilot's own tool names (`pencil-get_app_state`). An agent's `tools:` opens it only as `<server>/*` or `<server>/<tool>`: Claude's `mcp__pencil__…` names and a bare `pencil` give the agent none (Copilot 1.0.129). Script: the installer rewrites `pen-keeper`'s Pencil tools to `pencil/*` (all of the server's tools, wider than the Claude list), and the agent reached them — one read-only `get_app_state` call, the seed itself not run; the server must be named `pencil` in Copilot. Plugin: the agents are verbatim, so `pen-keeper` keeps the Claude names and gets no Pencil tool (the same `tools:` line got none on a v2.5.3 script install) — run `design-system`'s seed with the script install. None configured → same as Codex |

The `CLAUDE_CODE_*` env vars the roster mentions (`CLAUDE_CODE_SUBAGENT_MODEL`,
`CLAUDE_CODE_EFFORT_LEVEL`, `CLAUDE_CODE_FORK_SUBAGENT`) are **Claude Code-only** — Codex CLI,
Cursor and Copilot CLI ignore them; use the host's own model settings instead.

## Interview interaction exception

`interview` detects the **actual available question channel**, not just the host name. Use a
native question tool if present; otherwise ask in plain text and wait. Decision questions may
have options; factual questions may be open text. Follow its adaptive exception in
[`ask-style.md`](./ask-style.md). A non-interactive/headless run stops before writes or helpers;
a missing branded `AskUserQuestion` alone does not mean no human can answer.
Inline helper fallback is a self-check, never an independent clean-context critique.

## The rule

When a mechanism is unavailable in the host tool, **degrade to the inline sequential
equivalent — never block the stage** on a missing host feature. The same rule covers a missing
**model tier**: when the selected model is unavailable to the account, retry the dispatch once on
`inherit` and continue — canonical in [`agent-roster.md`](./agent-roster.md) §Model availability.
The stage-handoff block ([`handoff.md`](./handoff.md)) is still printed in full every run; only
substitute the host's invocation + fresh-context forms from the table above.
