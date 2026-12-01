# httpwall-formula

The state `httpwall` installs the HTTPWall script from its signed repository on Debian, Ubuntu and the RHEL family,
writes `/etc/httpwall/httpwall.toml` from the pillar (checked with `httpwall config check` first), and runs the
services. Pillar: see `pillar.example`.

With gitfs (pygit2 or GitPython on the master, or on the minion for `salt-call --local`):

```yaml
fileserver_backend:
  - roots
  - gitfs
gitfs_remotes:
  - https://github.com/httpwall/salt.git:
    - base: v0.1.0
```

Then `salt '*' state.apply httpwall`.

The formula is MIT licensed; the script it installs is freeware under its EULA.
