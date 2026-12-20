#!/usr/bin/env bash
# SDD installer for Codex CLI, Cursor and GitHub Copilot CLI (Claude Code installs natively
# via /plugin; Copilot CLI can also install the plugin itself — see README).
#
# SKILL.md is the open Agent Skills format, so every target runs the repo's skills unchanged.
# The script copies the skills/ + agents/ subtree VERBATIM under <skills-root>/sdd/ (the
# relative cross-links between skills, _shared/ and agents/ keep resolving by construction),
# prefixes every skill name with `sdd-` (the bare review/design/api would collide with
# generic names), and generates the host tool's functional agents from agents/*.md.
# How each Claude-specific mechanism maps: skills/_shared/tool-adapters.md.
#
# Usage:
#   install.sh <codex|cursor|copilot|claude> [--global] [--prefix DIR] [--ref REF] [--src DIR] [--uninstall]
#
#   codex | cursor | copilot   target tool (claude just prints the native /plugin commands)
#   --tool TOOL      the same target tool, named form — `--tool codex` == `codex`
#   --global         install under $HOME instead of the current directory
#                    (copilot: the personal dirs under $COPILOT_HOME, default ~/.copilot)
#   --prefix DIR     install under DIR (overrides --global and $PWD; mainly for testing)
#   --ref REF        git ref of genkovich/sdd to download (default: main)
#   --src DIR        install from a local checkout instead of downloading
#   --uninstall      remove a previous install from the chosen prefix and exit
#
# Dependencies: curl + tar (download mode); python3 only for Codex custom agents (optional —
# without it the skills still install and agent dispatch degrades to inline).

set -euo pipefail

REPO="genkovich/sdd"

log()  { printf '%s\n' "$*"; }
warn() { printf 'warning: %s\n' "$*" >&2; }
die()  { printf 'error: %s\n' "$*" >&2; exit 1; }

usage() {
  sed -n '2,25p' "$0" | sed 's/^# \{0,1\}//'
}

TOOL=""
PREFIX=""
PREFIX_GIVEN=0
GLOBAL=0
REF="main"
SRC=""
UNINSTALL=0

while [ $# -gt 0 ]; do
  case "$1" in
    codex|cursor|copilot|claude) TOOL="$1" ;;
    --tool)
      shift
      case "${1:?--tool needs codex|cursor|copilot|claude}" in
        codex|cursor|copilot|claude) TOOL="$1" ;;
        *) usage; die "--tool must be codex, cursor, copilot or claude (got: $1)" ;;
      esac
      ;;
    --global)    GLOBAL=1 ;;
    --prefix)    shift; PREFIX="${1:?--prefix needs a directory}"; PREFIX_GIVEN=1 ;;
    --ref)       shift; REF="${1:?--ref needs a git ref}" ;;
    --src)       shift; SRC="${1:?--src needs a directory}" ;;
    --uninstall) UNINSTALL=1 ;;
    -h|--help)   usage; exit 0 ;;
    *) usage; die "unknown argument: $1" ;;
  esac
  shift
done

[ -n "$TOOL" ] || { usage; die "missing target tool: codex | cursor | copilot | claude"; }

if [ "$TOOL" = "claude" ]; then
  cat <<'EOF'
SDD installs natively in Claude Code — run inside a Claude Code session:

  /plugin marketplace add genkovich/sdd
  /plugin install sdd@sdd
EOF
  exit 0
fi

if [ -z "$PREFIX" ]; then
  if [ "$GLOBAL" = 1 ]; then PREFIX="$HOME"; else PREFIX="$PWD"; fi
fi

case "$TOOL" in
  codex)  SKILLS_ROOT="$PREFIX/.agents/skills"; AGENTS_DIR="$PREFIX/.codex/agents" ;;
  cursor) SKILLS_ROOT="$PREFIX/.cursor/skills"; AGENTS_DIR="$PREFIX/.cursor/agents" ;;
  copilot)
    # A project reads .github/{skills,agents}; the personal dirs are $COPILOT_HOME/{skills,agents}
    # (default ~/.copilot), so --global here is not a dot-dir of $HOME itself. --prefix still wins
    # over --global, as for the other targets — even --prefix "$HOME".
    if [ "$GLOBAL" = 1 ] && [ "$PREFIX_GIVEN" = 0 ]; then
      SKILLS_ROOT="${COPILOT_HOME:-$HOME/.copilot}/skills"; AGENTS_DIR="${COPILOT_HOME:-$HOME/.copilot}/agents"
    else
      SKILLS_ROOT="$PREFIX/.github/skills"; AGENTS_DIR="$PREFIX/.github/agents"
    fi
    ;;
esac

# Remove only the agent files this script generates: one per agents/<name>.md in the given trees
# (the agents/ copy it installed, or the source on a rollback). Never a bare sdd-* glob — for
# copilot the agents dir is the repo's shared, committed .github/agents/.
remove_agents() {
  local dir f n
  for dir in "$@"; do
    [ -d "$dir" ] || continue
    for f in "$dir"/*.md; do
      [ -e "$f" ] || continue
      n="$(basename "$f" .md)"
      rm -f "$AGENTS_DIR/sdd-$n.toml" "$AGENTS_DIR/sdd-$n.md" "$AGENTS_DIR/sdd-$n.agent.md"
    done
  done
}

# --- idempotent clean (also the uninstall path) ------------------------------------------
remove_agents "$SKILLS_ROOT/sdd/agents"
rm -rf "${SKILLS_ROOT:?}/sdd"

if [ "$UNINSTALL" = 1 ]; then
  log "uninstalled sdd ($TOOL) from $SKILLS_ROOT/sdd and $AGENTS_DIR"
  exit 0
fi

# --- resolve the source tree -------------------------------------------------------------
# cleanup also rolls back a PARTIAL install: if the script dies after the copy started but
# before the summary (INSTALL_DONE=1), the half-copied tree + generated agents are removed —
# the prefix is left clean, not with a silently broken install.
CLEANUP_DIR=""
INSTALL_DONE=0
cleanup() {
  if [ "$INSTALL_DONE" != 1 ]; then
    # the agent names come from the trees, so remove the agents before the trees go
    if [ -n "$SRC" ]; then
      remove_agents "$SKILLS_ROOT/sdd/agents" "$SRC/agents"
    else
      remove_agents "$SKILLS_ROOT/sdd/agents"
    fi
    rm -rf "${SKILLS_ROOT:?}/sdd"
  fi
  if [ -n "$CLEANUP_DIR" ]; then rm -rf "$CLEANUP_DIR"; fi
}
trap cleanup EXIT

if [ -z "$SRC" ]; then
  command -v curl >/dev/null 2>&1 || die "curl is required to download $REPO"
  command -v tar  >/dev/null 2>&1 || die "tar is required to unpack $REPO"
  CLEANUP_DIR="$(mktemp -d)"
  log "downloading ${REPO}@${REF} …"
  curl -fsSL "https://codeload.github.com/${REPO}/tar.gz/${REF}" \
    | tar -xz --strip-components=1 -C "$CLEANUP_DIR" \
    || die "download/unpack of ${REPO}@${REF} failed — check the ref exists (e.g. --ref main or a release tag like v1.9.2) and your network"
  SRC="$CLEANUP_DIR"
fi

[ -f "$SRC/skills/specify/SKILL.md" ] \
  || die "source $SRC does not look like the sdd repo (skills/specify/SKILL.md missing)"

# --- collision check: a marketplace install would list every skill twice ------------------
# `codex plugin marketplace add` registers the ORIGINAL names ($specify); this script installs
# the sdd- prefixed copies. Both at once → a doubled skill list. Warn, don't block (README:
# "pick one of the two paths").
if [ "$TOOL" = "codex" ] && [ -f "$HOME/.codex/config.toml" ] \
   && grep -q 'plugins."sdd@' "$HOME/.codex/config.toml" 2>/dev/null; then
  warn "a marketplace install of sdd is already registered in ~/.codex/config.toml — adding the script install too will list each skill twice (\$specify AND \$sdd-specify); pick one path (see README), or remove the marketplace plugin"
fi
# Copilot CLI reads its own project/personal skill dirs AND .agents/skills/ (where the codex
# target writes), so a Copilot plugin install (`copilot plugin install sdd@sdd`, unprefixed
# /sdd:specify) plus either script install doubles Copilot's list. Two script installs do not:
# Copilot keeps one skill per name.
copilot_home="${COPILOT_HOME:-$HOME/.copilot}"
if { [ "$TOOL" = "copilot" ] || [ "$TOOL" = "codex" ]; } \
   && ls -d "$copilot_home"/installed-plugins/*/sdd >/dev/null 2>&1; then
  warn "a Copilot CLI plugin install of sdd is already present in $copilot_home/installed-plugins — adding the script install too makes Copilot list each skill twice (/sdd:specify AND sdd-specify); pick one path (see README), or run: copilot plugin uninstall sdd@sdd"
fi

# --- copy the subtree verbatim: <skills-root>/sdd/{skills,agents} ------------------------
mkdir -p "$SKILLS_ROOT/sdd"
cp -R "$SRC/skills" "$SKILLS_ROOT/sdd/skills"
cp -R "$SRC/agents" "$SKILLS_ROOT/sdd/agents"

# --- rename pass: frontmatter `name: <base>` → `name: sdd-<base>` ------------------------
# The repo validator guarantees the exact line `name: <dirname>` AND that every skill dir name
# matches [a-z0-9-]+ (no BRE metacharacters), so interpolating $base into the sed pattern is
# safe on both GNU and BSD sed. A new skill with ./_+ etc. in its dir name would break this —
# the validator rejects it first.
n_skills=0
for skill_md in "$SKILLS_ROOT"/sdd/skills/*/SKILL.md; do
  base="$(basename "$(dirname "$skill_md")")"
  tmp="${skill_md}.tmp"
  sed "s/^name: ${base}\$/name: sdd-${base}/" "$skill_md" > "$tmp"
  grep -q "^name: sdd-${base}\$" "$tmp" \
    || die "rename failed for $skill_md (expected the exact line 'name: ${base}')"
  mv "$tmp" "$skill_md"
  n_skills=$((n_skills + 1))
done

# --- functional agents per tool -----------------------------------------------------------
# (the verbatim copies under sdd/agents/ stay as documentation the skills cross-link)
mkdir -p "$AGENTS_DIR"
n_agents=0

if [ "$TOOL" = "cursor" ]; then
  for agent_md in "$SRC"/agents/*.md; do
    n="$(basename "$agent_md" .md)"
    out="$AGENTS_DIR/sdd-${n}.md"
    # rewrite two frontmatter lines only: the name (prefix) and the model (host-agnostic)
    sed -e "1,/^---\$/ s/^name: ${n}\$/name: sdd-${n}/" \
        -e "1,/^---\$/ s/^model: .*/model: inherit/" \
        "$agent_md" > "$out"
    grep -q "^name: sdd-${n}\$" "$out" \
      || die "agent rewrite failed for $agent_md (expected the exact line 'name: ${n}')"
    n_agents=$((n_agents + 1))
  done
elif [ "$TOOL" = "copilot" ]; then
  for agent_md in "$SRC"/agents/*.md; do
    n="$(basename "$agent_md" .md)"
    out="$AGENTS_DIR/sdd-${n}.agent.md"
    # Frontmatter only: prefix the name; drop model (a Claude tier name, not a Copilot model id —
    # without it the agent runs on the session model) and effort/color (Copilot ignores both with
    # an "unknown field" warning). Copilot maps Read/Grep/Glob/Bash/… in `tools:` itself, but not
    # Claude's MCP names (`mcp__<server>__<tool>`): an agent listing those gets no MCP tool at all.
    # Copilot 1.0.129 opened a server's tools for `<server>/*` (and `<server>/<tool>`), not for the
    # bare `<server>`. So each `mcp__<server>__<tool>` entry becomes `<server>/*` (deduplicated,
    # order kept). That works when the server is named the same in Copilot as in Claude Code.
    sed -e "1,/^---\$/ s/^name: ${n}\$/name: sdd-${n}/" \
        -e "1,/^---\$/ {/^model: /d; /^effort: /d; /^color: /d;}" \
        "$agent_md" \
      | awk '
          NR == 1 && $0 == "---" { fm = 1; print; next }
          fm && $0 == "---" { fm = 0; print; next }
          fm && /^tools:/ && /mcp__/ {
            n = split(substr($0, 7), items, ",")
            line = ""
            for (i = 1; i <= n; i++) {
              t = items[i]
              sub(/^[ \t]+/, "", t)
              sub(/[ \t]+$/, "", t)
              if (t == "") continue
              if (substr(t, 1, 5) == "mcp__") {
                s = substr(t, 6)
                j = index(s, "__")
                if (j > 1) t = substr(s, 1, j - 1) "/*"
              }
              if (t in seen) continue
              seen[t] = 1
              line = line (line == "" ? "" : ", ") t
            }
            print "tools: " line
            next
          }
          { print }
        ' > "$out"
    grep -q "^name: sdd-${n}\$" "$out" \
      || die "agent rewrite failed for $agent_md (expected the exact line 'name: ${n}')"
    n_agents=$((n_agents + 1))
  done
else # codex: generate .codex/agents/sdd-<name>.toml (needs python3 — folded YAML description)
  if command -v python3 >/dev/null 2>&1; then
    python3 - "$SRC/agents" "$AGENTS_DIR" <<'PYEOF'
import functools
import json
import sys
from pathlib import Path

dumps = functools.partial(json.dumps, ensure_ascii=False)
src, dst = Path(sys.argv[1]), Path(sys.argv[2])
for md in sorted(src.glob("*.md")):
    text = md.read_text()
    if not text.startswith("---"):
        sys.exit(f"{md}: no frontmatter")
    end = text.find("\n---", 3)
    block = text[3:end].strip("\n")
    body = text[end + 4 :].lstrip("\n")

    # parse the scalar keys + the folded `description: >` block (no yaml module in stdlib)
    fm, desc_lines, in_desc = {}, [], False
    for line in block.splitlines():
        if in_desc:
            if line.startswith((" ", "\t")):
                desc_lines.append(line.strip())
                continue
            in_desc = False
        if ":" in line and not line.startswith((" ", "\t")):
            key, _, val = line.partition(":")
            key, val = key.strip(), val.strip()
            if key == "description" and val in (">", "|", ">-", "|-"):
                in_desc = True
            else:
                fm[key] = val

    desc = fm.get("description") or " ".join(desc_lines)
    name = "sdd-" + fm["name"]
    tools = fm.get("tools", "")
    writes = any(t.strip() in ("Write", "Edit") for t in tools.split(","))
    sandbox = "workspace-write" if writes else "read-only"

    if not body.endswith("\n"):
        body += "\n"
    if "'''" in body:  # can't hold a TOML literal multi-line string — escape via JSON form
        instructions = "developer_instructions = " + dumps(body)
    else:
        instructions = "developer_instructions = '''\n" + body + "'''"

    toml = (
        f"name = {dumps(name)}\n"
        f"description = {dumps(desc)}\n"
        f"sandbox_mode = {dumps(sandbox)}\n"
        f"{instructions}\n"
    )
    (dst / f"{name}.toml").write_text(toml)
    print(f"  agent {name}.toml")
PYEOF
    n_agents="$(find "$AGENTS_DIR" -name 'sdd-*.toml' | wc -l | tr -dc '0-9')"
  else
    warn "python3 not found — skipping Codex custom agents; skills install anyway and agent dispatch degrades to inline (see sdd/skills/_shared/agent-roster.md)"
  fi
fi

# --- summary -------------------------------------------------------------------------------
INSTALL_DONE=1

# --- project settings file -----------------------------------------------------------------
# Codex CLI, Cursor and Copilot CLI install into the PROJECT directory, so the installer is
# standing in the repo the pipeline will run against — it can put .claude/sdd.local.md there and
# be done, which is what makes the settings deterministic without a host hook (Claude Code has no
# "plugin installed" event, SessionStart would fire in every repo, and Codex has no hooks at all;
# the six creating skills cover the Claude path in pure markdown).
# Skipped for --global: $HOME is not a project, and a settings file there configures nothing.
# Never overwrites an existing file, and --uninstall never removes it (it is the user's config).
SETTINGS_NOTE=""
if [ "$PREFIX" != "$HOME" ]; then
  settings_file="$PREFIX/.claude/sdd.local.md"
  canon="$SRC/skills/_shared/settings-file.md"
  if [ -f "$settings_file" ]; then
    SETTINGS_NOTE="kept (already present)"
  elif [ -f "$canon" ]; then
    # Extract the two canonical pieces from _shared/settings-file.md — never a second copy of
    # the template in this script, which would drift the moment a key is added.
    fm="$(awk '/^## The documented frontmatter/{f=1} f&&/^```yaml$/{y=1;next} y&&/^```$/{exit} y' "$canon")"
    body="$(awk '/^## What each key does$/{f=1;print;next} f&&/^## /{exit} f' "$canon")"
    # The installer knows the host with certainty ($TOOL) — a stronger signal than anything
    # config's detection can infer — so it writes the host-correct values straight away instead
    # of leaving Claude defaults for config to clamp on the first run. TeamCreate and Workflow
    # are Claude Code-only (skills/_shared/tool-adapters.md).
    fm="$(printf '%s\n' "$fm" | sed \
      -e "s|^team_mode: .*|team_mode: false           # set by install.sh ($TOOL): TeamCreate is Claude Code-only|" \
      -e "s|^workflow_mode: .*|workflow_mode: off         # set by install.sh ($TOOL): Workflow is Claude Code-only|" \
      -e "s|^max_parallel_agents: .*|max_parallel_agents: 1     # set by install.sh ($TOOL): no parallel host mechanism|")"
    if [ -n "$fm" ] && [ -n "$body" ] && mkdir -p "$PREFIX/.claude" 2>/dev/null; then
      {
        printf -- '---\n%s\n---\n\n' "$fm"
        # shellcheck disable=SC2016  # `$sdd-config` is literal prose, not an expansion
        printf '# SDD settings\n\nPer-project, per-developer, gitignored. Run `sdd-config` from the `/` menu (Cursor, Copilot CLI)\n/ `$sdd-config` (Codex) to change a value — it patches keys in place and keeps your comments.\n\n'
        printf '%s\n' "$body"
      } > "$settings_file" && SETTINGS_NOTE="created with documented defaults, ${TOOL}-clamped parallelism"
    fi
  fi
  if [ -z "$SETTINGS_NOTE" ]; then
    warn "could not write $settings_file (template missing or unwritable) — the skills create it on their first run instead"
  fi
  # .gitignore: both entries are per-developer and must never be committed.
  if [ -n "$SETTINGS_NOTE" ]; then
    gitignore="$PREFIX/.gitignore"
    touch "$gitignore" 2>/dev/null || true
    if [ -w "$gitignore" ]; then
      grep -qxF '.claude/*.local.md' "$gitignore" || printf '%s\n' '.claude/*.local.md' >> "$gitignore"
      grep -qxF '.worktrees/'        "$gitignore" || printf '%s\n' '.worktrees/'        >> "$gitignore"
    fi
  fi
fi

log ""
log "installed sdd ($TOOL):"
log "  skills  → $SKILLS_ROOT/sdd  (${n_skills} skills)"
if [ "$n_agents" -gt 0 ]; then
  log "  agents  → $AGENTS_DIR  (${n_agents} agents, sdd-* prefixed)"
fi
case "$TOOL" in
  codex)  log "  invoke  → type \$sdd-… in codex, e.g. \$sdd-specify <slug>" ;;
  cursor) log "  invoke  → type / in the chat and pick sdd-…, e.g. sdd-specify" ;;
  copilot) log "  invoke  → type / in copilot and pick sdd-…, e.g. sdd-specify" ;;
esac
if [ -n "$SETTINGS_NOTE" ]; then
  log "  config  → $PREFIX/.claude/sdd.local.md  (${SETTINGS_NOTE})"
fi
log "  mapping → $SKILLS_ROOT/sdd/skills/_shared/tool-adapters.md"
log "  remove  → re-run with --uninstall (re-running install is also safe: it cleans first)"
