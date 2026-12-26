#!/usr/bin/env bash
set -euo pipefail

# Automated updater & tester for wmaker-git-aur
# Pulls Window Maker's master branch, checks configure.ac/license changes,
# updates PKGBUILD & .SRCINFO, and tests the package inside Podman.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

UPSTREAM_DIR="upstream"
PKGBUILD_FILE="PKGBUILD"
SRCINFO_FILE=".SRCINFO"
ARCH_IMAGE="docker.io/library/archlinux:latest"
RUN_TEST=1
TEST_ONLY=0

usage() {
  cat <<EOF
Usage: $(basename "$0") [OPTIONS]

Options:
  --skip-test   Update submodule, PKGBUILD, licenses, and .SRCINFO without running Podman tests
  --test-only   Skip pulling upstream; only run the Podman build & conflict test
  -h, --help    Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --skip-test) RUN_TEST=0 ;;
    --test-only) TEST_ONLY=1; RUN_TEST=1 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage; exit 1 ;;
  esac
  shift
done

info() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33mWARN:\033[0m %s\n' "$*" >&2; }
err()  { printf '\033[1;31mERROR:\033[0m %s\n' "$*" >&2; }

compute_pkgver() {
  git -C "$UPSTREAM_DIR" describe --long --tags --abbrev=7 \
    | sed 's/^wmaker-//;s/\([^-]*-g\)/r\1/;s/-/./g'
}

check_dependency_changes() {
  local old_rev="$1"
  local new_rev="$2"

  if [[ "$old_rev" == "$new_rev" ]]; then
    info "Upstream is already at $new_rev — no configure.ac changes."
    return 0
  fi

  local diff_output
  diff_output="$(git -C "$UPSTREAM_DIR" diff "$old_rev".."$new_rev" -- configure.ac m4/ || true)"

  if [[ -n "$diff_output" ]]; then
    warn "configure.ac or m4/ changed between ${old_rev:0:7} and ${new_rev:0:7}!"
    echo "--- Potential dependency / feature flag changes ---"
    echo "$diff_output" | grep -E '^[+-].*(PKG_CHECK|AC_CHECK_LIB|AC_CHECK_HEADER|AC_SEARCH_LIBS|AC_ARG_ENABLE|AC_ARG_WITH|WM_IMGFMT_CHECK|WM_XEXT_CHECK|WM_CHECK_LIB|WM_EXT_CHECK|WM_LIB_CHECK|AC_MSG_ERROR|AC_MSG_WARN)' || echo "(No obvious dependency macro lines matched; inspect full diff manually.)"
    echo "---------------------------------------------------"
    warn "Review 'git -C $UPSTREAM_DIR diff ${old_rev:0:7}..${new_rev:0:7} -- configure.ac m4/' and update PKGBUILD depends/makedepends if needed."
  else
    info "No configure.ac or m4/ changes between ${old_rev:0:7} and ${new_rev:0:7}."
  fi
}

update_upstream() {
  info "Checking Window Maker upstream submodule ($UPSTREAM_DIR)..."
  if [[ ! -d "$UPSTREAM_DIR/.git" && ! -f "$UPSTREAM_DIR/.git" ]]; then
    info "Initializing submodule..."
    git submodule update --init --recursive "$UPSTREAM_DIR"
  fi

  local old_rev
  old_rev="$(git -C "$UPSTREAM_DIR" rev-parse HEAD)"

  info "Pulling latest master branch from upstream..."
  git submodule update --remote --merge "$UPSTREAM_DIR"

  local new_rev
  new_rev="$(git -C "$UPSTREAM_DIR" rev-parse HEAD)"

  if [[ "$old_rev" != "$new_rev" ]]; then
    info "Updated upstream: ${old_rev:0:7} -> ${new_rev:0:7}"
    git -C "$UPSTREAM_DIR" log --oneline "${old_rev}..${new_rev}" | sed 's/^/    /'
  else
    info "Already up to date (${new_rev:0:7})."
  fi

  check_dependency_changes "$old_rev" "$new_rev"

  # Preserve upstream WTFPL license file
  if [[ -f "$UPSTREAM_DIR/COPYING.WTFPL" ]]; then
    if ! cmp -s "$UPSTREAM_DIR/COPYING.WTFPL" "COPYING.WTFPL" 2>/dev/null; then
      info "Syncing COPYING.WTFPL from upstream..."
      cp "$UPSTREAM_DIR/COPYING.WTFPL" "COPYING.WTFPL"
    fi
  fi

  # Update pkgver in PKGBUILD
  local new_pkgver old_pkgver
  new_pkgver="$(compute_pkgver)"
  old_pkgver="$(sed -n 's/^pkgver=//p' "$PKGBUILD_FILE" | head -n1)"

  if [[ "$new_pkgver" != "$old_pkgver" ]]; then
    info "Updating pkgver in $PKGBUILD_FILE: $old_pkgver -> $new_pkgver (resetting pkgrel=1)"
    sed -i "s/^pkgver=.*/pkgver=${new_pkgver}/" "$PKGBUILD_FILE"
    sed -i "s/^pkgrel=.*/pkgrel=1/" "$PKGBUILD_FILE"
  else
    info "pkgver is unchanged ($old_pkgver)."
  fi

  # Regenerate .SRCINFO
  if command -v makepkg >/dev/null 2>&1; then
    info "Regenerating $SRCINFO_FILE..."
    makepkg --printsrcinfo > "$SRCINFO_FILE"
  else
    warn "makepkg not found on host; skipping .SRCINFO regeneration."
  fi
}

run_podman_test() {
  if ! command -v podman >/dev/null 2>&1; then
    err "podman is required for testing but was not found in PATH."
    exit 1
  fi

  info "Running full build, dependency, and conflict test in Podman ($ARCH_IMAGE)..."

  podman run --rm \
    -v "$SCRIPT_DIR:/work:ro,Z" \
    "$ARCH_IMAGE" \
    bash -euo pipefail -c '
      echo "==> Initializing pacman and installing base-devel, git, namcap..."
      pacman-key --init >/dev/null
      pacman-key --populate archlinux >/dev/null
      pacman -Syu --noconfirm base-devel git namcap

      echo "==> Creating unprivileged build user..."
      useradd -m builder
      echo "builder ALL=(ALL) NOPASSWD: ALL" > /etc/sudoers.d/builder
      mkdir -p /build
      cp /work/PKGBUILD /work/.SRCINFO /build/
      chown -R builder:builder /build

      echo "==> Checking PKGBUILD with namcap..."
      namcap /build/PKGBUILD || true

      echo "==> Building wmaker-git-aur with makepkg..."
      su - builder -c "cd /build && makepkg -s --noconfirm"

      PKG_FILE="$(ls /build/wmaker-git-aur-*.pkg.tar.zst | head -n1)"
      echo "==> Built package: $PKG_FILE"

      echo "==> Checking built package with namcap..."
      namcap "$PKG_FILE" || true

      echo "==> Testing conflict with official windowmaker package..."
      pacman -S --noconfirm windowmaker
      echo "Official windowmaker installed: $(pacman -Q windowmaker)"

      # Installing wmaker-git-aur with --noconfirm must NOT silently coexist;
      # test non-interactive conflict detection first (expect failure without replacement),
      # then verify clean replacement using the conflict-confirm flag (--ask=4).
      if pacman -U --noconfirm "$PKG_FILE" 2>&1; then
        echo "ERROR: wmaker-git-aur installed without triggering conflict against windowmaker!" >&2
        exit 1
      else
        echo "==> Confirmed conflict properly detected against official windowmaker."
      fi

      pacman -U --noconfirm --ask=4 "$PKG_FILE"
      echo "==> Installed after replacing windowmaker: $(pacman -Q wmaker-git-aur)"
      # Verify the package satisfying "windowmaker" is now wmaker-git-aur (not official windowmaker)
      PROVIDED_BY="$(pacman -Qq windowmaker)"
      if [[ "$PROVIDED_BY" != "wmaker-git-aur" ]]; then
        echo "ERROR: expected wmaker-git-aur to replace windowmaker, got: $PROVIDED_BY" >&2
        exit 1
      fi

      echo "==> Verifying installed binaries and licenses..."
      wmaker --version
      ls -la /usr/share/licenses/wmaker-git-aur/

      echo "==> All Podman tests passed!"
    '
}

if [[ "$TEST_ONLY" -eq 0 ]]; then
  update_upstream
fi

if [[ "$RUN_TEST" -eq 1 ]]; then
  run_podman_test
else
  info "Skipping Podman test (--skip-test specified)."
fi
