# Maintainer: nerdistmonk
_pkgname=xdg-desktop-portal-termfilechooser
pkgname=$_pkgname-git
pkgver=1.5.0
pkgrel=1
pkgdesc='xdg-desktop-portal backend for choosing files with your favorite terminal file chooser'
arch=(x86_64 aarch64)
url='https://github.com/nerdistmonk/xdg-desktop-portal-termfilechooser'
license=(MIT)
depends=(glibc systemd-libs xdg-desktop-portal)
makedepends=(git cmake scdoc systemd)
optdepends=(
  'foot: default terminal for ranger-chooser-alt'
  'kitty: default terminal for the stock wrappers'
  'ranger: file chooser'
  'lf: file chooser'
  'mc: file chooser'
  'nnn: file chooser'
  'vifm: file chooser'
  'yazi: file chooser'
)
provides=("$_pkgname=${pkgver%%.r*}")
conflicts=("$_pkgname")
source=("$_pkgname::git+$url.git")
sha256sums=('SKIP')

pkgver() {
  cd "$_pkgname"
  # The fork has no tags, so take the base version from CMakeLists.txt
  printf '%s.r%s.g%s' \
    "$(sed -n 's/^project(.* VERSION \([0-9.]*\).*/\1/p' CMakeLists.txt)" \
    "$(git rev-list --count HEAD)" \
    "$(git rev-parse --short=7 HEAD)"
}

build() {
  cmake -S "$_pkgname" -B build \
    -DCMAKE_BUILD_TYPE=None \
    -DCMAKE_INSTALL_PREFIX=/usr \
    -DCMAKE_INSTALL_LIBEXECDIR=lib \
    -DCMAKE_INSTALL_SYSCONFDIR=/etc \
    -Wno-dev
  cmake --build build
}

package() {
  DESTDIR="$pkgdir" cmake --install build
  install -Dm644 "$_pkgname/LICENSE" -t "$pkgdir/usr/share/licenses/$pkgname"
}
