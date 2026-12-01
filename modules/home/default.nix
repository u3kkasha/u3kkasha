{
  pkgs,
  config,
  inputs,
  lib,
  internal,
  osConfig ? null,
  ...
}:

let
  inherit (internal)
    username
    homeStateVersion
    scanPaths
    themeFlavor
    ;
  modernWebGuidance = inputs.modern-web-guidance;
  nuxtUiSkill = inputs.nuxt-ui-skills;
  antfuSkills = inputs.antfu-skills;
  dotnetSkillSource = inputs.dotnet-skills;
  dotnetSkillEntries = lib.concatMap (
    plugin:
    let
      pluginSkills = "${dotnetSkillSource}/plugins/${plugin}/skills";
    in
    if builtins.pathExists pluginSkills then
      map
        (skill: {
          name = "${plugin}-${skill}";
          value = "${pluginSkills}/${skill}";
        })
        (
          builtins.filter (skill: builtins.pathExists "${pluginSkills}/${skill}/SKILL.md") (
            builtins.attrNames (builtins.readDir pluginSkills)
          )
        )
    else
      [ ]
  ) (builtins.attrNames (builtins.readDir "${dotnetSkillSource}/plugins"));
  dotnetSkills = builtins.listToAttrs dotnetSkillEntries;
in
{
  imports = scanPaths ./.;

  options.internal = {
    hostName = lib.mkOption {
      type = lib.types.str;
      default =
        if osConfig != null then
          osConfig.networking.hostName
        else
          throw "internal.hostName must be explicitly set for standalone Home Manager configurations";
      description = "The target hostname/system configuration name.";
    };

    gui = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Whether to enable GUI-related configurations.";
      };
    };
  };

  config = {
    programs.codex.skills = dotnetSkills // {
      modern-web-guidance = "${modernWebGuidance}/skills/modern-web-guidance";
      nuxt-ui = "${nuxtUiSkill}/skills/nuxt-ui";
      vue = "${antfuSkills}/skills/vue";
      nuxt = "${antfuSkills}/skills/nuxt";
    };

    programs.nix-skills = {
      enable = true;
      agents = [
        "codex"
      ];
      skills = [
        "nix-language"
        "nix-workflow"
        "nixpkgs-development"
        "nixos-operations"
        "home-manager"
        "devenv-project"
      ];
    };

    internal = {
      bash.enable = lib.mkDefault true;
      cli.enable = lib.mkDefault true;
      direnv.enable = lib.mkDefault true;
      devtools.enable = lib.mkDefault true;
      codex.enable = lib.mkDefault true;
      codegraph.enable = lib.mkDefault true;
      ghostty.enable = lib.mkDefault config.internal.gui.enable;
      helix.enable = lib.mkDefault true;
      nushell.enable = lib.mkDefault true;
      opencode.enable = lib.mkDefault true;
      nixd.enable = lib.mkDefault true;
      niri.enable = lib.mkDefault config.internal.gui.enable;
      wlsunset.enable = lib.mkDefault config.internal.gui.enable;
      utils.enable = lib.mkDefault true;
      snip.enable = lib.mkDefault true;
      specKit.enable = lib.mkDefault true;
      wsl.enable = lib.mkDefault false;
      yazi.enable = lib.mkDefault true;
      zellij.enable = lib.mkDefault true;
    };

    home.username = username;
    home.homeDirectory = "/home/${username}";
    home.pointerCursor = lib.mkIf config.internal.gui.enable {
      enable = true;
      name = "Bibata-Modern-Classic";
      package = pkgs.bibata-cursors;
    };

    home.sessionVariables = {
      EDITOR = internal.defaultEditor;
      VISUAL = internal.defaultEditor;
    };

    nix.package = lib.mkDefault pkgs.nix;

    home.stateVersion = homeStateVersion;

    catppuccin = {
      enable = true;
      autoEnable = true;
      flavor = themeFlavor;
    };
  };
}
