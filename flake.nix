{
  description = "Cuskiy's tablet NixOS configuration";

  inputs = {
    nixpkgs.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst";

    preservation.url = "github:nix-community/preservation";

    apple-silicon-support = {
     url = 
      "github:nix-community/nixos-apple-silicon";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      nixpkgs,
      preservation,
      apple-silicon-support,
      sops-nix,
      self,
    }:
    let
      pkgs = nixpkgs.legacyPackages.aarch64-linux;
    in
    {
      nixosConfigurations.mac = 
      nixpkgs.lib.nixosSystem {
        modules = [
          ./modules
        ]
        ++ [
          {
          nixpkgs.overlays = [ self.overlays.default ];
          nix = {
            registry = {
              self.flake = self;
              nixpkgs.flake = nixpkgs;
            };
            nixPath = [ "nixpkgs=${nixpkgs}" ];
          };
        }
        ]
        ++ [
          preservation.nixosModules.preservation
          sops-nix.nixosModules.sops
          apple-silicon-support.nixosModules.apple-silicon-support
        ];
      };

      overlays.default = import ./overlay.nix;

      formatter.aarch64-linux = pkgs.nixfmt-rs;

      devShells.aarch64-linux.default = pkgs.mkShell {
        packages = [
        pkgs.age
        pkgs.sops
      ];
    };
    };
}
