{ inputs, lib, config, pkgs, pkgs-stable, ... }:
let
    cfg = config.settings.modules.nixos.base;
    inherit (lib) mkIf mkMerge;
in
{
    imports =  [
        inputs.mango.nixosModules.mango

        ./audio.nix
        ./bluetooth.nix
        ./bootloader.nix
        ./secrets.nix
        ./timezone.nix
        ./users.nix
        ./virtualisation.nix
    ]; 

    config = mkMerge [
        ( mkIf cfg.enable { 
            # Services (Mainly for AGS)
            services = {
                upower.enable = true;
                libinput.enable = true;
                printing.enable = true;
                power-profiles-daemon.enable = true;
                gvfs.enable = true;
            };

            # Enable networking
            networking.networkmanager.enable = true;
            hardware.wirelessRegulatoryDatabase = true;
            boot.extraModprobeConfig = ''
                options cfg80211 ieee80211_regdom="GB"
            '';

            # Downloading Nerd Font
            fonts.packages = [ config.settings.values.font.pkg ];

            #Enables Flatpak
            services.flatpak.enable = true;

            #Gnome keyring
            services.gnome.gnome-keyring.enable = true;
            security.polkit.enable = true;
            security.pam.services = let 
                wm_cfg = config.settings.modules.home.wm.defaults;
                dm_cfg = config.settings.modules.nixos.display_managers;
            in {
                login.enableGnomeKeyring = true;
                hyprlock.enableGnomeKeyring = mkIf (wm_cfg.locker == pkgs.hyprlock) true;
                swaylock.enableGnomeKeyring = mkIf (wm_cfg.locker == pkgs.swaylock) true;            
                sddm.enableGnomeKeyring = mkIf (dm_cfg.default == "sddm" && dm_cfg.enable) true;
            };

            # Man pages
            documentation.dev.enable = true;

            # Enables Dconf
            programs.dconf.enable = true;

            # Enables flakes
            nix.settings.experimental-features = [ "nix-command" "flakes" ];

            #XDG Setup
            xdg = {
                portal = {
                    enable = true;
                    xdgOpenUsePortal = false;
                    wlr.enable = true;
                    extraPortals = with pkgs; [ 
                        xdg-desktop-portal-gtk
                        xdg-desktop-portal-wlr
                    ];
                    config.common.default = [ "gtk" ];
                };
            };

            # Enable FUSE                
            programs.fuse = {
              enable = true;
              userAllowOther = true;
            };

            # Enable Steam
            programs.steam = let
                compatVdf = pkgs.writeText "compatibilitytool.vdf" ''
                    "compatibilitytools"
                    {
                        "compat_tools"
                        {
                            "Gamescope-Proton"
                            {
                                "install_path" "."
                                "display_name" "Gamescope + Proton Experimental"
                                "from_oslist"  "windows"
                                "to_oslist"    "linux"
                            }
                        }
                    }
                '';

                manifestVdf = pkgs.writeText "toolmanifest.vdf" ''
                    "manifest"
                    {
                        "version" "2"
                        "commandline" "/gamescope-proton %verb%"
                        "use_sessions" "1"
                        "compatmanager_layer_name" "proton"
                    }
                '';

                wrapper = pkgs.writeShellScript "gamescope-proton" ''
                    set -euo pipefail

                    VERB="''${1:-}"
                    shift || true

                    find_proton() {
                        if [ -n "''${PROTON_BIN:-}" ] && [ -x "$PROTON_BIN" ]; then
                            echo "$PROTON_BIN"
                            return 0
                        fi

                        for p in \
                            "$HOME/.local/share/Steam/steamapps/common/Proton - Experimental/proton" \
                            /media/*/SteamLibrary/steamapps/common/"Proton - Experimental"/proton; do
                            if [ -x "$p" ]; then
                                echo "$p"
                                return 0
                            fi
                        done

                        echo "gamescope-proton: Proton Experimental not found" >&2
                        return 1
                    }

                    PROTON="$(find_proton)"

                    if [ "$VERB" = "waitforexitandrun" ]; then
                        exec ${pkgs.gamescope}/bin/gamescope \
                            -w 1920 -h 1080 \
                            -S fit \
                            -F linear \
                            -- "$PROTON" "$VERB" "$@"
                    else
                        exec "$PROTON" "$VERB" "$@"
                    fi
                '';

                gamescope-proton = pkgs.runCommandLocal "gamescope-proton" {} ''
                    mkdir -p $out/gamescope-proton
                    ln -s ${compatVdf} $out/gamescope-proton/compatibilitytool.vdf
                    ln -s ${manifestVdf} $out/gamescope-proton/toolmanifest.vdf
                    ln -s ${wrapper} $out/gamescope-proton/gamescope-proton
                '';
            in {
                enable = true;
                remotePlay.openFirewall = true;
                dedicatedServer.openFirewall = true;
                extraCompatPackages = [ gamescope-proton ];
            };

            # Music scrobbling
            services.mpdscribble = mkIf (config.settings.modules.home.apps.media.enable && config.settings.modules.nixos.base.secrets.enable) {
                enable = true;
                endpoints."last.fm" = {
                    passwordFile = config.sops.secrets.lastfm_pass.path;                
                    username = "SkinnySheev";
                };
            };

            # Moves pkgs to latest
            boot.kernelPackages = pkgs.linuxPackages_latest;
            
            # Default ssh settings
            services.openssh.enable = lib.mkDefault false;
            programs.ssh.askPassword = "";

            # Adds led group which can edit led files
            users.groups.leds = {};
            services.udev.extraRules = ''
                ACTION=="add", SUBSYSTEM=="leds", KERNEL=="chromeos:white:power", RUN+="${pkgs.coreutils}/bin/chgrp leds /sys/class/leds/%k/brightness"
                ACTION=="add", SUBSYSTEM=="leds", KERNEL=="chromeos:white:power", RUN+="${pkgs.coreutils}/bin/chmod g+w /sys/class/leds/%k/brightness"
            '';
        } )
        
        ( mkIf config.settings.modules.home.wm.replays { 
            programs.gpu-screen-recorder.enable = true;
        })
        
        ( mkIf config.settings.modules.home.wm.mango.enable {
            programs.mango.enable = true;
        })

        ( mkIf config.settings.modules.home.wm.niri.enable {
            programs.niri.enable = true;
        })

        ( mkIf true { # TODO add option
            programs.localsend.enable = true;
        })
    ];
}
