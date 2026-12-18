# The config interview — seven questions, three calls, 22 of 26 keys

> **Reference-only.** Read by [`../SKILL.md`](../SKILL.md) steps 3 and 5. Every question here is
> phrased per [`../../_shared/ask-style.md`](../../_shared/ask-style.md): in the conversation
> language, action-form labels, every technical term glossed inline, the trade-off spelled out in
> the description. **The wording below is the content contract — render it in the conversation
> language ([`ask-style.md`](../../_shared/ask-style.md) §Language); keys and values stay
> verbatim.** It is written in English so the file has one language, not to pick one.
> Hosts without a native `AskUserQuestion` ask the same questions as **numbered plain text, one at
> a time, stop and wait** — same shape, same glosses, nothing skipped.

## Three standing rules

- **On a repeat run the current value is the first option, marked «(Recommended)»** — so re-running
  `/sdd:config` shows what the project is set to today and changes nothing by accident.
- **Group by decision, not by key.** A person tunes «how strict are the gates», not `gate_vet`.
  One answer therefore writes several keys, and the `old → new` output names each one.
- **When the current state matches no option exactly** — the normal case after a host clamp, or
  after someone hand-edited one key of a bundle — do **not** force it into the nearest option.
  Prepend a «Keep as is» option that spells out the actual current values of that group,
  mark it «(Recommended)», and say in the question text which key is the odd one out. Silently
  re-bundling a hand-edited value back into a preset is the way this skill loses a user's edit.

## Question → keys map

| # | Call | Question (the decision) | Keys it writes |
|---|---|---|---|
| 0 | opening | Stay on defaults, or tune? | none — the fork |
| 1 | 1 | Which tool is this session running in? | none directly; **clamps** `team_mode` · `workflow_mode` · `max_parallel_agents` on a non-Claude host |
| 2 | 1 | Which model tier should the agents run at? | `judgment_model` · `model_test_author` · `model_implementer` · `model_reviewer` · `effort_test_author` · `effort_implementer` · `effort_reviewer` |
| 3 | 2 | How strict should the tests and gates be? | `tdd` · `stop_on_red` · `max_red_retries` · `gate_lint` · `gate_vet` · `require_integration` |
| 4 | 2 | How should tasks execute and commit? | `team_mode` · `workflow_mode` · `max_parallel_agents` · `isolation` · `auto_commit` · `branch_strategy` |
| 5 | 3 | How deeply should the pipeline interview you? | `interview_depth` |
| 6 | 3 | Which language are the documents written in? | `artifact_language` |
| 7 | 3 | Which language do I talk to you in? | `conversation_language` |

**22 keys.** The remaining four — `cmd_test_unit`, `cmd_test_integration`, `cmd_lint`, `cmd_vet` —
are **never asked**. Empty means the command-detection cascade reads the repo's own Makefile,
package scripts and language manifests, which is a better answer than a command pinned once and
left to rot. They stay in the derived list of the step-6 output, named as «left empty for
autodetect».

---

## Q0 — the fork (step 3, before anything is asked)

> **CONTEXT.** `.claude/sdd.local.md` is already on disk with documented defaults, so the pipeline
> works right now — medium-depth interviews, English documents, the conversation in the host's
> language (English if the host sets none), TDD on, opus-tier judgment agents, a commit per task.
> The question is only whether we walk through the settings together and change some of them.
> **WHY IT MATTERS.** Nothing here is irreversible: every key can be changed later by running
> `/sdd:config` again, and each one carries its meaning inline in the file itself, so you can also
> just open it in an editor. The cost of tuning now is about seven questions.
> **READ OPTIONS.**

- **«Keep the defaults» (Recommended)** — I change nothing. `.claude/sdd.local.md` is already in the repo with documented values, and every key in it carries a comment explaining it. The pipeline works right away: medium-depth questions, documents in English, the conversation in your tool's language (English if it sets none), TDD on, a commit after every task. You can come back and tune it any time with the same `/sdd:config`.
- **«Walk the seven questions»** — I ask seven grouped questions and, after each answer, patch the matching keys and show `old → new`. The groups: tool confirmation, model tier, test and gate strictness, execution and commit mode, interview depth, document language, conversation language. Your comments and any unknown keys in the file stay untouched. Takes a few minutes.

---

## Call 1 — the ground the rest stands on

### Q1 — host confirmation

> **CONTEXT.** Two pipeline settings work only in Claude Code: `team_mode` (an agent team through
> `TeamCreate`) and `workflow_mode` (a dynamic `Workflow` that runs independent tasks in parallel).
> Codex CLI, Cursor and GitHub Copilot CLI have neither mechanism, so the engine there always runs
> sequentially with a single agent. **WHY IT MATTERS.** Written as enabled on a host that lacks
> them, these settings look like they work but behave differently — and the person finds out only
> at `implement`. So we confirm the tool explicitly. Here is what I saw: `<list the signals from
> detection.md and what each points at; when the traces conflict, name the conflict directly>`.
> **READ OPTIONS.**

- **«Claude Code»** — I keep the execution-mode question (Q4) in full: the agent team, Workflow and parallelism above 1 are all available. Nothing is clamped.
- **«Codex CLI»** — I clamp `team_mode: false`, `workflow_mode: off`, `max_parallel_agents: 1` and say so on its own line in the «derived, not asked» list. This is not a loss: sequential single-agent TDD is the documented baseline both modes degrade to anyway. The rest of the questions stay the same.
- **«Cursor»** — The same as Codex: the same three keys clamped for the same reason, the rest of the questions unchanged.
- **«GitHub Copilot CLI»** — The same as Codex, whether SDD came in as the plugin (`/sdd:config`) or through the script (`sdd-config`): the same three keys clamped for the same reason, the rest of the questions unchanged.

### Q2 — model tier

> **CONTEXT.** The pipeline runs two kinds of agents. Executors (`test-author`, `implementer`)
> write tests and code. Judges (`reviewer`, `critic`, `devils-advocate`, `strategist`, `analyst`)
> evaluate: they hunt for holes in the spec, review diffs, attack the idea. One key,
> `judgment_model`, sets the model tier for all five judges at once, and `model_<role>` sets it for
> each executor separately. **WHY IT MATTERS.** I ask directly because the session cannot see which
> models your account has: a blind pick would give a setting that fails on the very first dispatch.
> If the chosen model turns out to be unavailable, the dispatch retries once on `inherit` (the
> current session's model) and does not block the stage. **READ OPTIONS.**

- **«Judges on opus, executors on sonnet» (Recommended)** — The default: `judgment_model: opus`, `model_test_author` and `model_implementer` on `sonnet`, `model_reviewer` on `opus`. The logic is simple: judgment pays for a stronger model, mechanically writing a test doesn't. Effort (`effort_*`) stays `medium` for the executors and `high` for the reviewer, and on large features (L/XL) the engine raises the executors to `high` on its own. The `opus` default here is a floor, not a pin: if the session runs on a stronger tier, the judges go to `inherit` instead of being silently downgraded.
- **«Everything on sonnet»** — `judgment_model: sonnet` plus all three `model_*` on `sonnet`. This is the supported path for accounts without Opus access: the pipeline runs end to end, and reviews get somewhat shallower. Cheaper and faster. If you have no Opus, pick this rather than the default — you see the real tier up front instead of through a fallback.
- **«Inherit the session model»** — `judgment_model` and all three `model_*` become `inherit`: every agent runs on whatever model the session runs on. The `effort_*` keys are **not changed**: `inherit` is not in their value set (`low | medium | high | xhigh | max` or a number), so they stay as they were — this is named in the «derived, not asked» list. The simplest option when you don't want to think about tiers at all, and the most predictable in cost. The downside: the judges lose their separate lever, so a review can no longer be stronger than the rest of the work.
- **«Judges on fable»** — `judgment_model: fable` raises all five judges to the Fable tier; the executors stay on `sonnet`. Worth it when what hurts is specifically the quality of reviews and spec critique. Needs the account to have this tier, otherwise the dispatch falls back once to `inherit`.

---

## Call 2 — how the work is actually done

### Q3 — strictness and gates

> **CONTEXT.** After every task the engine runs the gate: unit tests, integration tests (if a
> Docker daemon answers), lint (a style check) and vet (static analysis that catches suspicious
> constructs without running the code). On top of that is the TDD cycle itself: a red test first,
> then the minimal code that turns it green. **WHY IT MATTERS.** Stricter gates catch more, but
> every extra tier adds time per task and can block work in a repo where lint isn't set up yet.
> A gate whose command isn't found is skipped on its own, without failing. **READ OPTIONS.**

- **«Full gates, stop on red» (Recommended)** — `tdd: true`, `stop_on_red: true`, `max_red_retries: 3`, `gate_lint: true`, `gate_vet: true`, `require_integration: auto`. The test is written first; if it is still red after three attempts, the run stops and you see the problem right away. Integration tests run when Docker answers and are silently skipped when it doesn't. This is the default, and in most repos there is no reason to change it.
- **«Don't stop on red»** — The same, but `stop_on_red: false`. A task that stays red is dropped, its dependents are blocked automatically, and the other branches of the DAG keep going. Useful on a long overnight run, where finishing 8 tasks out of 10 beats stalling on the second. The downside: at the end you have to read the report carefully, because part of the work is not done.
- **«Light gates»** — `gate_lint: false`, `gate_vet: false`, `require_integration: never`, the rest as in the default. Only unit tests remain. Makes sense in a repo where lint and static analysis aren't set up yet and every run would otherwise pour out noise. The price is plain: style and static errors get caught by review, not by the gate.
- **«No TDD»** — `tdd: false`: the engine writes the code straight away, with no red test first. Faster, but you lose the safety net — the red test is what proves the test really checks what it should rather than passing by accident. I'll warn about it in the banner every time. Pick it only if tests in this repo are written some other way.

### Q4 — execution and commits

> **CONTEXT.** `implement` takes `tasks.json`, builds the dependency graph and executes the tasks.
> It can run sequentially with one agent, as an agent team (`team_mode`), or as a dynamic Workflow
> that runs independent branches in parallel. Parallel agents each work in their own git worktree —
> a separate working copy of the repo, so two of them never edit the same files. **WHY IT
> MATTERS.** Parallelism saves time on a wide graph and gains nothing on a narrow one, and it
> always makes the log harder to read. Commit granularity decides how finely you can roll the work
> back later.
> `<on a non-Claude host: the first two options are unavailable — say so directly and make
> «Strictly sequential, one stream» the first option, marked «(Recommended)», because that is the
> actual state after the clamp>` **READ OPTIONS.**

- **«Let the engine decide, one commit per task» (Recommended)** — `team_mode: false`, `workflow_mode: auto`, `max_parallel_agents: 3`, `isolation: worktree`, `auto_commit: per_task`, `branch_strategy: feature`. This is the default, and the name is literal: the mode is picked from the shape of the graph. A narrow chain of tasks runs sequentially, but **a wide independent graph runs as a Workflow and really does start up to three agents at once**, each in its own worktree under `.worktrees/`. If you want a guaranteed single stream, that is «Strictly sequential, one stream» below, not this one. Every task closes with its own commit carrying the `SDD-Task` and `SDD-AC` trailers, and the work happens on a separate feature branch.
- **«Agent team»** — `team_mode: true`: `test-author` → `implementer` → `reviewer` over the graph, coordinated through a shared task list, one worktree per agent. The fastest mode on a large feature with many independent tasks. The downside: the log gets harder to read, and on a narrow graph there is no gain at all. Works only in Claude Code.
- **«Strictly sequential, one stream»** — `team_mode: false`, `workflow_mode: off`, `max_parallel_agents: 1`, `isolation: inplace`: one working copy, no worktrees, tasks one after another, no exceptions. The easiest to read and debug, slower on a wide graph. It is also what a non-Claude host is clamped to, so on Codex, Cursor and Copilot CLI this option describes the real behaviour rather than a choice. Pick it when you want to see exactly one stream of work.
- **«Leave commits to me»** — `auto_commit: off` plus the defaults for the rest: the engine writes code and runs the gates but commits nothing. The document stages (`specify`, `design`, `tasks` and the rest) also stop committing their documents and only print ready-to-run commands in the handoff. You decide what to commit and how. The downside: the `SDD-Task` / `SDD-AC` trailers disappear, and they are what the «acceptance criterion → commit» traceability is built from later.

---

## Call 3 — the three keys people change most often

### Q5 — interview depth

> **CONTEXT.** The depth dial decides how many questions `specify`, `clarify` and `design` ask,
> and how much they decide on their own. At `easy` a skill takes sensible defaults and records them
> in an assumptions ledger you veto in one move; at `hard` it walks every decision and shows the
> trade-off each time. **WHY IT MATTERS.** It is the most noticeable setting in daily work, and it
> removes nothing from coverage: every acceptance criterion stays mandatory at every level, only
> the number of questions changes. The value here is a default you can always override on the spot
> with the `--depth=` argument. **READ OPTIONS.**

- **«Medium» (Recommended)** — `interview_depth: medium`. The skill walks every real decision but doesn't belabour the obvious: typically 3–5 questions per stage. It asks about the genuine forks, takes conventional defaults itself and names them. The balance most people work with.
- **«Easy»** — `interview_depth: easy`. I ask only what can't be inferred from context; the rest I decide myself and collect in an assumptions ledger you review as one block at the end. The fastest pass. The risk is plain: an assumption you didn't notice in the list travels on into the spec.
- **«Deep»** — `interview_depth: hard`. I walk every decision, bring each trade-off to the surface, and on `specify` run the full set of ideation agents (market researcher, strategist, analyst, devil's advocate). The most thorough result and the longest dialogue. Worth it on a feature where a mistake is expensive.

### Q6 — document language

> **CONTEXT.** `artifact_language` sets the language the **prose** of pipeline documents is written
> in: the spec, the architecture document, ADRs, the data model, tasks, the test plan, reviews, the
> changelog. The structure always stays English — section headings, frontmatter keys, verdicts,
> tracker states, Mermaid keywords, the machine fields of `tasks.json` and `openapi.yaml`. It does
> not change the language I talk to you in — that is Q7. **WHY IT MATTERS.** This is a choice for
> the people who will read these documents, not for the tools. The override rule is simple: an
> existing file's language always wins over the setting, and a new file follows its neighbours in
> its feature folder — nothing already written is ever translated after the fact. **READ OPTIONS.**

- **«English» (Recommended)** — `artifact_language: en`. All prose in English. The default, and the right choice if anyone outside a Ukrainian-speaking team will read the documents, or if the repo is already in English.
- **«Ukrainian»** — `artifact_language: uk`. Prose in Ukrainian: paragraphs, table cells, diagram labels, the text fields of `tasks.json`. Section headings, machine tokens and keys stay English, so everything the skills and validators read keeps working unchanged. Pick it when a Ukrainian-speaking team reads the specs.
- **«Other language»** — The key accepts any language tag, not just `en` and `uk`. Tell me which one and I'll write it. The same rules apply: the prose switches, the structure stays English.

### Q7 — conversation language

> **CONTEXT.** `conversation_language` sets the language every skill talks to you in: the
> questions and their options, status lines, refusals, retold agent reports, and the bullets of the
> handoff at the end of each stage. Commands (`/sdd:…`), file paths, identifiers and the handoff
> headings stay as they are in any language. It is independent of Q6 — English questions about
> Ukrainian documents, or the reverse, is a valid pair. **WHY IT MATTERS.** The language comes from
> configuration only and is never guessed from what you type: a language tag here wins over
> everything, `auto` follows the response language your tool is set to (in Claude Code, the
> `language` setting), and with neither it is English. A guess drifts — one pasted English log and
> the questions would switch language mid-run. The answer applies **from the next skill run**: this
> run keeps the language it started in. **READ OPTIONS.**

- **«Follow the host (auto)» (Recommended)** — `conversation_language: auto`. From the next run, I talk to you in the language your tool is set to answer in — in Claude Code that is the `language` setting; with none set, English. The default, and the right choice when your tool's language is already the one you want: one place to change it for every project. The catch: on a host with no language setting you get English even if you write to me in another language — then pick one of the explicit options below.
- **«English»** — `conversation_language: en`. From the next run, every question, status line and handoff is in English, whatever your tool's own language setting says — a language tag here wins over the host. Pick it when the team works in English, or when your tool is set to a language you don't want for this project.
- **«Ukrainian»** — `conversation_language: uk`. From the next run, everything I say to you is in Ukrainian — even on a host with no language setting, and even when you type in English. Keys, commands, paths and handoff headings stay verbatim. Pick it when you want Ukrainian regardless of your tool's setting.
- **«Other language»** — The key accepts any language tag (`de`, `pl`, `es`, …). Tell me which one and I'll write it. The same rules apply: a tag here wins over the host's setting, and commands, paths and identifiers stay verbatim.

On a repeat run the standing rule applies here too: the current value goes first, marked
«(Recommended)». In a file created before this key existed, the confirmed value is inserted after
`artifact_language` with the template's comment, per
[`settings-file.md`](../../_shared/settings-file.md) §Editing an existing file.
