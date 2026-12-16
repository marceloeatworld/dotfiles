# Codex - OpenAI's lightweight coding agent for terminal
# Installed via overlay (prebuilt musl binary from GitHub releases)
# Config: ~/.codex/config.toml (not managed by Nix; codex creates it as needed)
# Auth: codex login (oauth tokens stored in ~/.codex/auth.json)
# Sandbox: codex uses bubblewrap (bwrap) to sandbox shell/tool calls
{ pkgs, ... }:

let
  # GPT-6 second opinion for Claude Code (enabled per session with CLAUDE_GPT=1,
  # alias claude-crew). One persistent Codex thread per repository, so GPT keeps
  # context across questions and across Claude terminals. Read-only sandbox:
  # GPT reads the repo and answers, Claude verifies and decides.
  # Thread ids live in ~/.cache/ask-gpt/<repo-hash>.thread; delete to restart.
  # --fresh answers in a one-off thread instead: a resumed thread resends its
  # whole history on every model call, which the automatic reviews do not need.
  askGpt = pkgs.writeShellScriptBin "ask-gpt" ''
    set -euo pipefail
    FRESH=0
    if [ "''${1:-}" = "--fresh" ]; then
      FRESH=1
      shift
    fi
    if [ $# -eq 0 ]; then
      echo "usage: ask-gpt [--fresh] \"question\"   |   ask-gpt [--fresh] - < prompt.txt" >&2
      exit 1
    fi
    PROMPT="$1"
    [ "$PROMPT" = "-" ] && PROMPT=$(${pkgs.coreutils}/bin/cat)

    CODEX=${pkgs.codex}/bin/codex
    ROOT=$(${pkgs.git}/bin/git rev-parse --show-toplevel 2>/dev/null || pwd)
    STATE="$HOME/.cache/ask-gpt"
    ${pkgs.coreutils}/bin/mkdir -p "$STATE"
    KEY=$(printf '%s' "$ROOT" | ${pkgs.coreutils}/bin/sha256sum | ${pkgs.coreutils}/bin/cut -c1-16)
    THREAD_FILE="$STATE/$KEY.thread"
    OUT=$(${pkgs.coreutils}/bin/mktemp)
    ERR=$(${pkgs.coreutils}/bin/mktemp)
    trap '${pkgs.coreutils}/bin/rm -f "$OUT" "$ERR"' EXIT

    # multi_agent off: each sub-agent forks the full thread history, and three
    # of them spent 45% of the weekly Codex quota on one request.
    COMMON=(-m gpt-6.3-astra -c model_reasoning_effort=high -c 'sandbox_mode="read-only"' --disable multi_agent --skip-git-repo-check -o "$OUT")

    # Serialize calls per repository: several Claude terminals share one thread.
    exec 9>"$STATE/$KEY.lock"
    ${pkgs.util-linux}/bin/flock 9

    if [ "$FRESH" = 1 ]; then
      "$CODEX" exec --ephemeral "''${COMMON[@]}" -C "$ROOT" "$PROMPT" </dev/null >/dev/null 2>"$ERR" \
        || { ${pkgs.coreutils}/bin/cat "$ERR" >&2; exit 1; }
    elif [ -s "$THREAD_FILE" ]; then
      # </dev/null: codex exec appends piped stdin to the prompt and blocks for EOF
      "$CODEX" exec resume "''${COMMON[@]}" "$(${pkgs.coreutils}/bin/cat "$THREAD_FILE")" "$PROMPT" </dev/null >/dev/null 2>"$ERR" \
        || { ${pkgs.coreutils}/bin/cat "$ERR" >&2; exit 1; }
    else
      "$CODEX" exec --json "''${COMMON[@]}" -C "$ROOT" "$PROMPT" </dev/null 2>"$ERR" \
        | ${pkgs.jq}/bin/jq -r 'select(.type == "thread.started") | .thread_id' > "$THREAD_FILE" \
        || { ${pkgs.coreutils}/bin/cat "$ERR" >&2; exit 1; }
    fi
    ${pkgs.coreutils}/bin/cat "$OUT"
  '';
in
{
  home.packages = [
    pkgs.codex
    pkgs.bubblewrap  # Required by codex for tool sandboxing
    askGpt
  ];

  # Global Codex instructions: the JS/TS lint rule shared with the global
  # CLAUDE.md (claude-code.nix), which OpenCode also reads.
  home.file.".codex/AGENTS.md".source = ./agent-rules/js-ts-lint.md;
}
