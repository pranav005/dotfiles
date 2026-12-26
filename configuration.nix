{ config, pkgs, ... }:

{
  home.username = "asus";
  home.homeDirectory = "/home/asus";
  home.stateVersion = "25.11";

  # Carry over unfree package support from the tutorial
  nixpkgs.config.allowUnfree = true;

  # Add any CLI tools from the tutorial here
  home.packages = with pkgs; [
    git
    neovim
    ripgrep
    fzf
  ];

  programs.home-manager.enable = true;
}
