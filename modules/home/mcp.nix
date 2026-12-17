{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

let
  inherit (lib) getExe getExe';
  semble = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.semble;
  codegraph = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.codegraph;
in
{
  # Packaged MCP servers. mcp-servers-nix evaluates these modules and merges
  # their generated commands into Home Manager's shared programs.mcp registry.
  mcp-servers.programs = {
    github = {
      enable = true;
      passwordCommand.GITHUB_PERSONAL_ACCESS_TOKEN = [
        (getExe config.programs.gh.package)
        "auth"
        "token"
      ];
    };

    nixos.enable = true;

    playwright.enable = true;
  };

  programs.mcp = {
    enable = true;
    servers = {
      # Hosted MCP servers remain remote: there is no local runtime to pin.
      context7 = {
        url = "https://mcp.context7.com/mcp";
        headers.Accept = "application/json, text/event-stream";
      };

      gh-grep.url = "https://mcp.grep.app";

      microsoft-learn.url = "https://learn.microsoft.com/api/mcp";

      nuxt.url = "https://nuxt.com/mcp";
      nuxt-ui.url = "https://ui.nuxt.com/mcp";

      # Semble is packaged by llm-agents.nix and exposes a dedicated MCP entry
      # point, so it needs no Python environment or runtime dependency resolver.
      semble.command = getExe' semble "semble-mcp";

      # CodeGraph's packaged MCP transport uses `serve --mcp` over stdio.
      codegraph = {
        command = getExe codegraph;
        args = [
          "serve"
          "--mcp"
        ];
      };

      # Pin the experimental server source while letting uvx manage its Python
      # runtime dependencies; ast-grep itself comes from the nixpkgs package.
      ast-grep = {
        command = getExe' pkgs.uv "uvx";
        args = [
          "--from"
          "git+https://github.com/ast-grep/ast-grep-mcp.git@b1fc10b2bee45a6996b307ac2fffe7308defdeed"
          "ast-grep-server"
        ];
        env.AST_GREP_PATH = getExe pkgs.ast-grep;
      };
    };
  };

  home.packages = [ pkgs.ast-grep ];
}
