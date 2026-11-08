{
  description = "toolchain";

  inputs = {
    nixpkgs.url = "https://channels.nixos.org/nixpkgs-unstable/nixexprs.tar.zst";
  };

  outputs =
    { nixpkgs, ... }:
    let
      systems = [ "x86_64-linux" ];

      files = builtins.readDir ./tools;
      package_files = builtins.filter (
        name: files.${name} == "regular" && name != "flake.nix" && nixpkgs.lib.hasSuffix ".nix" name
      ) (builtins.attrNames files);

      # { package_name = <package> }
      tools =
        { pkgs }:
        builtins.listToAttrs (
          map (file: {
            name = nixpkgs.lib.removeSuffix ".nix" file;
            value = pkgs.callPackage (./tools + "/${file}") { };
          }) package_files
        );

      # { <system> = { package_name = <package> } }
      # packages = builtins.mapAttrs (system: pkgs: tools { inherit pkgs; }) nixpkgs.legacyPackages;
      packages = nixpkgs.lib.genAttrs systems (
        system:
        let
          pkgs = import nixpkgs { inherit system; };
        in
        tools { inherit pkgs; }
      );
    in
    {
      tools = builtins.mapAttrs (system: package_list: builtins.attrValues package_list) packages;
      inherit packages;
    };
}
