# emx

[emx](https://github.com/emergingrobotics/emx), a terminal editor with Emacs
keybindings that watches files other programs rewrite. Every host.

- The pinned release's `.deb` (`amd64` or `arm64`), checked against its published
  SHA-256, installed with apt. One static binary, `/usr/bin/emx`; no dependencies,
  no maintainer scripts.
- Skips the download when the pinned version is already installed, so a re-run is
  a no-op.
- Upstream has no apt repository yet, so `apt upgrade` does not move it: to
  upgrade, bump `emx_version` and both `emx_sha256` values in `defaults/main.yml`
  from the release's `checksums.txt`, then re-apply.

```sh
ansible-playbook -i localhost.ini highstate.yml --tags emx --check --diff
ansible-playbook -i localhost.ini highstate.yml --tags emx --ask-become-pass
```

## Check

    dpkg-query -W emx      # emx  0.0.10
    emx --version
