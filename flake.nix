{
  description = "NixOS configuration";
  inputs = {
    determinate.url = "https://flakehub.com/f/DeterminateSystems/determinate/*";
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    unstable.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixos-cli = {
      url = "github:nix-community/nixos-cli";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    microvm = {
      url = "github:microvm-nix/microvm.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
  outputs =
    inputs@{
      nixpkgs,
      unstable,
      nixos-cli,
      determinate,
      sops-nix,
      microvm,
      ...
    }:
    let
      hostname = builtins.readFile /etc/hostname;
      IS_DESKTOP = hostname == "lqr471814-desktop";
      system = "x86_64-linux";
      unstablePkgs = unstable.legacyPackages.${system};

      modulesIn =
        dir:
        builtins.filter (path: nixpkgs.lib.hasSuffix ".nix" (toString path)) (
          nixpkgs.lib.filesystem.listFilesRecursive dir
        );

      shared-modules = [
        {
          # This option defines the first version of NixOS you have installed on this particular machine,
          # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
          #
          # Most users should NEVER change this value after the initial install, for any reason,
          # even if you've upgraded your system to a new NixOS release.
          #
          # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
          # so changing it will NOT upgrade your system - see https://nixos.org/manual/nixos/stable/#sec-upgrading for how
          # to actually do that.
          #
          # This value being lower than the current NixOS release does NOT mean your system is
          # out of date, out of support, or vulnerable.
          #
          # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
          # and migrated your data accordingly.
          #
          # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
          system.stateVersion = "25.05"; # Did you read the comment?
        }
        nixos-cli.nixosModules.nixos-cli
        determinate.nixosModules.default
      ]
      ++ modulesIn ./cfg/modules/shared;

      nixos-config =
        modules:
        nixpkgs.lib.nixosSystem {
          inherit system modules;
          specialArgs = {
            inherit
              inputs
              system
              unstablePkgs
              IS_DESKTOP
              ;
          };
        };
    in
    {
      nixosConfigurations.lqr471814-laptop = nixos-config (
        shared-modules ++ modulesIn ./cfg/modules/laptop
      );
      nixosConfigurations.lqr471814-desktop = nixos-config (
        shared-modules ++ modulesIn ./cfg/modules/desktop
      );
    };
}
