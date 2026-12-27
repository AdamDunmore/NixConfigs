{ pkgs, user, lib, inputs, config, ... }:
let
    docsDir = "/home/${user}/Notes";
    go_markdown_server = import ../../../../pkgs/go-markdown-server.nix { inherit pkgs; };
    hermesGooglePlugin = pkgs.runCommand "google" {} ''
        cp -r ${pkgs.fetchFromGitHub {
            owner = "NousResearch";
            repo = "hermes-official-plugins";
            rev = "035163ebd1e1163f5ae3bb9a4510781372ace7ca";
            hash = "sha256-NMH9ewK2FN5450U8zs9oQCCc2vVpaQ6SHS2mAl0fplA=";
        }}/google $out
    '';
in
{
    imports = with inputs; [ 
        hermes-agent.nixosModules.default
        webserver.nixosModules.default
    ];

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
        enable = false;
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
                    # listen = [ "100.66.5.15:80" ];
                    listen = [ ":80" ];
                    routes = [
                        (mkReverseProxy "panel" "1913")
                        (mkReverseProxy "subsonic" "4747")
                        # (mkReverseProxy "dash" "9090")
                        (mkReverseProxy "sync" "8384")
                        (mkReverseProxy "notes" "8080")
                    ];
                };
                hermes = {
                    automatic_https.disable = true;
                    listen = [ "100.66.5.15:9120" ];
                    routes = [
                        {
                            handle = [
                                {
                                    handler = "reverse_proxy";
                                    upstreams = [ { dial = "127.0.0.1:9120"; } ];
                                }
                            ];
                        }
                    ];
                };
            };
        };
    };

    # Cloudflare Tunnels
    services.cloudflared = {
        enable = true;
        tunnels."0c1e7c02-f177-4bd2-90bd-7bac223fb024" = {
            credentialsFile = config.sops.secrets.cloudflare_token.path;
            certificateFile = config.sops.secrets.cloudflare_cert_file.path; 
            default = "http_status:404";
            ingress = {
                "*.plapatine.win" = "http://127.0.0.1:80"; 
                "plapatine.win" = "http://127.0.0.1:80"; 
            };
        };
    };

    # Hermes Agent
    sops.secrets = {
        hermes_dashboard_password = {
            key = "hermes_dashboard_password";
        };
        hermes_dashboard_secret = {
            key = "hermes_dashboard_secret";
        };
    };

    sops.templates."hermes-env" = {
        content = ''
            GOOGLE_API_KEY=${config.sops.placeholder.google_api_key}
            HERMES_DASHBOARD_BASIC_AUTH_USERNAME=${user}
            HERMES_DASHBOARD_BASIC_AUTH_PASSWORD=${config.sops.placeholder.hermes_dashboard_password}
            HERMES_DASHBOARD_BASIC_AUTH_SECRET=${config.sops.placeholder.hermes_dashboard_secret}
        '';
        mode = "0400";
    };

    services.hermes-agent = {
        enable = true;
        addToSystemPackages = true;
        environmentFiles = [ config.sops.templates."hermes-env".path ];
        extraPlugins = [ hermesGooglePlugin ];
        settings = {
            plugins.enabled = [ "google" ];
            model = {
                provider = "gemini";
                default = "gemini-3.8-flash";
            };
            dashboard = {
                trusted_proxies = [ "127.0.0.1" ];
            };
            webapp = {
                enabled = true;
                host = "127.0.0.1";
                port = 9120;
                public_url = "http://100.66.5.15:9120";
            };
        };
    };

    networking.firewall.interfaces."tailscale0".allowedTCPPorts = [ 4040 80 9120 ];
}
