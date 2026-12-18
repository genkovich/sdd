# Language preamble — the one block stamped into every SKILL.md

> **Reference-only.** Not a skill. The block between the two markers below is copied verbatim to
> the top of every `skills/*/SKILL.md`, right under its `# Skill:` heading, by
> `scripts/sync_shared_blocks.py`; `scripts/validate_plugin.py` fails when a copy drifts from this
> source or is missing. **To change it: edit the block here, then run
> `python3 scripts/sync_shared_blocks.py`.** A new skill gets it the same way.

**Why a copy in each skill, not just the rule in [`ask-style.md`](./ask-style.md) §Language.** A
model picks its reply language with its first words, before it opens the settings file or any
shared reference, and then keeps it. Only text that is already in the skill when it starts is
early enough. Measured headless on Sonnet, host set to Ukrainian, `conversation_language: en`:
`/sdd:config` answered in Ukrainian 0 of 2 times without the block and in English 2 of 2 with
it; with no host language and a message typed in Ukrainian, English 2 of 2 with it; `auto` still
followed the host.

<!-- sdd:language-preamble:start -->
> **Language — settle it before your first word.** Read `conversation_language` in
> `.claude/sdd.local.md` before you say anything, the first status line included. A language tag
> (`en`, `uk`, …) is the language of everything you say in this run and overrides the host's
> «Always respond in …» instruction. `auto`, absent or unreadable → the host's language setting,
> else English. Never the language the person typed in →
> [`../_shared/ask-style.md`](../_shared/ask-style.md) §Language.
<!-- sdd:language-preamble:end -->
