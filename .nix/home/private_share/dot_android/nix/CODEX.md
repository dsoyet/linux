# Codex CLI from the configured domestic mirrors

The system and Home Manager stay on their existing nixos-26.05 lock entries.
Only Codex is selected from the separate `nixpkgs-codex` input.

- Source archive: CERNET `nix-channels/nixos-unstable/nixexprs.tar.xz`.
- Binary packages: the existing substituters in `base.nix` (SJTU, CERNET, official fallback).
- `flake.lock` records the source archive hash. No unsigned binary cache was added.

Build only Codex, using cached binaries rather than compiling on this server:

```sh
cd /home/share/.android/nix
nix build .#codex --no-link --print-out-paths --max-jobs 0
```

Review/build the NixOS configuration, then activate when ready:

```sh
sudo nixos-rebuild build --flake /home/share/.android/nix#aliyun
sudo nixos-rebuild switch --flake /home/share/.android/nix#aliyun
codex --version
```

`switch` applies the complete configuration, including any other edits you have made.
The configuration edit and package verification do not by themselves activate a new system generation.

Update only the Codex source in future (keep the system and Home Manager pinned):

```sh
cd /home/share/.android/nix
nix flake update nixpkgs-codex --refresh
nix eval --raw .#codex.version
nix build .#codex --no-link --print-out-paths --max-jobs 0
```

The channel archive is a moving URL. Keep the source in the Nix store while using its
lock entry; if the old archive is no longer available after cache cleanup, explicitly
update this input rather than disabling hash verification.

Original flake.nix, base.nix, and flake.lock were backed up before modification to:

`/home/share/.local/state/codex-nix-backups/20261017-025942/`
