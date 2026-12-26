{ config, pkgs, inputs, ... }:

let
  dotfiles = "${config.home.homeDirectory}/github/dotfiles";
in
{
  home.username = "asus";
  home.homeDirectory = "/home/asus";
  home.stateVersion = "25.11";

  # Add the CLI packages you want installed on Ubuntu here
  home.packages = with pkgs; [
    git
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

  programs.home-manager.enable = true;
}

