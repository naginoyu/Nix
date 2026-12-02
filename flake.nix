{
  description = "kzm の Mac（nix-darwin）と WSL（home-manager）の環境";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    nix-darwin = {
      url = "github:nix-darwin/nix-darwin/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      nix-darwin,
      home-manager,
      ...
    }:
    let
      user = "kzm";
      systems = [
        "aarch64-darwin"
        "x86_64-linux"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      darwinConfigurations."kzmnoMacBook-Air" = nix-darwin.lib.darwinSystem {
        specialArgs = { inherit self user; };
        modules = [
          home-manager.darwinModules.home-manager
          ./hosts/mac
        ];
      };

      homeConfigurations."kzm@KZM-WIN" = home-manager.lib.homeManagerConfiguration {
        pkgs = nixpkgs.legacyPackages.x86_64-linux;
        extraSpecialArgs = { inherit self user; };
        modules = [ ./hosts/wsl ];
      };

      formatter = forAllSystems (pkgs: pkgs.nixfmt-tree);

      packages = forAllSystems (pkgs: {
        drift = pkgs.writeShellApplication {
          name = "drift";
          runtimeInputs = with pkgs; [
            jq
            coreutils
            gnugrep
            gnused
            gawk
            diffutils
            findutils
            git
          ];
          # drift は自分の外（brew, apt, uv, mise など）を見るので、PATH は継承する
          inheritPath = true;
          text = builtins.readFile ./scripts/drift;
        };
      });

      apps = forAllSystems (pkgs: {
        drift = {
          type = "app";
          program = "${self.packages.${pkgs.stdenv.hostPlatform.system}.drift}/bin/drift";
          meta.description = "宣言とマシンの差分を表示する";
        };
      });
    };
}
