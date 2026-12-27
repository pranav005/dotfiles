{
  description = "dotfiles";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-26.11";

    nix-darwin.url = "github:nix-darwin/nix-darwin/nix-darwin-26.11";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";

    home-manager.url = "github:nix-community/home-manager/release-26.11";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    herdr-nix.url = "github:herdrdev/herdr-nix";

    # no-mistakes (github.com/kunchenguid/no-mistakes): pinned by flake.lock.
    # Not following our nixpkgs: it is built and tested against nixpkgs-unstable.
    no-mistakes.url = "github:kunchenguid/no-mistakes";

    # treehouse (github.com/kunchenguid/treehouse): pinned by flake.lock.
    treehouse.url = "github:kunchenguid/treehouse";
    treehouse.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = inputs@{ self, nix-darwin, home-manager, nixpkgs, ...}: {
    # Existing macOS configuration
    darwinConfigurations."mac" = nix-darwin.lib.darwinSystem {
      modules = [ ./configuration.nix ];
    };

    # New Ubuntu / WSL configuration
    homeConfigurations."ubuntu" = home-manager.lib.homeManagerConfiguration {
      pkgs = import nixpkgs {
        system = "x86_64-linux";
        config.allowUnfree = true;
        };
      extraSpecialArgs = { inherit inputs; };
      modules = [ ./home.nix ];
    };
  };
}
