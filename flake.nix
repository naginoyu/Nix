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

    # Intel Mac 用。nixpkgs は 26.11 で x86_64-darwin をやめたので、対応している最後の 26.05 に固定する
    # （26.05 も 2026 年末でサポート終了。以降は更新されない）
    nixpkgs-intel.url = "github:NixOS/nixpkgs/nixpkgs-26.05-darwin";
    nix-darwin-intel = {
      url = "github:nix-darwin/nix-darwin/nix-darwin-26.05";
      inputs.nixpkgs.follows = "nixpkgs-intel";
    };
    home-manager-intel = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs-intel";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      nix-darwin,
      home-manager,
      nixpkgs-intel,
      nix-darwin-intel,
      home-manager-intel,
      ...
    }:
    let
      user = "kzm";
      systems = [
        "aarch64-darwin"
        "x86_64-darwin"
        "x86_64-linux"
      ];
      nixpkgsFor = system: if system == "x86_64-darwin" then nixpkgs-intel else nixpkgs;
      forAllSystems =
        f: nixpkgs.lib.genAttrs systems (system: f (nixpkgsFor system).legacyPackages.${system});

      mkMac =
        {
          system,
          nix-darwin,
          home-manager,
          hostModule,
        }:
        nix-darwin.lib.darwinSystem {
          specialArgs = { inherit self user; };
          modules = [
            home-manager.darwinModules.home-manager
            ./hosts/mac
            hostModule
            { nixpkgs.hostPlatform = system; }
          ];
        };
    in
    {
      darwinConfigurations = {
        # Apple Silicon
        "kzmnoMacBook-Air" = mkMac {
          system = "aarch64-darwin";
          inherit nix-darwin home-manager;
          hostModule = ./hosts/mac/macbook-air.nix;
        };
        # Intel（26.05 に固定）
        "kzmnoMac-Pro" = mkMac {
          system = "x86_64-darwin";
          nix-darwin = nix-darwin-intel;
          home-manager = home-manager-intel;
          hostModule = ./hosts/mac/mac-pro.nix;
        };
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
