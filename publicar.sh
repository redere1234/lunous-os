#!/bin/bash
# publicar.sh — publica una actualización de Lunous OS desde tu propio equipo (Debian/Ubuntu).
#
# Normalmente NO hace falta: al hacer push a main (o aceptar un pull request), GitHub Actions
# construye los paquetes y los publica con la llave guardada en el secreto LUNOUS_GPG_PRIVATE_KEY.
# Usa este script si quieres publicar a mano o crear un archivo .lunous para instalar sin conexión.
#
# Uso:
#   export LUNOUS_GPG_KEY_FILE=~/lunous-keys/lunous-private-key.asc   # tu copia de la llave privada
#   ./publicar.sh                         # construye paquetes/* y los sube al repositorio apt (gh-pages)
#   ./publicar.sh --lunous 1.0.4 "Nuevo fondo" lunous-themes lunous-tuning
#                                         # además crea lunous-extras-1.0.4.lunous con esos paquetes
# Requisitos: git (con permiso para hacer push a este repositorio), dpkg-dev, apt-utils, gnupg, xz-utils.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd); cd "$HERE"
LUNOUS_VER=""; LUNOUS_DESC=""; LUNOUS_PKGS=()
if [ "${1:-}" = --lunous ]; then
  LUNOUS_VER=${2:?falta la versión}; LUNOUS_DESC=${3:?falta la descripción}; shift 3; LUNOUS_PKGS=("$@")
  [ ${#LUNOUS_PKGS[@]} -gt 0 ] || { echo "Indica qué paquetes van en el .lunous"; exit 2; }
fi
[ -n "${LUNOUS_GPG_KEY_FILE:-}${LUNOUS_GPG_PRIVATE_KEY:-}" ] || { echo "Define LUNOUS_GPG_KEY_FILE con la ruta de lunous-private-key.asc"; exit 2; }
for t in git dpkg-deb apt-ftparchive gpg xz; do command -v $t >/dev/null || { echo "Falta $t (sudo apt install git dpkg-dev apt-utils gnupg xz-utils)"; exit 2; }; done

echo "== 1/3 Construyendo paquetes"
rm -rf dist; ./herramientas/construir-debs.sh dist

echo "== 2/3 Actualizando el repositorio apt (rama gh-pages)"
ORIGIN=$(git remote get-url origin)
rm -rf .sitio
if git ls-remote --exit-code --heads origin gh-pages >/dev/null 2>&1; then
  git clone -q --depth 1 --branch gh-pages "$ORIGIN" .sitio
else
  mkdir .sitio; git -C .sitio init -q -b gh-pages; git -C .sitio remote add origin "$ORIGIN"
fi
./herramientas/crear-repo.sh .sitio dist/*.deb
( cd .sitio && git add -A && if git diff --cached --quiet; then echo "Nada nuevo que publicar (¿subiste Version en DEBIAN/control?)"; else
    git commit -q -m "Repositorio apt $(date -u +%F)" && git push -q origin gh-pages && echo "Publicado en https://redere1234.github.io/lunous-os/ (tarda 1-2 minutos en verse)"; fi )
rm -rf .sitio

if [ -n "$LUNOUS_VER" ]; then
  echo "== 3/3 Creando lunous-extras-$LUNOUS_VER.lunous"
  debs=()
  shopt -s nullglob
  for p in "${LUNOUS_PKGS[@]}"; do
    matches=(dist/${p}_*.deb)
    [ ${#matches[@]} -gt 0 ] || { echo "No se encontró el paquete construido: $p" >&2; exit 2; }
    debs+=("${matches[@]}")
  done
  shopt -u nullglob
  ./herramientas/crear-lunous.sh -n lunous-extras -v "$LUNOUS_VER" -d "$LUNOUS_DESC" -o "lunous-extras-$LUNOUS_VER.lunous" "${debs[@]}"
  echo "Comparte lunous-extras-$LUNOUS_VER.lunous: en Lunous se instala con doble clic o «lunous-update archivo.lunous»."
else
  echo "== 3/3 (sin .lunous; usa --lunous VERSION \"descripción\" paquetes… para crear uno)"
fi
