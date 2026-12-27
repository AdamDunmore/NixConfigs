{ pkgs, ... }:

pkgs.buildNpmPackage rec {
  pname = "space-ninja-server";
  version = "0-unstable-2026-12-24";

  src = pkgs.fetchgit {
    url = "https://github.com/AdamDunmore/SpaceNinjaServer.git";
    rev = "4ec868c250445bbc85a2f9534d50799ee90adb92";
    hash = "sha256-riQu5LVm8SwfAxbsPoRwrzdVAEdsFrOq512U/9SBDSc=";
  };

  npmDepsHash = "sha256-db6qeUtWJusUuilkMXBDXnNJNYkcVe33Sx8lw2aOYT0=";

  nodejs = pkgs.nodejs_24;
  npmFlags = [
    "--omit=dev"
    "--omit=optional"
  ];
  dontNpmBuild = true;

  postPatch = ''
    substituteInPlace src/services/configService.ts \
      --replace-fail \
        'path.join(repoDir, args.configPath ?? "config.json")' \
        'path.resolve(args.configPath ?? "config.json")'

    substituteInPlace src/index.ts \
      --replace-fail \
        'const downloadDir = "node_modules/.cache";' \
        'const downloadDir = ".cache/mongodb-memory-server";'
  '';

  installPhase = ''
    runHook preInstall

    local appdir="$out/share/space-ninja-server"
    mkdir -p "$appdir" "$out/bin"

    cp -r node_modules src static config-vanilla.json package.json package-lock.json "$appdir/"

    cat > "$out/bin/space-ninja-server" <<EOF
    #!${pkgs.bash}/bin/bash
    set -euo pipefail

    data_dir="\''${SPACE_NINJA_SERVER_DIR:-\''${XDG_DATA_HOME:-\$HOME/.local/share}/space-ninja-server}"
    mkdir -p "\$data_dir/static/data" "\$data_dir/database" "\$data_dir/logs"

    ln -sfn "$appdir/static/cert" "\$data_dir/static/cert"
    ln -sfn "$appdir/static/fixed_responses" "\$data_dir/static/fixed_responses"
    ln -sfn "$appdir/static/webui" "\$data_dir/static/webui"

    if [ ! -f "\$data_dir/config.json" ]; then
      cp "$appdir/config-vanilla.json" "\$data_dir/config.json"
      chmod u+w "\$data_dir/config.json"
    fi

    export MONGOMS_SYSTEM_BINARY="\''${MONGOMS_SYSTEM_BINARY:-${pkgs.mongodb-ce}/bin/mongod}"
    export MONGOMS_SYSTEM_BINARY_VERSION_CHECK="\''${MONGOMS_SYSTEM_BINARY_VERSION_CHECK:-0}"

    cd "\$data_dir"
    exec ${nodejs}/bin/node --experimental-strip-types "$appdir/src/index.ts" "\$@"
    EOF
    chmod +x "$out/bin/space-ninja-server"

    runHook postInstall
  '';

  meta = {
    description = "OpenWF SpaceNinjaServer - a private Warframe web server";
    homepage = "https://about.openwf.io/web-server-setup";
    license = pkgs.lib.licenses.unfree; # AGPL-3.0 with Commons Clause v1.0
    platforms = pkgs.lib.platforms.linux;
    mainProgram = "space-ninja-server";
  };
}
