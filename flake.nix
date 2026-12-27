{
    description = "Nix Configs designed to run on any unix system";

    inputs = {
        nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
        nixpkgs-stable.url = "github:nixos/nixpkgs/nixos-26.05";

        home-manager.url = "github:nix-community/home-manager";
        home-manager.inputs.nixpkgs.follows = "nixpkgs";

        nixos-hardware.url = "github:NixOS/nixos-hardware/master";
        sops-nix.url = "github:Mic92/sops-nix";
        mnw.url = "github:Gerg-L/mnw";
        waybar.url = "github:alexays/waybar"; 
        nix-flatpak.url = "github:gmodena/nix-flatpak";
        jovian.url = "github:Jovian-Experiments/Jovian-NixOS";
        hermes-agent.url = "github:NousResearch/hermes-agent";
        neovim = {
            url = "github:AdamDunmore/NvimConfigs";
            inputs.nixpkgs.follows = "nixpkgs";
        };
        ags = {
            url = "github:Aylur/ags";
            inputs.nixpkgs.follows = "nixpkgs";
        };
        astal = {
            url = "github:Aylur/astal";
            inputs.nixpkgs.follows = "nixpkgs";
        };
        spicetify-nix = {
            url = "github:Gerg-L/spicetify-nix";
            inputs.nixpkgs.follows = "nixpkgs";
        };
        mango = {
            url = "github:mangowm/mango";
            inputs.nixpkgs.follows = "nixpkgs";
        };
        moonlight = {
            url = "github:moonlight-mod/moonlight";
            inputs.nixpkgs.follows = "nixpkgs";
        };
        watch-me.url = "git+ssh://git@github.com/AdamDunmore/watch-me.git";
        webserver.url = "github:AdamDunmore/WebServer";
    };

    outputs = { ... } @inputs:
    let
        # Options
        users = {
            default = {
                name = "Default";
                email = "example@example.com";
                hosts = [
                    { name = "default"; system = "x86_64-linux"; }
                ];
            };
            adam = {
                name = "Adam Dunmore";
                email = "adamfdunmore@gmail.com";
                hosts = [
                    { name = "laptop"; system = "x86_64-linux"; }
                    { name = "desktop"; system = "x86_64-linux"; }
                    { name = "steam-deck"; system = "x86_64-linux"; }
                    { name = "server"; system = "x86_64-linux"; }
                ];
            };
        };

        # Dev
        lib = inputs.nixpkgs.lib;
        systems = [
            "x86_64-linux"
        ];

        derivs = lib.listToAttrs (
            lib.concatLists (
                lib.mapAttrsToList
                    (user: user_info:
                        map (host:
                            lib.nameValuePair "${user}-${host.name}" {
                                inherit user;
                                host = host.name;
                                inherit (host) system;
                            }
                        ) user_info.hosts
                    )
                users
            )
        );
        forEachDeriv = f: lib.mapAttrs f derivs;
        forEachSystem = lib.genAttrs systems;
        makeArgModule = deriv: {
                    _module.args.pkgs-stable = import ./utils/pkgs.nix { nixpkgs = inputs.nixpkgs-stable; system = deriv.system; };
                    _module.args.user_info = users.${deriv.user};
        };
    in
    {             
        # nh home switch .
        # homeConfigurations = forEachUser (user: inputs.home-manager.lib.homeManagerConfiguration {
        #     inherit pkgs;
        #     modules = [ ./home ];
        #     extraSpecialArgs = lib.mergeAttrs arguments.home-manager {
        #             host = "default";
        #             inherit user;
        #     };
        # });

        # nh os switch . --hostname <host>
        nixosConfigurations = forEachDeriv (name: deriv: inputs.nixpkgs.lib.nixosSystem {
            system = deriv.system;
            modules = [
                { nixpkgs.pkgs = import ./utils/pkgs.nix { nixpkgs = inputs.nixpkgs; system = deriv.system; }; }
                ( makeArgModule deriv )
                ./options/default.nix

                ./users/${deriv.user}/hosts/${deriv.host}/settings.nix
                
                ./users/${deriv.user}/hosts/${deriv.host}
                ./modules/nixos

                inputs.home-manager.nixosModules.home-manager  {
                    home-manager = {
                        users.${deriv.user}.imports = [ 
                            ( makeArgModule deriv )

                            ./options/default.nix
                            ./users/${deriv.user}/hosts/${deriv.host}/settings.nix

                            ./users/${deriv.user}/hosts/${deriv.host}/home.nix

                            ./modules/home
                        ];
                        backupFileExtension = "bkp";
                        useGlobalPkgs = true;
                        useUserPackages = true;
                        extraSpecialArgs = {
                                inherit inputs;
                                inherit (deriv) host user system;
                        };
                    };
                }
            ];
            specialArgs = {
                inherit inputs;
                inherit (deriv) host user system;
            };
        });

        # Devshell
        # nix develop .#install
        devShells = forEachSystem(system: let
            pkgs = import ./utils/pkgs.nix { nixpkgs = inputs.nixpkgs; system = system; };  
        in {
            "install" = pkgs.mkShell {
                buildInputs = with pkgs; [
                    inputs.neovim.packages.${system}.default
                    nh
                    git
                ];
                shellHook = ''
                    echo ""
                    echo "Welcome to my nix configuration install" 
                    echo ""
                    echo "To get started run:"
                    echo "    sudo nixos-generate-config"
                    echo "    cp /etc/nixos/hardware-configuration.nix ./users/<user>/hosts/<host>/hardware-configuration.nix"
                    echo "    nh <os/home> switch . --hostname <user>-<host>"
                    echo ""
                    echo "Please note that the recommended user/host layout can be found in ./users/default/"
                '';
            };
        });
    };
}
