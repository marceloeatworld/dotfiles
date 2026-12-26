# Git configuration
{ pkgs, ... }:

let
  # Global pre-commit secrets scan. Runs as a config-based hook (git 2.54+), so
  # each repo's own hook (husky, lefthook, .git/hooks) still runs after it.
  # Scans only the lines the commit adds. No --validate: nothing leaves the
  # machine. --redact keeps secrets out of terminals and agent transcripts.
  # --confidence medium drops low-confidence generic-password hits, which are
  # mostly i18n labels ("password": "...") in app message files.
  # Allow a known false positive with `betterleaks fingerprint` into
  # .betterleaksignore at the repo root; opt a repo out with
  # `git config hook.betterleaks.enabled false`.
  betterleaks-pre-commit = pkgs.writeShellScript "betterleaks-pre-commit" ''
    root=$(${pkgs.git}/bin/git rev-parse --show-toplevel) || exit 1
    ignore=()
    [ -f "$root/.betterleaksignore" ] && ignore=(--ignore-file "$root/.betterleaksignore")
    if ! ${pkgs.git}/bin/git diff --cached --no-color --no-ext-diff \
      | ${pkgs.betterleaks}/bin/betterleaks stdin --git-diff --redact --no-banner --log-level warn --confidence medium "''${ignore[@]}"; then
      echo "betterleaks: commit blocked, the staged changes contain a secret." >&2
      echo "False positive: add its fingerprint (betterleaks fingerprint) to .betterleaksignore." >&2
      exit 1
    fi
  '';
in
{
  programs.git = {
    enable = true;

    settings = {
      user = {
        name = "Marcelo";
        email = "20625497+marceloeatworld@users.noreply.github.com";
      };
      init.defaultBranch = "main";
      pull.rebase = false;
      core.editor = "nvim";
      color.ui = true;

      # Use the gh CLI's stored token as git credential helper. Works for
      # both terminal pushes and VS Code's source-control integration, which
      # otherwise silently fails on HTTPS push without a configured helper.
      credential."https://github.com".helper = "!${pkgs.gh}/bin/gh auth git-credential";
      credential."https://gist.github.com".helper = "!${pkgs.gh}/bin/gh auth git-credential";

      hook.betterleaks = {
        command = "${betterleaks-pre-commit}";
        event = "pre-commit";
      };
    };
  };

  # Delta diff viewer (separate module in home-manager 25.11)
  programs.delta = {
    enable = true;
    enableGitIntegration = true;
    options = {
      navigate = true;
      line-numbers = true;
      syntax-theme = "current"; # follow the theme-selector bat theme (~/.config/bat/themes/current.tmTheme)
    };
  };

  # Lazygit TUI
  programs.lazygit = {
    enable = true;
  };
}
