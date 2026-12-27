{ pkgs, ... }:

let
  bootstrapperSetup = pkgs.fetchurl {
    name = "bootstrapper-setup.sh";
    url = "https://openwf.io/supplementals/Bootstrapper%20Setup.sh";
    hash = "sha256-ps1ZTeTqzSG+QO3wuTrg6RL0IcVNOZqMCjhAKO7xSkk=";
  };

  downloadLatestDll = pkgs.fetchurl {
    name = "download-latest-dll.sh";
    url = "https://openwf.io/supplementals/Download%20Latest%20DLL.sh";
    hash = "sha256-0VT8oHkQhDGKVJPaJ2JstNb7TFWlW371m9cstXPtYUM=";
  };
in
pkgs.stdenvNoCC.mkDerivation {
  pname = "openwf";
  version = "0-unstable-2026-12-26";

  dontUnpack = true;

  nativeBuildInputs = [ pkgs.makeWrapper ];

  installPhase = ''
    runHook preInstall

    local appdir="$out/share/openwf"
    mkdir -p "$appdir" "$out/bin"

    cp ${bootstrapperSetup} "$appdir/Bootstrapper Setup.sh"
    cp ${downloadLatestDll} "$appdir/Download Latest DLL.sh"
    chmod +x "$appdir/Bootstrapper Setup.sh" "$appdir/Download Latest DLL.sh"

    cat > "$out/bin/openwf" <<EOF
    #!${pkgs.bash}/bin/bash
    set -euo pipefail

    if [[ \$# -ge 1 ]]; then
      cd "\$1"
    fi

    if [[ ! -f "Warframe.x64.exe" ]]; then
      echo "Please run openwf inside your Warframe installation folder (containing Warframe.x64.exe), or pass the path as an argument." >&2
      exit 1
    fi

    mkdir -p OpenWF
    if [[ ! -f "OpenWF/Download Latest DLL.sh" ]]; then
      cp "$appdir/Download Latest DLL.sh" "OpenWF/Download Latest DLL.sh"
      chmod u+w,a+x "OpenWF/Download Latest DLL.sh"
    fi

    cd OpenWF
    exec "./Download Latest DLL.sh"
    EOF
    chmod +x "$out/bin/openwf"

    wrapProgram "$out/bin/openwf" \
      --prefix PATH : "${
        pkgs.lib.makeBinPath [
          pkgs.bash
          pkgs.coreutils
          pkgs.curl
          pkgs.gawk
        ]
      }"

    runHook postInstall
  '';

  meta = {
    description = "OpenWF Bootstrapper Setup script for Warframe on Linux";
    homepage = "https://about.openwf.io/client-setup";
    license = pkgs.lib.licenses.unfree;
    platforms = pkgs.lib.platforms.linux;
    mainProgram = "openwf";
  };
}
