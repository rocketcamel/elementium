{
  description = "elementium";

  inputs = {
    nixpkgs.url = "https://channels.nixos.org/nixpkgs-unstable/nixexprs.tar.zst";

    toolchain = {
      url = "path:./toolchain";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { nixpkgs, toolchain, ... }:
    {
      packages = builtins.mapAttrs (
        system: tools:
        let
          pkgs = import nixpkgs { inherit system; };
          bundle = pkgs.buildEnv {
            name = "elementium_toolchain";
            paths = tools;
            pathsToLink = [ "/bin" ];
          };
        in
        {
          toolchain = bundle;
          default = bundle;
        }
      ) toolchain.tools;
      # packages = builtins.mapAttrs (
      #   system: pkgs:
      #   let
      #     pkgs = import nixpkgs { inherit system; };
      #     toolchain = pkgs.buildEnv {
      #       name = "elementium_toolchain";
      #       paths = toolchain.tools;
      #       pathsToLink = [ "/bin" ];
      #     };
      #   in
      #   {
      #     inherit toolchain;
      #     default = toolchain;
      #   }
      # ) nixpkgs.legacyPackages;
    };
}
