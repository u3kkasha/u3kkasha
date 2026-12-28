{
  pkgs,
  inputs,
  specialArgs,
}:

let
  username = specialArgs.internal.username;
in
pkgs.testers.runNixOSTest {
  name = "wsl-host-test";

  node.specialArgs = specialArgs;

  nodes.machine =
    { lib, ... }:
    {
      imports = [
        inputs.self.nixosModules.core
        inputs.nixos-wsl.nixosModules.default
        ../systems/x86_64-linux/nixos-wsl/default.nix
      ];

      # The host's WSL boot integration cannot run inside a QEMU test VM.
      # Everything else, including the real host module and HM user, is evaluated.
      wsl.enable = lib.mkForce false;
    };

  testScript = ''
    machine.wait_for_unit("multi-user.target")
    machine.succeed("loginctl enable-linger ${username}")
    uid = machine.succeed("id -u ${username}").strip()
    machine.wait_for_unit(f"user@{uid}.service")
    user_bus = (
      f"HOME=/home/${username} XDG_CONFIG_HOME=/home/${username}/.config "
      f"XDG_RUNTIME_DIR=/run/user/{uid} DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/{uid}/bus"
    )

    # WSL shell startup must make WSLg variables available to user services.
    machine.succeed(
      f"runuser -u ${username} -- env {user_bus} DISPLAY=:74 WAYLAND_DISPLAY=wayland-nu "
      f"${pkgs.nushell}/bin/nu --login -c 'systemctl --user show-environment' "
      "| grep -Fx 'DISPLAY=:74'"
    )
    machine.succeed(
      f"runuser -u ${username} -- env {user_bus} DISPLAY=:74 WAYLAND_DISPLAY=wayland-nu "
      f"${pkgs.nushell}/bin/nu --login -c 'systemctl --user show-environment' "
      "| grep -Fx 'WAYLAND_DISPLAY=wayland-nu'"
    )
    machine.succeed(
      f"runuser -u ${username} -- env {user_bus} DISPLAY=:73 WAYLAND_DISPLAY=wayland-bash "
      f"${pkgs.bashInteractive}/bin/bash -ic 'systemctl --user show-environment' "
      "| grep -Fx 'DISPLAY=:73'"
    )
    machine.succeed(
      f"runuser -u ${username} -- env {user_bus} DISPLAY=:73 WAYLAND_DISPLAY=wayland-bash "
      f"${pkgs.bashInteractive}/bin/bash -ic 'systemctl --user show-environment' "
      "| grep -Fx 'WAYLAND_DISPLAY=wayland-bash'"
    )

    # A headless shell still starts when WSLg variables are not provided.
    machine.succeed(
      f"runuser -u ${username} -- env -u DISPLAY -u WAYLAND_DISPLAY {user_bus} "
      f"${pkgs.nushell}/bin/nu --login -c exit"
    )

    # Verify Docker and Compose are usable by the configured user.
    machine.wait_for_unit("docker.service")
    machine.succeed("su - ${username} -c 'docker info'")
  '';
}
