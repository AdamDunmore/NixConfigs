{ pkgs, ... }:
{
    amethyst = import ./amethyst.nix { inherit pkgs; };
    beets-xtractor = import ./beets-xtractor.nix { inherit pkgs; };
    brave-origin = import ./brave-origin.nix { inherit pkgs; };
    cove = import ./cove.nix { inherit pkgs; };
    jackify = import ./jackify.nix { inherit pkgs; };
    openwf = import ./openwf.nix { inherit pkgs; };
    space-ninja-server = import ./space-ninja-server.nix { inherit pkgs; };
    vertoxr = import ./vertoxr.nix { inherit pkgs; };
    wfinfo-ng = import ./wfinfo-ng.nix { inherit pkgs; };
    wvkbd = import ./wvkbd.nix { inherit pkgs; };
}
