{ config, lib, pkgs, inputs, ... }:

let
  dotfiles = "${config.home.homeDirectory}/github/dotfiles";
  no-mistakes = inputs.no-mistakes.packages.${pkgs.stdenv.hostPlatform.system}.default;
in
{
  home.username = "asus";
  home.homeDirectory = "/home/asus";
  home.stateVersion = "25.11";

  # Add the CLI packages you want installed on Ubuntu here
  home.packages = with pkgs; [
    git
    gh # GitHub CLI; Ubuntu's apt gh is too old for no-mistakes (needs `gh api --slurp`)
    ripgrep
    fzf
    jq
    fd
    lazygit
    neovim
    claude-code
    jdk21 # Java projects (e.g. telco); Maven comes from each project's ./mvnw
    sox # microphone capture for Claude Code voice mode (/voice)
    (callPackage ./pkgs/lavish-axi { }) # pinned version, see pkgs/lavish-axi
    inputs.herdr-nix.packages."x86_64-linux".default
    no-mistakes # pinned by flake.lock; see home.activation.noMistakes
    inputs.treehouse.packages.${pkgs.stdenv.hostPlatform.system}.default # pinned by flake.lock
  ];

programs.zsh = {
    enable = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;
    initContent = ''
      # Load Nix and Home Manager PATH on every Zsh startup
      if [ -e /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh ]; then
        . /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
      elif [ -e "$HOME/.nix-profile/etc/profile.d/nix.sh" ]; then
        . "$HOME/.nix-profile/etc/profile.d/nix.sh"
      fi

      bindkey '^f' autosuggest-accept

      # proj [repo]: open a project from ~/github in VS Code (WSL), cloning it first if needed.
      # repo can be a name (your account), owner/name, or a GitHub URL. No argument: pick with fzf.
      proj() {
        local name dir
        if [ -z "$1" ]; then
          name=$(ls ~/github | fzf --prompt='project> ') || return
        else
          name=''${1%/}; name=''${name%.git}; name=''${name##*/}
        fi
        dir=~/github/$name
        if [ ! -d "$dir" ]; then
          gh repo clone "$1" "$dir" || return
        fi
        cd "$dir" && code .
      }
    '';
    shellAliases = {
      ".." = "cd ..";
      add = "git add .";
      push = "git push";
      pull = "git pull";
      m = "git switch main";
      cc = "claude --dangerously-skip-permissions";
      co = "codex --full-auto";
    };
  };

  programs.starship = {
    enable = true;
    settings = {
      add_newline = false;
      format = "$directory$git_branch$git_status$cmd_duration$line_break$character";
      character = {
        success_symbol = "[❯](purple)";
        error_symbol = "[❯](red)";
      };
      cmd_duration.format = "[$duration]($style) ";
    };
  };

  # Live-link your Neovim config from your dotfiles repo
  home.file.".config/nvim".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.config/nvim";
  home.file.".config/herdr".source = 
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.config/herdr";
  home.file.".claude/settings.json".source = 
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.claude/settings.json";
  home.file.".claude/CLAUDE.md".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/CLAUDE.md";
  # Lavish skill (github.com/kunchenguid/lavish-axi), available in every project
  home.file.".claude/skills/lavish".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.claude/skills/lavish";
  # treehouse skill (written here; upstream ships none), available in every project
  home.file.".claude/skills/treehouse".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.claude/skills/treehouse";

  # Turn off no-mistakes' anonymous usage counts for the CLI. The daemon runs
  # from systemd and does not read this, see home.activation.noMistakes.
  home.sessionVariables.NO_MISTAKES_TELEMETRY = "0";

  # no-mistakes keeps its /no-mistakes skill in the binary and `no-mistakes init`
  # rewrites it, so install it from the pinned binary (writable, always the same
  # version) instead of linking a read-only copy. A running daemon keeps the old
  # store path and environment until restarted, and `daemon restart` also
  # rewrites its service definition; without --force it leaves active runs alone.
  # A daemon that is not running is left for `no-mistakes init` to start, which
  # picks NO_MISTAKES_TELEMETRY up from the shell.
  home.activation.noMistakes = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    nm=${lib.getExe no-mistakes}
    export NO_MISTAKES_TELEMETRY=${config.home.sessionVariables.NO_MISTAKES_TELEMETRY}
    run "$nm" skill install
    if "$nm" daemon status 2>/dev/null | grep -q 'daemon running'; then
      run "$nm" daemon restart \
        || warnEcho "no-mistakes daemon not restarted; run 'no-mistakes daemon restart' when no run is active"
    fi
  '';

  programs.home-manager.enable = true;
}

