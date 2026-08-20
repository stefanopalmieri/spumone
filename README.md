# Spumone Space Program — Reproducible Debian + Pi via Nix + Home Manager

Welcome aboard the **Spumone Space Program**.

This repository freeze-dries a complete Debian workstation into a portable,
reproducible Home Manager flake. Think of it as astronaut ice cream: all the
flavor of a hand-tuned desktop, stripped of moisture and mystery, ready to
reconstitute on any fresh Debian netinst.

## Flavor profile

- **Base**: Debian 13 "trixie" netinst — minimal, no desktop task, no
  display manager (12 "bookworm" works too)
- **Mission control**: Emacs 30 + Spacemacs, evil-mode (vim-style), with vterm + ghostel terminals
- **Onboard AI**: Pi coding agent (npm wrapper)
- **Helmet HUD**: Starship prompt, spumone powerline theme
- **Alignment**: Chaotic Evil. `hjkl` or die.
- **Viewport**: Chromium
- **Secrets**: `pass` (password-store) on GnuPG, agent prompt via `pinentry-tty`
- **Launch**: `startx` from tty1 — no display manager. `.zlogin`
  auto-fires `startx` on login (one password, lands straight in i3);
  `~/.xinitrc` sources the Nix profile and `exec i3`.

The palette is Spacemacs-dark gelato: purple `#5d4d7a`, blue `#4f97d7`,
magenta `#bc6ec5`, on a near-black `#292b2e` cone. Ghostly terminals
flicker in the purple glow — ghostel channels the specter of Ghostty's VT
engine from beyond the veil.

## Coming from Lubuntu?

The base used to be Lubuntu; it is now plain Debian. Nothing
Lubuntu-specific remains: the apt names (`zsh`, `build-essential`,
`cmake`, `libvterm-dev`) are identical, and `just bootstrap` installs
everything a minimal netinst lacks — X (`just xorg`) and PipeWire
(`just audio`). The i3 binary and the polkit agent ship with Home
Manager itself (`home.nix` `home.packages`). The Core 2 Duo SIGILL
workaround (apt `cmake` via `just vterm-deps`) is CPU-specific, not
distro-specific, and stays; so does the parametric `username` threading
(`home.nix` ← `flake.nix extraSpecialArgs`).

Reconstituting onto an *existing* Lubuntu instead? Every recipe no-ops
cleanly: Lubuntu already ships X and PipeWire (each recipe guards on its
binary), the polkit-agent probe falls back to whatever agent the distro
ships, and `just startx`'s DM check simply finds the DM and disables it.

## Pre-flight checklist (fresh Debian netinst)

This repo is a **Nix flake** — no channels needed. It pins `nixpkgs-unstable`
and `home-manager` master in `flake.lock`, so every capsule gets the same
freeze-dried packages. Nix itself installs **multi-user** via the Determinate
Systems installer (systemd `nix-daemon`, flakes enabled by default).

> **Crew manifest is parametric.** `home.nix` is user-agnostic — it takes
> `username` via `extraSpecialArgs` from `flake.nix`'s `mkHome` helper. The
> flake exposes `homeConfigurations.stefano = mkHome "stefano"`; activate with
> `home-manager switch --flake .#stefano` (or just `--flake .` when run as
> `stefano`, since home-manager defaults the config name to `$USER`). Flying
> under a different callsign? Add `homeConfigurations.<name> = mkHome
> "<name>";` to `flake.nix` — the home module, the lock-on-suspend service
> (via `just startx`), and `home.sessionPath` all pick up the new user with no
> further edits. (Named outputs rather than `$USER` at eval time because pure
> flake evaluation can't read the environment — `builtins.getEnv "USER"`
> returns empty without `--impure`, which we don't want to require.)
>
> **Host-specific tweaks via per-host outputs.** `mkHome` takes a `host`
> attrset of traits (threaded in as `extraSpecialArgs.host`) that opts into
> machine-specific tweaks. Pure flake eval can't read the hostname, so each
> host gets its own named output rather than auto-detecting at eval time.
> An attrset (rather than a boolean flag) ages better — adding a new trait
> is just a new key + snippet, with no new output plumbing. Each trait maps
> to a tweak snippet appended to the base i3 config. Currently:
>
> - `homeConfigurations.stefano` — base config (`mkHome "stefano" {}`).
> - `homeConfigurations.stefano-x61` — base + the `lowres` trait
>   (`mkHome "stefano" { lowres = true; }`), which appends `i3/lowres.conf`
>   (`floating_maximum_size 1000 x 700` + centered dialogs) so file-chooser
>   / print dialogs fit the ThinkPad X61's 1024×768 panel.
> - `homeConfigurations.stefano-lenovo` — base + `lowres` too: the Lenovo's
>   1366×768 panel shares the X61's *height*, so the same 1000×700 cap
>   fits (768 − 28 px i3bar = 740 usable); no separate `lowres-1366`
>   snippet is warranted for a width we don't need to shrink.
>
> Activate on the X61 with `home-manager switch --flake .#stefano-x61`; on
> higher-res hosts keep using `.#stefano` and the cap won't apply. To support
> another host, add `homeConfigurations.<name> = mkHome "<name>" { ... };` to
> `flake.nix` with the relevant traits. To add a new trait, add a key to the
> `host` attrset and a matching `optionalString` + snippet file in
> `home.nix` (e.g. `host.hidpi` → `i3/hidpi.conf`).
>
> Note: snippet files are read at pure-flake eval time via
> `builtins.readFile`, so any *new* snippet file must be `git add`-ed before
> `home-manager switch` can see it (an untracked file is invisible to the
> evaluator).

### 0. Base system (Debian 13 "trixie" netinst)

Minimal install — no desktop task, no display manager; boot must land at the
tty1 login prompt. Two installer gotchas:

- **Leave the root password empty** when creating your user. That is
  Debian's convention for "install `sudo`, add my user to the `sudo`
  group"; with a root password set, no sudo gets configured and every
  `just` recipe that pipes through sudo stalls. (Already set one? From a
  root shell: `apt install sudo && usermod -aG sudo $USER`, re-login.)
- **Nonfree firmware for wifi.** Bookworm-era and later installers can
  include closed-source firmware — tick that option, or have
  `firmware-iwlwifi` / `firmware-realtek` (as applicable) on a second
  medium.

### 1. Install Nix (Determinate, multi-user)

```bash
curl --proto '=https' --tlsv1.2 -sSf -L \
  https://install.determinate.systems/nix | sh -s -- install
. /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
```

### 2. Clone the gelato capsule

```bash
git clone <your-repo-url> ~/.config/home-manager
cd ~/.config/home-manager
```

### 3. Activate from the flake

The flake's `homeConfigurations.stefano` pins Home Manager itself, so no
`home-manager` CLI or channels are required — build the activation package and
run it directly:

```bash
nix build .#homeConfigurations.stefano.activationPackage
./result/activate
```

Or invoke the pinned Home Manager from the flake input:

```bash
nix run github:nix-community/home-manager -- switch --flake .#stefano
```

## Daily flight ops

From `~/.config/home-manager`:

```bash
home-manager switch --flake .#stefano   # rehydrate config changes
nix flake update                          # refresh pinned inputs
home-manager switch --flake .#stefano     # rebuild with new inputs
git add flake.lock && git commit -m "flake update"
```

### Post-activation one-offs (outside the freezer)

Some steps are too chewy for Home Manager: system packages, login-shell
changes, and a writable git working tree. They are automated by a `Justfile`
(driven by [`just`](https://github.com/casey/just), which Home Manager
installs). After activating on a fresh install, run:

```bash
cd ~/.config/home-manager
just bootstrap
```

`just bootstrap` primes sudo once, then runs every recipe in order; each is
idempotent, so re-running after tweaks is safe. `just --list` prints the menu;
run `just verify-i3` after your first i3 login. The commands live in the
`Justfile`; the *why* behind each step is below.

- **`login-shell`** — installs the **system** zsh and sets it as the login
  shell. **Never** point the login shell at the Nix zsh
  (`~/.nix-profile/bin/zsh`): that binary is a symlink into `/nix/store`, is
  not in `/etc/shells`, can be garbage-collected, and gets deleted if `/nix`
  is wiped — locking you out of graphical and TTY logins. Home Manager still
  owns `~/.zshrc` / `~/.zshenv` (starship, aliases, Nix PATH); only the
  *login* shell must be the stable apt binary. (Run `chsh -s $(which zsh)` and
  you resolve to the nix symlink — a classic EVA leak.)
- **`xorg`** — the X server, `xinit` and xkb tools. A minimal Debian netinst
  has no desktop task to ship them; `~/.xinitrc` needs `startx` and
  `setxkbmap` (from `x11-xkb-utils`). (The `i3` *binary* and the polkit
  agent are Home-Manager-managed — see `home.nix` `home.packages`; only
  i3's *config* and the agent-picker script need the session PATH.)
- **`audio`** — the PipeWire stack (`pipewire-audio` = pipewire +
  wireplumber + pipewire-pulse/alsa) plus the systemd user services, so the
  i3 volume/mute keys (`wpctl`) work. A minimal netinst has no sound server.
- **`startx`** — replaces the display manager with a `startx` flow:
  installs + enables `startx/lock-on-suspend.service` (so suspend / lid-close
  locks the screen, since there's no DM to re-prompt on resume) and disables
  the display manager — gdm3, sddm, lightdm, … (watch out: the netinst's
  desktop task is pre-ticked and ships GNOME + gdm) — so boot lands at the
  tty1 login prompt. The session launch itself —
  `.zlogin` → `startx` → `~/.xinitrc` → `i3` — is fully Home-Manager-managed
  (see `programs.zsh.loginExtra` and `home.file.".xinitrc"` in `home.nix`);
  this recipe only handles the system-level pieces HM can't.
- **`vterm-deps`** — installs `build-essential cmake libvterm-dev` (apt, **not**
  Nix) for Spacemacs's vterm/multivterm layers, which compile a C module
  against libvterm on first install. Home Manager does **not** ship a C
  compiler or `make` (those aren't user dotfiles). Crucially, the **Nix**
  `cmake` must be avoided on this machine: it links `librhash.so`, whose
  `rhash_md5_process_block` is built with the SSE4.1 `pinsrd` instruction,
  and this Core 2 Duo T7250 (SSSE3 max — no SSE4.1) executes it → `SIGILL`
  mid-configure (strace confirms `ILL_ILLOPN` inside `librhash.so.1`). cmake
  dies before writing a Makefile, so the subsequent `make` reports `No targets
  specified and no makefile found` — the visible symptom. The apt
  `/usr/bin/cmake` links the baseline-x86-64 glibc and works, so `cmake` and
  `libvterm-neovim` were removed from `home.nix`'s `home.packages` (only
  `libtool`, a shell wrapper with no SSE deps, stays). `libvterm-dev` puts
  `vterm.h` + `libvterm.so` under `/usr`, so vterm's `CMakeLists.txt`
  `find_path`/`find_library` pick it up directly (no vendored build, no
  `CMAKE_PREFIX_PATH` needed). Rebuild vterm after `home-manager switch` with
  `rm -rf build && cmake .. && cmake --build .` from the vterm package dir.
- **`spacemacs`** — clones Spacemacs into `~/.emacs.d`. Home Manager only ships
  the `~/.spacemacs` dotfile; the distribution is a writable working tree
  (downloads packages/cache at runtime), so it can't be a read-only Nix-store
  symlink. Spacemacs does **not** auto-bootstrap — a plain stub `~/.emacs.d`
  (just `auto-save-list/` / `eln-cache/`) means Emacs loads vanilla defaults
  and silently ignores `.spacemacs`. After cloning, launch Emacs once; on
  first run Spacemacs reads `~/.spacemacs`, installs the declared layers, and
  regenerates `~/.emacs.d` from there on.
- **`verify-i3`** — manual post-login checks (can't be automated): confirm
  `$mod+d` (rofi), `$mod+b` (chromium), `$mod+Return` (terminal/emacs vterm),
  and the volume/mute keys actually work after your first i3 login. i3 —
  like rofi/picom/dunst/chromium/emacs — launches everything by bare name,
  so the Nix profile must be on the session PATH. With `startx` this is
  handled by `~/.xinitrc`, which sources the Nix profile before `exec i3` —
  so the old display-manager PATH-sanitization footgun is gone. If bare-name
  launches fail, check that `~/.xinitrc`'s
  `~/.nix-profile/etc/profile.d/nix.sh` line ran (there is no DM and
  `~/.xprofile` is not read). If volume keys do nothing, run `just audio`;
  if privileged actions never prompt, the polkit agent is missing — it is
  Nix-shipped (`polkit_gnome` in `home.nix`) and i3's startup execs
  `~/.config/i3/scripts/polkit-agent.sh`, which probes
  `~/.nix-profile/libexec/` first (distro agents as fallback); relogin after
  `home-manager switch` or run the probe by hand.
- **`net`** *(optional — not part of `bootstrap`)* — installs and enables
  NetworkManager. A netinst drives the wired NIC via ifupdown, which keeps
  working; run this only if you want NM managing links (wifi, hotplug). If
  you do, delete the matching stanza from `/etc/network/interfaces` or
  ifupdown and NM will fight over the device.

### Not automated (manual EVA on a true nuke)

- **Apt-managed base**: the Debian OS itself, the X server, and any apt
  packages (e.g. the Chrome `.deb`) are outside Nix — reinstall those
  separately.
- **SSH/GPG keys, browser profile, other dotfiles**: back these up separately;
  they are not declared in `home.nix`.

## Orbital notes

- **Bluetooth (X61's BT 2.0 chip)**: The Broadcom BCM2045B is a Bluetooth 2.0
  controller. Two gotchas: (1) `blueman-applet.service` is a systemd *user*
  service that DBus-activates with no DISPLAY under startx, so it crashes and
  Bluetooth Manager appears to hang — fixed by the
  `systemd/user/blueman-applet.service.d/display-env.conf` drop-in in home.nix.
  (2) `bluetoothctl scan on` only keeps discovery alive while the client stays
  connected; a one-shot `bluetoothctl scan on` exits instantly and discovery
  stops before anything is found. Use `bt-pair` (declared in home.nix) which
  does scan + pair + trust + connect in one persistent session. `blueman` +
  `bluez` come from apt (`sudo apt install blueman bluez`).
- **Pi**: Not in nixpkgs, so it's installed via an npm wrapper script at
  `~/.local/bin/pi`.
- **No display manager**: boot lands at the tty1 getty login prompt (a
  Debian netinst often ships gdm3 via the pre-ticked desktop task;
  `just startx` disables any display manager it finds). `.zlogin` (`programs.zsh.loginExtra`) detects
  tty1 with no `$DISPLAY` and `exec startx`; `~/.xinitrc`
  (`home.file.".xinitrc"` → `startx/xinitrc`) sources the Nix profile, sets
  Caps↔Esc, and `exec i3`. There is no bare exit-i3 keybind: leaving i3 goes
  through the power menu (`Mod+Shift+x` → Logout → `i3-msg exit`) → startx
  dies → shell dies → back at the login prompt. (`Mod+Shift+e` is the emacs
  scratchpad, not exit.) The chain fires **only on tty1**, so logging
  into tty2+ for debugging gives a plain shell (your failsafe console).
- **Suspend lock**: `startx/lock-on-suspend.service` runs `i3lock -c 292b2e`
  (Spacemacs `bg1`, matching the `$mod+Escape` i3 binding) before `sleep.target`.
  Installed + enabled by `just startx`. No DM means no auto re-prompt on
  resume, so this service is what keeps a closed lid locked. There is no
  auto-lock on manual VT-switch — hit `$mod+Escape` first.
- **Starship**: Config is supplied as raw TOML via `xdg.configFile`
  (`starship.toml`). The spumone palette (red → white → white → green → green)
  uses colors exclusively from nashamri/spacemacs-theme.
- **Spacemacs layers**: emacs-lisp, helm, multiple-cursors, shell (vterm),
  treemacs, ghostel.
- **Embrace the Evil**: `evil-ghostel` gives you `dd`, `ciw`, and `p` inside
  your terminal. If you only knew the power of the dark side.
- **Shell sourcing**: `home.nix` (`programs.zsh.envExtra`) and `~/.profile`
  source `nix-daemon.sh` (with a fallback to `nix.sh`) so `~/.nix-profile/bin`
  is on PATH.
- **Bar garnish**: i3bar has no native border, so a second 1px
  Spacemacs-purple (`#5d4d7a`) bar is stacked under the main bar, fed by an
  empty-status script. After changing bar blocks, use `i3-msg restart` (not
  `reload`) so the new bar process spawns.
- **QTerminal color scheme**: `Spacemacs.colorscheme` is shipped via
  `xdg.dataFile` to `~/.local/share/qterminal/color-schemes/`, **not** beside
  `qterminal.ini`. QTerminal's `MainWindow::setupCustomDirs()` discovers user
  schemes two ways: (1) `QStandardPaths::locateAll(GenericDataLocation,
  "qterminal")` → `~/.local/share/qterminal/color-schemes/`, and (2)
  `QFileInfo(qterminal.ini).canonicalPath() + "/color-schemes"` → the dir
  beside the ini. Home Manager symlinks `qterminal.ini` into `/nix/store`, so
  mechanism (2) resolves through the symlink to `/nix/store` and that dir
  never exists — a scheme placed beside the ini is silently never registered
  and QTerminal falls back to its built-in **white-background** default.
  Mechanism (1) is independent of the ini symlink, so the scheme is reliably
  found under `$XDG_DATA_HOME`. If QTerminal ever launches with a white
  background after a rebuild, this is why.
- **Secrets & keys**: `pass` on GnuPG — `programs.password-store.enable` +
  `programs.gpg.enable`; the store lives at
  `~/.local/share/password-store` (pinned machine-wide via
  `home.sessionVariables.PASSWORD_STORE_DIR` — without it `pass` defaults
  to `~/.password-store`, a retired legacy copy), git-backed with an
  offsite mirror on `mini`.
  `services.gpg-agent` caches the key passphrase for 24 h and prompts via
  `pinentry-tty`: HM's agent unit ships no pinentry on PATH, so `extraConfig`
  pins `pinentry-program` explicitly (the curses dialog dies with "Screen or
  window too small" under the agent; plain-tty also works headless). The GPG
  key passphrase is itself a pass entry: `pass show gpg/master-passphrase`.
  Primary key ed25519, fingerprint
  `C4EA F095 E4B4 6059 C06C  1BB4 3F58 0ECC 3932 7F45`.

## Extra scoops to add

### Development
- **direnv** — load per-project environment variables automatically. Great
  for nix-shell or per-project tool versions. `programs.direnv.enable = true;`
- **fzf** — fuzzy finder, integrates with bash/emacs.
  `programs.fzf.enable = true;`
- **zoxide** — smarter `cd` command that learns your habits.
  `programs.zoxide.enable = true;`
- **lazygit** — terminal UI for git. `programs.lazygit.enable = true;`
- **tmux** — terminal multiplexer, pairs well with emacs.
  `programs.tmux.enable = true;`

### Emacs enhancements
- **emacs-overlay** — nix-community's Emacs overlay for bleeding-edge
  versions. Useful if you want emacs31/git builds.
- **tree-sitter** grammars — for better syntax highlighting in emacs.

### Networking
- **openssh** — SSH client config. `programs.ssh.enable = true;`
- **mosh** — mobile SSH (persistent connections over UDP). Add to
  `home.packages`.

### Nix-specific
- **agenix** — declarative secret management for NixOS/Home Manager.
- **nix-index** — quickly find which nixpkg provides a file.
  `programs.nix-index.enable = true;`
- **nh** — nice helper for nix commands (`nh os switch`, `nh home switch`).
  Add to `home.packages`.

---

## The NixOS endgame

The full-Nix migration is staged in-repo: `nixos/rehearsal.nix` (the
qemu rehearsal that validated every recipe mapping), `nixos/lenovo.nix`
+ `lenovo-hardware.nix` (this machine, declaratively), and
`nixos/MIGRATION.md` — the runbook. Read that last one before touching
the partition table.

---

*Buon volo*
