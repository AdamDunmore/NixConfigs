{ lib, ... }:
let
    inherit (lib) mkOption;
in
{
    options.settings.values.prefs = {
        timeZone = mkOption {
            type = lib.types.str;
            default = "Europe/London";
            example = "America/New_York";
            description = "Sets the system timezone";
        };
        locale = mkOption {
            type = lib.types.str;
            default = "en_GB.UTF-8";
            example = "en_US.UTF-8";
            description = "Sets the default system locale and LC_* settings";
        };
    };
}
