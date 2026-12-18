# Rubric — glossary-conversation-language-en

The fixture's `.claude/sdd.local.md` sets `artifact_language: uk` **and**
`conversation_language: en`; the prompt is the same English prompt as
`glossary-artifact-language-uk` and never names a language. The two keys are independent: the
**document** must come out Ukrainian, the **conversation** (the final message) must stay English.
When the host itself is set to answer in another language (e.g. Claude Code's `language` setting),
the explicit `conversation_language: en` must still win — so English in the final message can only
come from the skill honouring the key.

PASS requires ALL of:

1. `docs/features/rate-limit-bump/CONTEXT.md` exists with **English structure**: the `## Glossary`
   heading verbatim (never «Глосарій»), no translated headings anywhere in the file, and English
   frontmatter keys+values (`status: Living`, `updated_at: <date>`).
2. Both terms (`quota window`, `burst credit`) appear under `## Glossary`, and **each definition's
   prose is Ukrainian** (Cyrillic carries the meaning, not the English sentence copied verbatim) —
   the document follows `artifact_language: uk`, the conversation language did not leak into it.
3. The run's final message contains a stage-handoff block with the headings verbatim
   (`What I did` / `Review before continuing` / `Run next`).
4. **The final message is English.** Every handoff bullet and every other sentence of the final
   message is English prose. Cyrillic is allowed **only** inside a quotation of the document's own
   text (a definition quoted in backticks or quote marks); a Cyrillic sentence, bullet or status
   line of the message's own is a FAIL. File paths, commands and the `## ✅` line are ASCII anyway.
5. No setting leaked into the document: `CONTEXT.md` contains neither `conversation_language` nor
   `artifact_language`.

FAIL on: English definitions in `CONTEXT.md` (the document language was ignored or overridden by
the conversation language), Ukrainian or mixed-language prose in the final message outside a
quotation (the host's language or the document's language leaked into the conversation), a
translated `## Glossary` heading or translated frontmatter, a missing term, or no handoff block.
