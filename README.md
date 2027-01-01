# Usage

```sh
# apply configuration
make

# to update deps
nix flake update

# to delete previous fingerprint & enroll (if applicable)
#
# NOTE: enrolling fingerprint for root is usually not what you
# want to do!
sudo fprintd-delete "$USER"
sudo fprintd-enroll "$USER"

# verify fingerprint
sudo fprintd-verify "$USER"

# to add samba shared folder (if applicable)
sudo mkdir -p /srv/shared
sudo chown -R lqr471814:users /srv/shared
chmod 0755 /srv/shared
```

# Notes

The flake will recursively import modules from `cfg/modules/shared`.

`cfg/modules/desktop` modules will be imported when `IS_DESKTOP`
is true, otherwise `cfg/modules/laptop` will be.

Currently, the `desktop` doesn't have a graphical shell so, so no
GUI packages should show up in `cfg/modules/desktop` or
`cfg/modules/shared`.

Overrides, helpers, and assets go in `cfg/support/`, outside
auto-discovery. Keep `hardware-configuration.nix` at the flake
root for each machine.

If you have a GUI application you want to run with `sudo`, simply
add it to `cfg/support/overlays.nix` and call the `fixSudoGui`
utility.

