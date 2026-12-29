{ lib, config, ... }:
let
    cfg = config.settings.modules.nixos.base.timezone;
    prefs = config.settings.values.prefs;
    inherit (lib) mkIf;
in
{
    config = mkIf cfg.enable {

        time.timeZone = prefs.timeZone;
        i18n.defaultLocale = prefs.locale;
        i18n.extraLocaleSettings = {
            LC_ADDRESS = prefs.locale;
            LC_IDENTIFICATION = prefs.locale;
            LC_MEASUREMENT = prefs.locale;
            LC_MONETARY = prefs.locale;
            LC_NAME = prefs.locale;
            LC_NUMERIC = prefs.locale;
            LC_PAPER = prefs.locale;
            LC_TELEPHONE = prefs.locale;
            LC_TIME = prefs.locale;
        };
    };
}
