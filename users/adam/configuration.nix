{ pkgs, user, ... }:

let
    custom-pkgs = import ../../pkgs/default.nix { inherit pkgs; };
in
{
    config = {
        services.udev.packages = [ custom-pkgs.vertoxr ];
        users.users.${user}.extraGroups = [ "input" ];
    };
}
