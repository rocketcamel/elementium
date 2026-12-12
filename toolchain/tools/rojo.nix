{
  stdenv,
  fetchurl,
  buildFHSEnv,
  pkgs,
}:
let
  binary_name = "rojo";
  release_version = "7.7.1";

  binary = stdenv.mkDerivation rec {
    name = "rojo";
    version = "v${release_version}";

    nativeBuildInputs = with pkgs; [ unzip ];

    src = fetchurl {
      url = "https://github.com/rojo-rbx/rojo/releases/download/${version}/${binary_name}-${release_version}-linux-x86_64.zip";
      sha256 = "sha256-AP60+ggpod1ytJ3yY52lGaNSv+E8rc2Dlp4rortWk8Q=";
    };

    unpackPhase = "unzip $src";

    installPhase = ''
      mkdir -p $out/bin
      cp rojo $out/bin
    '';
  };
in
buildFHSEnv {
  name = "rojo";
  targetPkgs = pkgs: [
    binary
  ];
  runScript = "rojo";
}
