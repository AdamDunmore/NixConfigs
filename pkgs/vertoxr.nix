{ pkgs, ... }:

let
    pname = "vertoxr";
    version = "0.2.17";

    src = pkgs.fetchurl {
        url = "https://downloads.vertoxr.com/${version}/vertoxr_linux_${version}.appimage";
        hash = "sha256-/P4z2biDP5FTIaSOQlDAqeYbN1yqLUOohLAYWH07mvA=";
    };

    appimageContents = pkgs.appimageTools.extract {
        inherit pname version src;
    };

    extraPkgs = p: with p; [
        alsa-lib
        at-spi2-atk
        atk
        brotli
        bzip2
        cairo
        cups
        dbus
        expat
        fontconfig
        freetype
        fribidi
        gdk-pixbuf
        glib
        gtk3
        harfbuzz
        keybinder3
        lcms2
        libayatana-appindicator
        libdrm
        libepoxy
        libffi
        libgbm
        libGL
        libinput
        libpng
        libusb1
        libxkbcommon
        libX11
        libXext
        libXfixes
        libXrandr
        libXtst
        libxcb
        mesa
        nspr
        nss
        openssl
        pango
        pipewire
        stdenv.cc.cc.lib
        systemdLibs
        vulkan-loader
        wayland
        zlib
    ];

    baseFhsArgs = pkgs.appimageTools.defaultFhsEnvArgs;
in
pkgs.buildFHSEnv {
    name = pname;

    targetPkgs = p: (baseFhsArgs.targetPkgs p) ++ (extraPkgs p);
    multiPkgs = baseFhsArgs.multiPkgs;

    # Expose host udev rules so VertoXR detects /etc/udev/rules.d/70-vertoxr-drivers.rules
    # instead of prompting to install them.
    extraBwrapArgs = [
        "--ro-bind-try /etc/udev/rules.d /etc/udev/rules.d"
    ];

    # AppRun inside the AppImage overwrites LD_LIBRARY_PATH=usr/lib instead of
    # appending, which hides FHS libraries in /usr/lib64 (e.g. liblcms2, libbz2).
    runScript = pkgs.writeShellScript "vertoxr-run" ''
        cd ${appimageContents}
        export LD_LIBRARY_PATH="${appimageContents}/usr/lib:/usr/lib:/usr/lib64''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
        exec ./verto_xr "$@"
    '';

    extraInstallCommands = ''
        install -m 444 -D ${appimageContents}/verto_xr.desktop $out/share/applications/verto_xr.desktop
        substituteInPlace $out/share/applications/verto_xr.desktop \
            --replace-fail 'Exec=LD_LIBRARY_PATH=usr/lib verto_xr %u' 'Exec=${pname} %u'

        cp -r ${appimageContents}/usr/share/icons $out/share/icons

        install -m 444 -D ${appimageContents}/lib/udev/70-vertoxr-drivers.rules \
            $out/lib/udev/rules.d/70-vertoxr-drivers.rules
    '';

    meta = with pkgs.lib; {
        description = "Spatial workstation software for AR glasses and XR headsets";
        homepage = "https://vertoxr.com/";
        license = licenses.unfree;
        platforms = [ "x86_64-linux" ];
        mainProgram = "vertoxr";
    };
}
