{ pkgs, user, lib, inputs, ... }:
let
    docsDir = "/home/${user}/Notes";
    go_markdown_server = import ../../../../pkgs/go-markdown-server.nix { inherit pkgs; };
in
{
    imports = [ inputs.webserver.nixosModules.default ];

    networking.hostName = "server";
    boot.loader.grub.efiSupport = true;

    # Tmp Files
    systemd.tmpfiles.rules = [
        "d /var/lib/gonic/podcasts 0755 ${user} users -"
        "d /var/lib/gonic/playlists 0755 ${user} users -"
        "d ${docsDir} 0755 ${user} users -"
    ];

    # SSH Setup
    users.users.${user}.openssh.authorizedKeys.keys = [
       "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILKnY5DiA9KjX27MCMAX7rk55Tt1jDqemu9az6y9qKAp shared-nixos" 
    ];

    services.openssh = {
        enable = true;
        settings = {
            PasswordAuthentication = false;
            KbdInteractiveAuthentication = false;
            PermitRootLogin = "prohibit-password";
            AuthenticationMethods = "publickey";
        };
    };

    # Syncthing TS addr
    services.syncthing = {
        settings.options.listenAddresses = [ "tcp://100.66.5.15:22000" ];
        guiAddress = "0.0.0.0:8384";
    };

    # Gonic Setup
    systemd.services.gonic.serviceConfig = {
        ProtectHome = lib.mkForce "tmpfs";
        BindReadOnlyPaths = [ "/home/adam/Music" ];
        StateDirectory = "gonic";
        StateDirectoryMode = "0755";
    };

    services.gonic = {
        enable = true;
        settings = {
            music-path = "/home/${user}/Music";            
            podcast-path = "/var/lib/gonic/podcasts";            
            playlists-path = "/var/lib/gonic/playlists"; 
            listen-addr = "127.0.0.1:4747";
            scan-interval = 1440;
        };
    };

    # Webserver setup
    services.webserver = {
        enable = true;
        user = user;
        environmentVariables = {
            WEBSERVER_PORT = "1913";
        };
        passwordFile = "/home/adam/p.txt"; # TODO move file to sops
    };

    # Vivify Setup TODO add mkIf false
    # systemd.services.vivify = {
        # wantedBy = [ "multi-user.target" ];
        # after = [ "network.target" ];
        # environment = {
            # VIV_PORT = "4040";
            # VIV_TIMEOUT = "0";
        # };
        # serviceConfig = {
            # ExecStart = "${pkgs.vivify}/bin/vivify-server";
            # User = user;
            # Restart = "on-failure";

            # NoNewPrivileges = true;
            # PrivateTmp = true;
            # PrivateDevices = true;
            # ProtectProc = "invisible";
            # ProcSubset = "pid";
            # TemporaryFileSystem = [ "/:ro" ];
            # BindReadOnlyPaths = [ "/nix/store" docsDir ];
        # };
    # };

    systemd.services.go-markdown-server = {
        wantedBy = [ "multi-user.target" ];
        after = [ "network.target" ];
        environment = {
            CONTENT_DIR = "/home/${user}/Notes";
        };
        serviceConfig = {
            ExecStart = "${go_markdown_server}/bin/go-markdown-server";
            User = user;
            Restart = "on-failure";
        };
    };

    # Cockpit setup
    services.cockpit = {
        enable = true;
        openFirewall = true;
        port = 9090;
        settings = {
            WebService = {
                BindAddress = "127.0.0.1";
                Origins = lib.mkForce "http://dash.plapatine.win";
                AllowUnencrypted = true;
            };
        };
    };

    # Caddy Setup
    services.caddy = let
        mkReverseProxy = n: p: { 
            match = [ { host = [ "${n}.plapatine.win" ]; } ];
            handle = [
                {
                    handler = "reverse_proxy";
                    upstreams = [ { dial = ":${p}"; } ];
                }
            ];

        };
    in {
        enable = true;
        settings = {
            apps.http.servers = {
                proxy = {
                    automatic_https.disable = true;
                    listen = [ "100.66.5.15:80" ];
                    routes = [
                        (mkReverseProxy "panel" "1913")
                        (mkReverseProxy "subsonic" "4747")
                        (mkReverseProxy "dash" "9090")
                        (mkReverseProxy "sync" "8384")

                        (mkReverseProxy "notes" "8080")
                    ];
                };
            };
        };
    };

    environment.systemPackages = [ go_markdown_server ]; 

    networking.firewall.interfaces."tailscale0".allowedTCPPorts = [ 4040 80 ];
}
