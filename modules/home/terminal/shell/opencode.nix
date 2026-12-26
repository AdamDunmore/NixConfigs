{ lib, config, pkgs, ... }:

let
    cfg = config.settings.modules.home.terminal.shell.opencode;
    model_small = "granite4.1:3b";
    model_large = "qwen3.8:27b";
    inherit (lib) mkIf;
in
{
    config = mkIf cfg.enable {
        programs.opencode = {
            enable = true;
            settings = {
                model = "ollama/${model_small}";

                provider = { 
                    google = {
                        options = {
                            apiKey = "{file:/run/secrets/google_api_key}";
                        };
                    };
                    ollama = mkIf config.settings.modules.nixos.services.ai.enableLocal {
                        npm = "@ai-sdk/openai-compatible";
                        name = "Ollama";
                        options = {
                            baseURL = "http://127.0.0.1:11434/v1";
                        };

                        models = {
                            "${model_small}" = {
                                name = model_small;
                                tools = true;
                            };

                            "${model_large}" = {
                                name = model_large;
                                tools = true;
                            };
                        };
                    };
                };
            };

            extraPackages = with pkgs; [
                git
                ripgrep
                fd
                jq
            ];
        };
    };  
}
