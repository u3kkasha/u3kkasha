# Validation: WSL Keyring Session Integration

## Configuration checks

```bash
nix build .#checks.x86_64-linux.formatting --no-link
nix build .#configuration-tests --no-link
nix build .#vm-test-wsl-mock
nix build .#nixos-build .#nixos-wsl-build --no-link
```

The WSL mock test starts managed Bash and Nushell shells with synthetic `DISPLAY` and
`WAYLAND_DISPLAY` values, then checks those values in `systemctl --user show-environment`.
It also starts Nushell with no display variables and confirms shell startup succeeds.

## Live WSL Secret Service check

Use a temporary SecretSpec manifest and test value. Do not put a real credential in the
test manifest or command line.

1. Lock the persistent default keyring, then run a SecretSpec write with the keyring
   provider.
2. Confirm that the GNOME Keyring prompt appears in WSLg and unlock the collection with
   its existing password.
3. Read the test value back and compare it byte-for-byte with the input.
4. Delete the test item and the temporary manifest.

The checked-in environment does not contain the keyring password, and verification must
not print secret values to logs.
