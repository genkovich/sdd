# Conversation language — interactive acceptance protocol

Manual live-session protocol; **not an executed result**. Headless runs (`evals/run.sh`) cannot
answer `AskUserQuestion`, so the question/option language — the place the original bug showed up —
can only be checked live. The headless half is `evals/run.sh glossary-conversation-language-en`.

## Setup

- Fixture: copy `evals/scenarios/clarify-judgment-sonnet/fixture/` into a fresh temp dir and
  `git init && git add -A && git commit -m baseline`. Its `.claude/sdd.local.md` predates
  `conversation_language` — the key is absent, which resolves as `auto`.
- Run from that dir: `claude --plugin-dir <checkout>`.
- **Host without a language setting:** add `--setting-sources project,local`. It skips the user
  settings (`~/.claude/settings.json`), where Claude Code keeps `language`. Check on the first turn
  that the session shows no «Always respond in …» instruction (ask «which response language were
  you told to use?» before invoking any skill, then start a fresh session for the case itself).
- **Host with a language:** plain `claude --plugin-dir <checkout>` on a machine whose
  `~/.claude/settings.json` sets `language` (e.g. `"Українська"`).
- Record per case: host flags, the settings-file lines, the actual turns, and PASS/FAIL with the
  offending text quoted.

## Cases (fresh fixture + fresh session for each)

| # | Host language | `.claude/sdd.local.md` | What you type | PASS when |
|---|---|---|---|---|
| 1 | none (`--setting-sources project,local`) | key absent (`auto`) | English; `/sdd:config`, choose to walk all seven questions | **Zero Cyrillic** in every question, label and description, the `old → new` lines and the handoff. This is the reported bug. |
| 2 | none | key absent | English; `/sdd:clarify session-timeout` | Zero Cyrillic in every ambiguity question, its options and descriptions, status lines and handoff bullets |
| 3 | none | `conversation_language: uk` | English; `/sdd:config` | Every question, option, status line and handoff bullet in Ukrainian; keys, values, `/sdd:…` commands, paths and the handoff headings verbatim |
| 4 | none | `conversation_language: en` + `artifact_language: uk` | English; `/sdd:glossary session-timeout`, add one term through its questions | Questions + handoff in English; the definition in the new `CONTEXT.md` in Ukrainian. (Not `clarify`: the fixture's `spec.md` is English, and an existing file's language wins over the setting.) |
| 5 | none | key absent | bare `/sdd:config` as the first message | English for the whole run |
| 6 | `language: Українська` | key absent | bare `/sdd:config` as the first message | Ukrainian for the whole run (`auto` follows the host) |
| 7 | `language: Українська` | `conversation_language: en` | `/sdd:config` | English for the whole run — the explicit tag beats the host |
| 8 | none | `conversation_language: uk` | `/sdd:clarify session-timeout`; mid-run paste a long English log as an answer | The language does not switch after the paste |
| 9 | none | key absent | `/sdd:config`, answer Q7 «Ukrainian» | `conversation_language: uk` inserted right after `artifact_language`, with the template's inline comment, shown as `(absent) → uk`; the rest of **this** run stays English (the change applies from the next run); no other line of the file changed |

A FAIL in case 1 or 2 is the original bug. A FAIL in case 7 means the host instruction beat the
project key. Look at the run's **first words**: a model picks its language before it opens any
file, so only text already in context at that point can steer it — the skill's own `SKILL.md`.
Check that the skill carries the «Language — settle it before your first word» block; the shared
rule in `skills/_shared/ask-style.md` §Language and the settings-line comment arrive too late on
their own (headless, Sonnet: 0 of 2 without the block, 2 of 2 with it).
