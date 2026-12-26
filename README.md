# wmaker-extras-aur

Window Maker packaging and a collection of Window Maker dockapps for Arch Linux / AUR, combined into a single repository.

## Repository Layout

| Directory | Description |
| --- | --- |
| [`wmaker-git-aur/`](wmaker-git-aur/) | Arch Linux (`PKGBUILD`) packaging for [Window Maker](https://www.windowmaker.org/), built from upstream `master` (`repo.or.cz/wmaker-crm.git`). |
| [`dockapps-aur/`](dockapps-aur/) | Collection of **106** Window Maker dockapp source directories (plus `dockapps-cli`) from [`repo.or.cz/dockapps`](https://repo.or.cz/dockapps). |

---

## `wmaker-git-aur/` — Window Maker (`master`) Package

Arch Linux packaging for Window Maker built directly from upstream's `master` branch. See [`wmaker-git-aur/README.md`](wmaker-git-aur/README.md) for the full reference.

### Contents

- **`PKGBUILD` & `.SRCINFO`** — Builds `wmaker-git-aur` from `https://repo.or.cz/wmaker-crm.git#branch=master` with all core features, X extensions, image formats, Pango, and `.po` translations enabled.
- **`upstream/`** — Snapshot of the upstream Window Maker source tree for diffing, dependency auditing, and license syncing (now tracked directly as regular files rather than a Git submodule).
- **`update.sh`** — Maintenance script supporting `--skip-test` and `--test-only` to check upstream changes, sync licenses, update `pkgver`/`.SRCINFO`, and run a Podman build/conflict test against official `extra/windowmaker`.
  > **Note:** `update.sh`'s upstream-pull step still expects `upstream/` to be a Git submodule. Because this repo now tracks `upstream/` directly, `--test-only` works as-is while pulling upstream updates needs either a submodule or manual refresh.
- **`LICENSE` & `COPYING.WTFPL`** — Preserved upstream license files.

### Quick Install

```bash
cd wmaker-git-aur
makepkg -si
```

> Requires `base-devel` and `git` (`pacman -S --needed base-devel git`).

### Highlights

- **Conflicts & provides:** Provides `windowmaker` and `wmaker`; conflicts with `windowmaker`, `wmaker`, and `wmaker-git`.
- **Config preservation:** Lists all five `/etc/WindowMaker/*` files in `backup=()`, while `~/GNUstep/` is never touched by `pacman`.
- **Additional features over `extra/windowmaker`:** Enables `libjxl` (JPEG XL), `libarchive` (archive browsing in `wmiv`), `libxres` (XRes), and `libxkbfile` (XKB keyboard layout lock via `--enable-modelock`), plus `--enable-usermenu`, `--enable-wmreplace`, Xinerama, RandR, Pango, and all available translations.
- **Convenience symlink:** Links `/usr/bin/WPrefs` → `/usr/lib/GNUstep/Applications/WPrefs.app/WPrefs`.

---

## `dockapps-aur/` — Window Maker Dockapps Collection

A collection of small dockable X11 tiles (larger than tray icons, smaller than full apps) originally hosted at [`https://repo.or.cz/dockapps`](https://repo.or.cz/dockapps). Issue tracker: [`github.com/window-maker/dockapps/issues`](https://github.com/window-maker/dockapps/issues). See [`dockapps-aur/readme.md`](dockapps-aur/readme.md) for upstream notes.

### What's Inside (106 subdirectories)

Includes libraries, tools, and classic dockapps across categories such as:

- **System & hardware monitors:** `wmacpi`, `wmacpiload`, `wmapm`, `wmbatteries`, `wmbattery`, `wmcore`, `wmcpufreq`, `wmcpuload`, `wmfsm`, `wmfu`, `wmgtemp`, `wmhdplop`, `wmload`, `wmlongrun`, `wmmemfree`, `wmmemload`, `wmmon`, `wmpower`, `wmSMPmon`, `wmsupermon`, `wmthrottle`, `wmtop`, `asmon`, `cputnik`, `Temperature.app`
- **Clocks, calendars & weather:** `pclock`, `wmCalClock`, `wmcalclockkbd`, `wmcalendar`, `wmclock`, `wmclockmon`, `wmhexaclock`, `wmitime`, `wmmoonclock`, `wmspaceweather`, `wmsun`, `wmtime`, `wmtz`, `wmwork`
- **Audio & media:** `AlsaMixer.app`, `asbeats`, `ascd`, `wmcdplay`, `wmix`, `wmmixer`, `wmmixer-alsa`, `wmmp3`, `wmradio`, `wmsmixer`, `wmtv`, `wmusic`, `wmwebcam`
- **Network & mail:** `wmail`, `wmbiff`, `wmckgmail`, `wmdonkeymon`, `wmfemon`, `wmget`, `wmifinfo`, `wmifs`, `wmisdn`, `wmjmail`, `wmnet`, `wmpop3`, `wmpop3lb`, `wmppp.app`, `wmtunlo`, `wmwifi`, `wmwlmon`, `wmymail`, `yawmppp`
- **Desktop utilities & launchers:** `buttonmaker`, `cnslock`, `fookb`, `wmappkill`, `wmArchUp`, `wmbutton`, `wmcalc`, `wmcapshare`, `wmcliphist`, `wmcp`, `wmframepic`, `wmgrabimage`, `wmjiface`, `wmkeys`, `wmmenu`, `wmmisc`, `wmpager`, `wmressel`, `wmshutdown`, `wmsm.app`, `wmswallow`, `wmthemech`, `wmtrash`, `wmxres`, `wmxss`
- **Games & amusements:** `washerdryer`, `wmcube`, `wmdots`, `wmfortune`, `wmglobe`, `wmMatrix`, `wmomikuzi`, `wmtetris`, `wmtictactoe`
- **Libraries & CLI tooling:** `libdockapp` (directory), `dockapps-cli` (Python CLI script)

### General Build Instructions

Always check the individual app's `README` first. For most dockapps:

```bash
cd dockapps-aur/<app-name>

# If no configure script exists:
autoreconf -fi   # or ./autogen.sh

# Older C sources often need -fcommon to avoid multiple-definition linker errors:
CFLAGS="-fcommon" bash ./configure

make
sudo make install
```

*(If a previous `make` failed, run `make clean` before rebuilding with `-fcommon`.)*

---

## Licenses

- **This repository:** MIT License — see [`LICENSE`](LICENSE).
- **`wmaker-git-aur/` & Window Maker:** `GPL-2.0-or-later` ([`wmaker-git-aur/LICENSE`](wmaker-git-aur/LICENSE)) and `WTFPL` ([`wmaker-git-aur/COPYING.WTFPL`](wmaker-git-aur/COPYING.WTFPL)).
- **`dockapps-aur/`:** Each dockapp carries its own license file inside its subdirectory.
