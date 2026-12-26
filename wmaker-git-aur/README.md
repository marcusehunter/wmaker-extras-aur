# wmaker-git-aur

Arch Linux (`PKGBUILD`) packaging for [Window Maker](https://www.windowmaker.org/), built straight from the upstream `master` branch (`https://repo.or.cz/wmaker-crm.git`).

## What's Included

- **`PKGBUILD` & `.SRCINFO`**: Builds `wmaker-git-aur` from upstream `master` with all core features, X extensions, graphic formats, Pango, and translations enabled.
- **`upstream/`**: Git submodule tracking Window Maker's `master` branch (`repo.or.cz/wmaker-crm.git`) for easy diffing, dependency auditing, and license syncing.
- **`update.sh`**: Automated maintenance script that pulls upstream `master`, checks `configure.ac` / `m4/` for dependency or feature flag changes, syncs licenses, updates `pkgver` and `.SRCINFO`, and builds/tests the package inside Podman.
- **`LICENSE` & `COPYING.WTFPL`**: Preserved license texts (see [Licenses](#licenses)).

## Installation

### From this repository

```bash
git clone https://github.com/marcusehunter/wmaker-git-aur.git
cd wmaker-git-aur
makepkg -si
```

> **Note:** `base-devel` and `git` are required to build the package (`pacman -S --needed base-devel git`).

### Conflicts with Official `windowmaker`

This package provides and conflicts with Arch Linux's official `windowmaker` package (and `wmaker`):

```
provides=('windowmaker' 'wmaker')
conflicts=('windowmaker' 'wmaker' 'wmaker-git')
```

If you already have `extra/windowmaker` installed, `pacman` will detect the conflict and prompt to replace it cleanly when installing `wmaker-git-aur`. It cannot be installed side-by-side with `windowmaker` (or `wmaker-git`).

#### Configuration Preservation

- **Per-user config (`~/GNUstep/`):** Always retained — `pacman` never modifies user home directories.
- **System-wide defaults (`/etc/WindowMaker/`):** Official `extra/windowmaker` does not track `/etc/WindowMaker/*` in its `backup=()` array, so replacing it via `pacman` will overwrite customized system-wide files without saving `.pacsave` backups (back up `/etc/WindowMaker/` first if you edited them). `wmaker-git-aur` *does* list all five files in `backup=()`, so future upgrades/removals of `wmaker-git-aur` will preserve them (`.pacnew`/`.pacsave`).

## Dependencies

Compared to Arch's official `windowmaker` (`0.96.0-5`), `master` enables additional dependencies and extensions:

- **`libjxl`**: JPEG XL image support
- **`libarchive`**: Archive browsing support in `wmiv`
- **`libxres`**: XRes extension support
- **`libxkbfile`**: XKB keyboard language status (`--enable-modelock`)

Full runtime dependency list:
`bash`, `fontconfig`, `giflib`, `glibc`, `imagemagick`, `libarchive`, `libexif`, `libjpeg-turbo`, `libjxl`, `libpng`, `libtiff`, `libwebp`, `libx11`, `libxext`, `libxft`, `libxinerama`, `libxkbfile`, `libxmu`, `libxpm`, `libxrandr`, `libxres`, `pango`, `perl`, `xorg-xset`.

## Enabled Build Features

All upstream features detected cleanly during Podman verification:

- **Core features:** Animations, MWMHints, XDnD, User Menu (`--enable-usermenu`)
- **X extensions:** XKBFile (`--enable-modelock`), WMReplace (`--enable-wmreplace`), XRes, XShape, XShm, Xmu, Xinerama, RandR
- **Graphic formats:** XPM, PNG, JPEG, JXL, GIF, TIFF, WebP, Magick, builtin-PPM
- **Text layout:** Pango (`libWINGs`)
- **Locales:** All `.po` translations present in `po/` (dynamically discovered at build time)
- **`WPrefs` convenience symlink:** `/usr/bin/WPrefs` → `/usr/lib/GNUstep/Applications/WPrefs.app/WPrefs` so `exec WPrefs` works without needing the full GNUstep path

## Maintenance & Testing (`update.sh`)

Run the maintenance script to pull Window Maker's latest `master` branch, inspect dependency changes, update `PKGBUILD` / `.SRCINFO`, and run a full Podman build & conflict test:

```bash
./update.sh
```

Options:

| Flag | Description |
| --- | --- |
| `--skip-test` | Pull upstream, check `configure.ac`/`m4/` changes, sync licenses, and update `PKGBUILD` & `.SRCINFO` without running Podman |
| `--test-only` | Skip pulling upstream and only run the Podman build, `namcap`, and conflict-replacement test |
| `-h`, `--help` | Show usage information |

The Podman test spins up a clean `docker.io/library/archlinux:latest` container, installs `base-devel`, `git`, and `namcap`, builds `wmaker-git-aur` as an unprivileged user, verifies the package with `namcap`, installs official `windowmaker`, confirms conflict detection, replaces it with `wmaker-git-aur`, and checks installed binaries and license files.

## Licenses

- **This packaging repository & Window Maker:** GNU General Public License v2.0 or later — see [LICENSE](LICENSE) (`GPL-2.0-or-later`).
- **Additional upstream components:** Do What The Fuck You Want To Public License — see [COPYING.WTFPL](COPYING.WTFPL) (`WTFPL`), preserved directly from upstream Window Maker.

Both `COPYING` and `COPYING.WTFPL` are installed to `/usr/share/licenses/wmaker-git-aur/` inside the built package.
