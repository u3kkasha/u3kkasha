# Research: WSL Keyring Session Integration

## Decision: Import only display variables into the user manager and D-Bus

**Decision**: Run `dbus-update-activation-environment --systemd DISPLAY
WAYLAND_DISPLAY XAUTHORITY` from WSL-only Bash and Nushell startup when a display variable
is available.

**Rationale**: The live shell has `DISPLAY=:0` and `WAYLAND_DISPLAY=wayland-0`, while
`systemctl --user show-environment` initially had neither. The WSL mock can verify that
each shell publishes its current values. Limiting the imported names avoids copying
credentials or unrelated shell state into every user service.

**Alternatives considered**:

- Import `--all`: rejected because the shell may contain credentials and the repository
  requires credential scope to remain explicit.
- Add a standalone keyring daemon: rejected because D-Bus activation already starts the
  Secret Service, and a user service cannot discover WSLg variables that arrive only in
  the interactive shell.
- Store or automatically pass the keyring password: rejected because it would place a
  credential in configuration or another persistent secret channel.

## Decision: Keep password-based unlock explicit

**Decision**: Preserve the existing GNOME Keyring password and require the user to unlock
the persistent default collection when it is locked.

**Rationale**: A first SecretSpec write failed while the default collection was
unavailable. After the user unlocked it, SecretSpec wrote and read back the same probe
value. The session collection and the default persistent collection are distinct; the
session collection is not durable storage.

**Alternatives considered**:

- Automatically unlock at WSL start: rejected because WSL's automatic login does not
  provide the keyring password and no secure password source was requested.
- Rely on a temporary session collection: rejected because its values do not persist
  across logout.

## References

- [NixOS Secret Service guidance](https://wiki.nixos.org/wiki/Secret_Service) describes
  the temporary `session` collection and the D-Bus prompt environment requirement.
- [NixOS GNOME Keyring module](https://github.com/NixOS/nixpkgs/blob/master/nixos/modules/services/desktops/gnome/gnome-keyring.nix)
  enables the keyring daemon, D-Bus services, and PAM login integration. The locked
  configuration evaluates `security.pam.services.login.enableGnomeKeyring = true`.
- [SecretSpec Keyring provider](https://secretspec.dev/providers/keyring/) uses Linux
  Secret Service for read and write operations.
