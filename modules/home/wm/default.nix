{ lib, config, pkgs, inputs, ...}:

let
    cfg = config.settings.modules.home.wm;
    cfg_ags = cfg.shell.ags;
    colours = config.settings.values.colours;
    forEachPkg = builtins.attrValues cfg.defaults;
    
    inherit (lib) mkIf;
in
{
    imports = [
        ./module.nix
        ./shell
        ./theme

        ./hyprland.nix
        ./river.nix
        ./niri.nix
        ./mango.nix
        ./sway.nix

        ./lockers/hyprlock.nix
        ./lockers/swaylock.nix

        inputs.mango.hmModules.mango
    ];

    config = mkIf cfg.enable { 
        home.file = let
            cfg_defaults = config.settings.modules.home.wm.defaults;
            cfg_locker = cfg_defaults.locker;
            cfg_terminial = cfg_defaults.terminal;
            cfg_wm = cfg_defaults.wm;
        in {
            ".bin/locker".source = "${cfg_locker}/bin/${cfg_locker.meta.mainProgram}";
            ".bin/terminal".source = "${cfg_terminial}/bin/${cfg_terminial.meta.mainProgram}";
            ".bin/wm".source = "${cfg_wm}/bin/${cfg_wm.meta.mainProgram}";
        };

        systemd.user.services.check_wm = mkIf cfg.systemd {
            Service = {
                ExecStart = "${pkgs.bash}/bin/bash check_wm";
                KillMode = "process";
            };
        };

        systemd.user.timers.check_wm = mkIf cfg.systemd {
            Timer = {
                OnBootSec = "60s";
                OnUnitActiveSec = "60s";
                Unit = "check_wm.service";
            };

            Install = {
                WantedBy = [ "timers.target" ];
            };
        };

        systemd.user.services.xdg-desktop-wlr.environment.PATH = lib.makeBinPath [ pkgs.fuzzel ];

        home.packages = forEachPkg ++ (with pkgs; [
            wl-clipboard
            grim
            slurp

            # Gnome
            nautilus
            udisks 
            gnome-disk-utility
            eog
            file-roller
            gnome-system-monitor
            gnome-calculator
            gnome-settings-daemon
        ]);

        settings.modules.home.wm.module = let
            SCREENSHOT_CMD = "GRIM_DEFAULT_DIR=~/Pictures/Screenshots ${pkgs.grim}/bin/grim";
            SCREENSHOT_G_CMD = SCREENSHOT_CMD + " -g \"$(${pkgs.slurp}/bin/slurp)\"";
        in {
            modifier = "SUPER";
            keybinds = [
                { mod = true; key = "Return"; dispatch = "spawn"; arg = "${cfg.defaults.terminal}/bin/${cfg.defaults.terminal.meta.mainProgram}"; }
                { mod = true; sub_mod = "SHIFT"; key = "Q"; dispatch = "kill"; }
                { mod = true; key = "D"; dispatch = "spawn_shell"; arg = "ags request app_menu"; }
                { mod = true; key = "r"; dispatch = "reload"; }
                { mod = true; key = "L"; dispatch = "spawn"; arg = "${cfg.defaults.locker}/bin/${cfg.defaults.locker.meta.mainProgram}"; }
                { mod = true; key = "N"; dispatch = "spawn"; arg = "togglenight"; }
                { mod = true; key = "C"; dispatch = "spawn_shell"; arg = SCREENSHOT_CMD; }
                { mod = true; sub_mod = "SHIFT"; key = "C"; dispatch = "spawn_shell"; arg = SCREENSHOT_G_CMD; }
                { mod = true; key = "B"; dispatch = "spawn_shell"; arg = "btwofi"; }
                { mod = true; key = "T"; dispatch = "spawn_shell"; arg = "translate"; }
                { mod = true; sub_mod = "SHIFT"; key = "T"; dispatch = "spawn_shell"; arg = "read_screen -s"; }
                (mkIf cfg_ags.enable { mod = true; key = "Q"; dispatch = "spawn_shell"; arg = "ags request toggle"; })
                (mkIf cfg.replays { mod = true; sub_mod = "SHIFT"; key = "R"; dispatch = "spawn_shell"; arg = "replay"; })

                { mod = true; key = "Left"; dispatch = "focus"; arg = "left"; }
                { mod = true; key = "Down"; dispatch = "focus"; arg = "down"; }
                { mod = true; key = "Up"; dispatch = "focus"; arg = "up"; }
                { mod = true; key = "Right"; dispatch = "focus"; arg = "right"; }

                { mod = true; sub_mod = "SHIFT"; key = "Left"; dispatch = "move"; arg = "left"; }
                { mod = true; sub_mod = "SHIFT"; key = "Down"; dispatch = "move"; arg = "down"; }
                { mod = true; sub_mod = "SHIFT"; key = "Up"; dispatch = "move"; arg = "up"; }
                { mod = true; sub_mod = "SHIFT"; key = "Right"; dispatch = "move"; arg = "right"; }

                { mod = true; key = "1"; dispatch = "view_workspace"; arg = "1"; }
                { mod = true; key = "2"; dispatch = "view_workspace"; arg = "2"; }
                { mod = true; key = "3"; dispatch = "view_workspace"; arg = "3"; }
                { mod = true; key = "4"; dispatch = "view_workspace"; arg = "4"; }
                { mod = true; key = "5"; dispatch = "view_workspace"; arg = "5"; }
                { mod = true; key = "6"; dispatch = "view_workspace"; arg = "6"; }
                { mod = true; key = "7"; dispatch = "view_workspace"; arg = "7"; }
                { mod = true; key = "8"; dispatch = "view_workspace"; arg = "8"; }
                { mod = true; key = "9"; dispatch = "view_workspace"; arg = "9"; }

                { mod = true; sub_mod = "SHIFT"; key = "1"; dispatch = "move_workspace"; arg = "1"; }
                { mod = true; sub_mod = "SHIFT"; key = "2"; dispatch = "move_workspace"; arg = "2"; }
                { mod = true; sub_mod = "SHIFT"; key = "3"; dispatch = "move_workspace"; arg = "3"; }
                { mod = true; sub_mod = "SHIFT"; key = "4"; dispatch = "move_workspace"; arg = "4"; }
                { mod = true; sub_mod = "SHIFT"; key = "5"; dispatch = "move_workspace"; arg = "5"; }
                { mod = true; sub_mod = "SHIFT"; key = "6"; dispatch = "move_workspace"; arg = "6"; }
                { mod = true; sub_mod = "SHIFT"; key = "7"; dispatch = "move_workspace"; arg = "7"; }
                { mod = true; sub_mod = "SHIFT"; key = "8"; dispatch = "move_workspace"; arg = "8"; }
                { mod = true; sub_mod = "SHIFT"; key = "9"; dispatch = "move_workspace"; arg = "9"; }

                { mod = true; key = "F"; dispatch = "fullscreen"; }
                { mod = true; sub_mod = "SHIFT"; key = "F"; dispatch = "floating"; }

                { mod = true; sub_mod = "SHIFT"; key = "R"; dispatch = "mode"; arg = "resize"; }

                { mod = false; key = "XF86AudioRaiseVolume"; dispatch = "spawn"; arg = "pactl set-sink-volume @DEFAULT_SINK@ +5%"; }
                { mod = false; key = "XF86AudioLowerVolume"; dispatch = "spawn"; arg = "pactl set-sink-volume @DEFAULT_SINK@ -5%"; }
                { mod = false; sub_mod = "SHIFT"; key = "XF86AudioRaiseVolume"; dispatch = "spawn"; arg = "pactl set-sink-volume @DEFAULT_SINK@ +1%"; }
                { mod = false; sub_mod = "SHIFT"; key = "XF86AudioLowerVolume"; dispatch = "spawn"; arg = "pactl set-sink-volume @DEFAULT_SINK@ -1%"; }
                { mod = false; key = "XF86AudioMute"; dispatch = "spawn"; arg = "pactl set-sink-volume @DEFAULT_SINK@ 0%"; }
                { mod = false; key = "XF86MonBrightnessUp"; dispatch = "spawn"; arg = "brightnessctl set 5%+"; }
                { mod = false; key = "XF86MonBrightnessDown"; dispatch = "spawn"; arg = "brightnessctl set 5%-"; }
                { mod = false; sub_mod = "SHIFT"; key = "XF86MonBrightnessUp"; dispatch = "spawn"; arg = "brightnessctl set 1%+"; }
                { mod = false; sub_mod = "SHIFT"; key = "XF86MonBrightnessDown"; dispatch = "spawn"; arg = "brightnessctl set 1%-"; }
                { mod = false; key = "XF86AudioNext"; dispatch = "spawn"; arg = "rmpc next"; }
                { mod = false; key = "XF86AudioPlay"; dispatch = "spawn"; arg = "rmpc togglepause"; }
                { mod = false; key = "XF86AudioPrev"; dispatch = "spawn"; arg = "rmpc prev"; }
                { mod = false; key = "Print"; dispatch = "spawn"; arg = SCREENSHOT_CMD; }


            ];

            modes = [
                { 
                    name = "resize";
                    keybinds = [
                        { mod = false; key = "Escape"; dispatch = "mode"; arg = "default"; }
                        { mod = false; key = "Up"; dispatch = "resizev"; arg = "-20"; }
                        { mod = false; key = "Down"; dispatch = "resizev"; arg = "20"; }
                        { mod = false; key = "Left"; dispatch = "resizeh"; arg = "-20"; }
                        { mod = false; key = "Right"; dispatch = "resizeh"; arg = "20"; }
                    ];
                }
            ];

            input = {
                keyboard = {
                    layout = "gb";
                };
                mouse = {
                    accel = false;
                    tap = true;
                    natural_scroll = true;
                };
            };
            gaps = {
                inner = 5;
                outer = 10;
                smartGaps = false;
                smartBorders = false;
            };

            startup_always = [
                "check_wm"
                ( mkIf (cfg.replays) "${pkgs.gpu-screen-recorder}/bin/gpu-screen-recorder -w ${config.settings.values.primary-monitor} -c mp4 -r 300 -restart-replay-on-save yes -o ~/Videos/Replays")
                "${pkgs.dbus}/bin/dbus-update-activation-environment --systemd PATH XDG_DATA_DIRS"
            ];

            colours = {
                focused = {
                    border = "${colours.bg}";
                    indicator = "${colours.bg_selected}";
                };
                unfocused = {
                    border = "${colours.border}";
                };
            };

            window = {
                border = 1;
                border_radius = 10;
                dim = {
                    inactive = 0.8;
                };
            };
        };

        # Grim setup
        home.activation.createScreenshotsDir = lib.hm.dag.entryAfter ["writeBoundary"] ''
            mkdir -p "$HOME/Pictures/Screenshots"
        ''; 

        home.sessionVariables = {
            GRIM_DEFAULT_DIR  = "~/Pictures/Screenshots";
        };
        
        # Replay setup
        home.activation.createReplayDir = lib.hm.dag.entryAfter ["writeBoundary"] ''
            mkdir -p "$HOME/Videos/Replays"
        '';

        home.pointerCursor = {
            enable = true;
            name = "Adwaita";
            size = 16;
            package = pkgs.adwaita-icon-theme;

            gtk.enable = true;
            sway.enable = mkIf (cfg.sway.enable) true;
        };

        xdg = {
            userDirs.setSessionVariables = true;
            mime.enable = true;
            mimeApps = {
                enable = true;
                defaultApplicationPackages = with pkgs; [
                    mpv
                    eog
                    firefox
                    nautilus
                ];
            };
        };
    };
}

