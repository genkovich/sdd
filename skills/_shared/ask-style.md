# Ask-style — junior-friendly `AskUserQuestion`, in the conversation language

> **Reference-only.** Not a skill. Every skill that calls `AskUserQuestion` reads this for the
> canonical shape of questions and options. The rule: an **option label is the next mechanical
> step the skill takes**, not just a name; the **description explains, in plain words, what will
> happen** — written so a first-year junior can pick correctly without a senior beside them.

> **Volume vs. style.** How **many** questions a Q&A skill asks scales with the interview-depth dial
> (easy asks few, hard asks all — see [`interview-depth.md`](./interview-depth.md)). The **per-question
> explanatory rule below is unchanged at every depth** — even a single easy-level question is glossed
> and explained in full. Depth tunes the count; it never licenses a dry question.

> **Hosts without the tool.** `AskUserQuestion` is a Claude Code mechanism. On GitHub Copilot CLI
> the same question goes through its native `ask_user` tool, one question at a time. On Codex CLI
> and Cursor — and on Copilot when `ask_user` is off — its form is **numbered plain text**: the
> same question, the same options with the same descriptions, one at a time, then stop and wait
> for the answer ([`tool-adapters.md`](./tool-adapters.md)). Everything below applies unchanged:
> same shape, same glosses, same four mandatory elements per option. A missing native tool is
> **never** a reason to skip a question, answer it for the user, or block the stage.

## Interview exception — concise, adaptive questions

For `interview` only, use one substantive question at a time, after reusing known answers.
Ask facts/experience in open text without a recommended answer; the owner knows what happened.
Use two to four meaningful choices for decisions, recommending one only with an evidence-based
reason. Keep the question and tradeoffs concise for experienced engineers; explain unfamiliar
terms or expand when needed. No mandatory 3–4 sentence question or 3–5 sentence descriptions.
Never manufacture alternatives to fill a menu. User corrections update the live decision record.

Use the native host question channel when available, including a free-text question if supported;
otherwise ask in plain text and wait. No response is never consent. The exceptions here override
this file's generic "no one-line descriptions" and mandatory-menu rules only for `interview`.

## The one rule that matters most

**Never ask dryly.** The most common failure is a terse, jargon-dense question — a few words plus acronyms, no context — that forces the user to already know the project to answer. Fix it two ways, every time:

1. **Gloss every technical term inline, on first use** — the plain meaning in parentheses, right there. Not «order by RICE» but «order by RICE — a quick score, Reach × Impact × Confidence ÷ Effort, where higher = more value per unit of work». Not «forces a worktree» but «forces a worktree — a separate working copy of the repo so two agents don't edit the same files». The reader should never have to look a term up to choose.
2. **Spend the words on the WHY and the trade-off**, not the WHAT. A short label is fine; the *description* is where you explain — in plain language — what happens, what you gain and lose, and the hidden catch.

If a question reads like a config dump or a spec excerpt, it's wrong. Write it as if explaining the choice to a capable colleague who just joined and doesn't know your acronyms yet. **More explanation always beats less here** — a long, clear description is a feature, not bloat.

## Shape

- **`question`** — 3–4 sentences in three blocks:
  - **CONTEXT** — why this decision, what scenario to picture, what exactly we're deciding (one sentence with a concrete example).
  - **WHY IT MATTERS** — which quality goal / NFR / spec vector it touches; reversibility (irreversible? multi-module? affects performance / security / UX?); the main trade-off in play.
  - **READ OPTIONS** — a nudge to read the descriptions before choosing.
- **Each option**:
  - `label` — 1–5 words, **action form** = the next mechanical step: «Approve as is», «Edit», «Save as open question», «Drop», «Record as ADR». Add «(Recommended)» to the first option when you recommend it.
  - `description` — 3–5 sentences with four mandatory elements (below).

**The examples in this file show the shape, not the language.** They are written in English so the
file has one language; render every label and description in the **conversation language**
(§Language below). Matching an example's English is never a language choice.

## The four mandatory elements of a `description`

1. **What technically happens** — concrete names: tables / endpoints / files / ADR numbers. Not «modify the API» but «add field `is_active BOOLEAN` to table `members` and a new route in the module's handler».
2. **What you gain / what you lose** — the trade-off in plain words, **every technical term glossed**:
   - not «backfill migration» → «a script that walks every existing row and fills the new field; while it runs the rows are read-locked for writes»
   - not «cursor pagination» → «the client sends the last id it saw so the next page starts after it; avoids `OFFSET`, which slows down on large pages»
   - not «GIN index» → «a special index type that lets you search inside JSON columns, but takes 3–5× more space and writes slower»
3. **The skill's next mechanical step** — «I spawn ADR-NNNN titled X, add a row to the §9 ADR table, the schema is locked for the data-model stage».
4. **Hidden trade-off** — if there's a condition under which the choice breaks («only works if Redis is already in your stack», «in 6 months you'll need downtime for a backfill», «existing users have to re-login»), state it **right in the description**, not in a follow-up. A junior won't see that trigger on their own.

## Language — the conversation language

Everything a skill says to the person is in **one conversation language**. Resolve it **once, at
the start of the run**, and keep it to the end. Never re-decide it mid-run, never mix two.

**Resolve it from configuration only, first match wins:**

1. **`conversation_language` in `.claude/sdd.local.md` holds a language tag** (`en`, `uk`, any
   other tag) → that language. It wins over everything, **including the host's own
   response-language instruction**: a project set to `en` gets English in a session whose host
   says «Always respond in Ukrainian», and the reverse. The reason: the host setting is the
   person's default for every project, the key is the same person's more specific choice for this
   one — so for everything the skill says, the project key overrides the host instruction.
2. **`auto`, the key absent, no settings file, or a file that fails to parse** → the response
   language the host sets. In Claude Code that is the `language` setting; inside the session it
   shows up as an explicit instruction such as «Always respond in <language>».
3. **Neither** → English.

**Never taken from:** the text of the person's messages, the slug or trigger phrase they typed,
pasted content, `artifact_language`, documents already on disk, the language this skill is written
in, or the language of the examples here. Someone who types in Ukrainian on a host with no
language setting still gets English, until they set `conversation_language` or the host's
language.

**What it covers** — everything the skill says to the person:

- the `AskUserQuestion` question, option labels and descriptions (and Copilot CLI's `ask_user`, or
  the numbered plain-text form on Codex CLI / Cursor);
- status lines, refusals, warnings, and the retelling of agent reports;
- the bullets of the stage-handoff block ([`handoff.md`](./handoff.md)).

**What stays verbatim, in any language:**

- the handoff headings (`What I did` / `Review before continuing` / `Run next`) and its `## ✅` line;
- `/sdd:…` commands, file paths, settings keys and values, commit SHAs and messages;
- technical identifiers (ADR, JSONB, JWT, UUID, FK, OpenAPI) — they are names;
- the `(Recommended)` marker;
- glossary roles and domain-invariant **names** (natural-language phrases like «no published
  lessons») — business terms, quoted as the glossary writes them.

**Separate from documents.** The language documents are *written in* is `artifact_language`
([`artifact-language.md`](./artifact-language.md)); code, tests and commit messages are always
English. The two keys never read each other: `artifact_language: uk` with
`conversation_language: en` is English questions about a Ukrainian document. Only `config`
changes either key.

**Before the first word.** A model fixes its reply language with its first words, before it opens
this file. So every `SKILL.md` carries the short form of this rule at its top, stamped from one
source — [`language-preamble.md`](./language-preamble.md). Change this section and that block
together, then run `python3 scripts/sync_shared_blocks.py`.

## Forbidden

- Terse labels in any language that name no next step («OK», «Yes», «Option A», «Reword») — the
  label is the next mechanical step, the description carries the choice.
- One-line descriptions.
- Technical terms without a gloss (UNION, backfill, GIN, cursor, idempotent, transactional…).
- Trade-offs hidden in a follow-up («if you pick this I'll later ask about X, which has complexity Y»).
- Two languages in one run — an English question with options in another language, or a handoff
  whose bullets switch language halfway.
- A conversation language taken from the examples, from `artifact_language`, or from the text of
  the person's messages instead of §Language.

## Counter-example (deprecated) vs correct

```
# DON'T — opaque next step, no gloss
- label: "Approve"
  description: "Apply decision."

# DO — action-form label, description names the concrete step + glossed trade-off
- label: "Approve the JSONB column (→ spawn ADR-0002)"
  description: "One `body` column of type jsonb stores the whole block array as JSON. PROS: a lesson edit is a single UPDATE; a new block type needs no schema migration. CONS: block validation moves to the app layer (the database doesn't know the block types); searching inside body needs a GIN index (a special Postgres index for searching inside JSON — 3–5× the space, slower writes). NEXT STEP: I spawn ADR-0002 with the 3 options considered, add a row to §9, and the schema is locked for the data-model stage. HIDDEN: if you later need to query individual blocks by type, that becomes a JSON-path query on every read."
```

## The 4-state actions, phrased this way (canonical set)

```
- label: "Approve as is"
  description: "I keep the decision verbatim and run the next check (the gate, if this section has one)."
- label: "Edit"
  description: "You give the new wording or value; I regenerate the decision under the new constraint and ask once more (one round — your second answer is final)."
- label: "Save as open question"
  description: "I remove the decision from the section and add a row to the Open-Questions table with an owner and a due (I ask for both next). Without both, the decision becomes a Drop."
- label: "Drop"
  description: "I remove the decision. If it is mandatory, I reframe the options and ask again; if it is optional, I leave it out with no replacement."
```

## Dry → explanatory (worked rewrite)

```
# TOO DRY (jargon-dense, no context — the failure to avoid):
Question: "Prioritize Next by RICE or manual?"
Options:
  - label: "RICE"
    description: "RICE score, ordered desc."
  - label: "Manual"
    description: "Manual order."

# EXPLANATORY (context + why + glossed terms — do this):
Question:
  "How should we decide the ORDER of the not-yet-started ideas in the roadmap's «Next» list?
   This only affects which problem we pick up next — nothing is committed yet, and you can always
   reorder. The trade-off: a scoring formula is more objective but takes a minute per idea; eyeballing
   it is faster but drifts with mood. Read both options below."
Options:
  - label: "Score each idea (Recommended)"
    description: "I rate every Next idea with RICE — a quick score = Reach (how many users it touches) ×
      Impact (how much it moves the needle, 3 down to 0.25) × Confidence (how sure we are, as a %) ÷
      Effort (rough person-weeks). It gives one sortable number per idea, so «Next» orders itself by
      value-per-effort. You can still override any ranking by hand. Costs ~a minute of estimating per idea."
  - label: "Just order them by hand"
    description: "No formula — you (or I) drag the ideas into the order that feels right; row position =
      priority. Faster and fine for a short list, but with many ideas it gets subjective and the order
      tends to drift over time. You can switch to scoring later if the list grows."
```

The dry version is unanswerable without knowing what RICE is; the explanatory version teaches the term in the act of asking and makes the trade-off obvious.

## Why (feedback, 2026-05-23 + reinforced 2026-05-29 + 2026-12-05)

The user is a PM, methodist, or junior dev opening the repo for the first time. Terse questions give them neither the substance of the decision nor the difference between options. Verbatim (2026-05-23): «Треба щоб пояснення були ще більш зрозумілими для людей котрі буквально джуни в розробці». Reinforced (2026-05-29): «при опитуваннях треба більш explanatory запитання і варіанти відповідей, бо зараз клод доволі сухо опитує і багато термінів на короткий текст» — i.e. the dryness + term-density was still happening, so this file now leads with the "never ask dryly / gloss every term" rule above.

2026-12-05 — a school team reported the agent talking to them in their own language and switching to Ukrainian on every `AskUserQuestion`. This file used to pin the question language to Ukrainian, and its examples carried that language into every run whatever the person spoke. «Junior-friendly» is about **clarity** — glossed terms, the trade-off spelled out, the next step named — not about a particular language. The conversation language is now configuration: `conversation_language`, else the host's language setting, else English (§Language above), and the examples here are one language so none of them leaks into a run.
