{
  pkgs,
  lib,
  config,
  ...
}:

let
  inherit (lib) mkEnableOption mkIf;
  cfg = config.internal.wsl;
in
{
  options.internal.wsl = {
    enable = mkEnableOption "WSL-specific home configuration";
  };

  config = mkIf cfg.enable {
    home.packages = with pkgs; [
      wsl-open
    ];

    # WSLg sets these in each shell, while D-Bus-activated services inherit the
    # systemd user manager's environment. Keep keyring prompts connected to WSLg.
    programs.bash.initExtra = lib.mkAfter ''
      if [[ -n ''${DISPLAY:-} || -n ''${WAYLAND_DISPLAY:-} ]]; then
        ${pkgs.dbus}/bin/dbus-update-activation-environment --systemd DISPLAY WAYLAND_DISPLAY XAUTHORITY >/dev/null 2>&1 || true
      fi
    '';

    programs.nushell.extraConfig = lib.mkAfter ''
      if (($env.DISPLAY? | default "") != "" or ($env.WAYLAND_DISPLAY? | default "") != "") {
        try {
          ^${pkgs.dbus}/bin/dbus-update-activation-environment --systemd DISPLAY WAYLAND_DISPLAY XAUTHORITY out+err>| ignore
        } catch {
        }
      }
    '';

    # Optional: Alias xdg-open to wsl-open for better integration
    home.shellAliases = {
      open = "wsl-open";
    };
  };
}
