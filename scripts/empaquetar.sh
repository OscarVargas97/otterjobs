#!/usr/bin/env bash
# Empaqueta otterjobs con Velopack en <out>/paquetes, en macOS o Linux (el de Windows es empaquetar.ps1). node-pty es
# nativo: cada sistema arma el suyo.
#   macOS: otterjobs-osx-Portable.zip (otterjobs.app) y otterjobs-osx-Setup.pkg
#   Linux: otterjobs.AppImage
# Uso: ./scripts/empaquetar.sh [--version 0.1.0] [--channel osx|linux|dev] [--out <carpeta>]
# Sin --version arma 0.FASE.N-local.M, como version.ps1, que no se confunde con las publicadas.
# Necesita node, git y vpk (dotnet tool install -g vpk); sin pnpm instalado usa el de packageManager con npx.
set -euo pipefail

raiz=$(cd "$(dirname "$0")/.." && pwd)
version='' channel='' out="$raiz/artefactos"
while [ $# -gt 0 ]; do
  case $1 in
    --version) version=$2; shift 2 ;;
    --channel) channel=$2; shift 2 ;;
    --out) out=$2; shift 2 ;;
    *) echo "opción desconocida: $1" >&2; exit 1 ;;
  esac
done

case $(uname -s) in
  Darwin) os=osx plataforma=darwin ;;
  Linux) os=linux plataforma=linux ;;
  *) echo 'Solo macOS o Linux; en Windows usa scripts/empaquetar.ps1' >&2; exit 1 ;;
esac
case $(uname -m) in arm64 | aarch64) arch=arm64 ;; *) arch=x64 ;; esac
channel=${channel:-$os}

export PATH="$PATH:$HOME/.dotnet/tools"
command -v vpk >/dev/null || { echo 'Falta vpk: dotnet tool install -g vpk' >&2; exit 1; }
if command -v pnpm >/dev/null; then pnpm=(pnpm); else
  pnpm=(npx -y "$(node -p "require('$raiz/package.json').packageManager")")
fi

if [ -z "$version" ]; then
  # La misma cuenta que version.ps1: FASE de VERSION y N = PRs fusionados desde que se abrió la fase.
  fase() { git -C "$raiz" show "$1:VERSION" | sed -nE '1s/^[^0-9]*([0-9]+\.[0-9]+).*/\1/p'; }
  f=$(fase HEAD) base=''
  for c in $(git -C "$raiz" log --format=%H HEAD -- VERSION); do
    [ "$(fase "$c")" = "$f" ] || break
    base=$c
  done
  n=$(git -C "$raiz" log --first-parent --format=%s "$base..HEAD" | grep -cE '^Merge pull request #[0-9]+|\(#[0-9]+\)$' || true)
  version="$f.$n-local.$(git -C "$raiz" rev-list --count HEAD)"
fi
numerica=${version%%-*}
publicado="$out/publicado" paquetes="$out/paquetes"

cd "$raiz"
"${pnpm[@]}" build
rm -rf "$publicado"
# Solo entra out/ y las dependencias de producción: el código fuente, la config y datos/ (los de la persona) quedan fuera.
# node-pty (binario nativo), metodo/ y plantilla/ van fuera del asar: los cargan el sistema, Claude Code y «Crear carpeta de datos».
# Directo y no con pnpm exec: pnpm 11 rompe los patrones de --ignore («invalid pattern»).
node_modules/.bin/electron-packager . otterjobs --platform="$plataforma" --arch="$arch" --out="$publicado" --overwrite \
  --app-version="$numerica" --build-version="$numerica" --asar.unpackDir='{metodo,plantilla,node_modules/node-pty}' --icon=build/icon \
  --ignore='^/(src|scripts|artefactos|datos|build|\.github|docs)($|/)' --ignore='^/(tsconfig|electron\.vite\.config)\.' --ignore='^/[^/]+\.md$'

app="$publicado/otterjobs-$plataforma-$arch"
# vpk no acepta una versión igual o menor a la que ya hay en $paquetes, y la local se repite hasta el próximo commit.
rm -rf "$paquetes"
icono=build/icon.png
[ "$os" = osx ] && app="$app/otterjobs.app" icono=build/icon.icns
vpk pack --packId otterjobs --packVersion "$version" --packTitle otterjobs --packDir "$app" \
  --channel "$channel" --mainExe otterjobs --icon "$icono" --outputDir "$paquetes"

echo "Listo en $paquetes:"
ls "$paquetes" | grep -E '\.(zip|pkg|AppImage)$' | sed 's/^/  /'
