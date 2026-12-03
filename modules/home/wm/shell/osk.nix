{ config, lib, inputs, pkgs, ... }:

let
    # TODO
    # options: enable; systemd
    cfg = config.settings.modules.home.wm.shell.osk;
    custom-pkgs = import ../../../../pkgs/default.nix { inherit pkgs; };
    inherit (lib) mkIf;
in
{
    config = mkIf cfg.enable {
        # TODO implement toggling
        # kill -34 "$(ps -A | grep "wvkbd-deskintl" | cut -d ' ' -f 1)"
        systemd.user.services.osk = mkIf cfg.systemd {
            Unit = {
                Description = "On-Screen Keyboard service";
                After = [ "graphical-session.target" ];
            };

            Service = {
                ExecStart = "${custom-pkgs.wvkbd}/bin/wvkbd-deskintl --non-exclusive --dock left --ratio 0.7 --corner-radius 15 --hidden";
                Restart = "always";
            };

            Install = {
                WantedBy = [ "multi-user.target" ];
            };
        };
         
    };
}
