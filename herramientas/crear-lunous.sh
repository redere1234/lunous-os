#!/bin/bash
# crear-lunous.sh -n NOMBRE -v VERSION -d "DESCRIPCIÓN" -o SALIDA.lunous paquete.deb...
# Formato .lunous (v1): mensaje OpenPGP firmado (gpg --sign, sin compresión) que envuelve un tar con
#   manifiesto        texto «Clave: valor» (Formato, Nombre, Version, Descripcion, Fecha, Paquetes)
#   SHA256SUMS        sha256 de cada paquetes/*.deb
#   paquetes/*.deb
# lunous-update lo verifica con /usr/share/keyrings/lunous-archive-keyring.gpg (gpgv) antes de instalar.
set -euo pipefail
HERE=$(cd "$(dirname "$0")/.." && pwd)
NOMBRE=""; VER=""; DESC=""; OUTF=""
while getopts n:v:d:o: o; do case $o in n) NOMBRE=$OPTARG;; v) VER=$OPTARG;; d) DESC=$OPTARG;; o) OUTF=$OPTARG;; *) exit 2;; esac; done
shift $((OPTIND-1))
[ -n "$NOMBRE" ] && [ -n "$VER" ] && [ -n "$OUTF" ] && [ $# -gt 0 ] || { sed -n 2,7p "$0"; exit 2; }
. "$HERE/herramientas/firma.sh"; lunous_firma_preparar
w=$(mktemp -d)
trap 'rm -rf -- "$w"; gpgconf --kill all 2>/dev/null || true' EXIT HUP INT TERM
mkdir "$w/paquetes"
for d in "$@"; do
  [ -f "$d" ] || { echo "ERROR: no existe el paquete $d" >&2; exit 2; }
  [ "$(dpkg-deb -f "$d" Package 2>/dev/null)" ] || { echo "ERROR: no es un archivo Debian válido: $d" >&2; exit 2; }
  cp -- "$d" "$w/paquetes/"
done
{
  echo "Formato: 1"; echo "Nombre: $NOMBRE"; echo "Version: $VER"; echo "Descripcion: ${DESC:-$NOMBRE}"
  echo "Fecha: ${LUNOUS_FECHA:-$(date -u +%Y-%m-%dT%H:%MZ)}"; echo "Paquetes:"
  for d in "$w"/paquetes/*.deb; do echo "  $(dpkg-deb -f "$d" Package) $(dpkg-deb -f "$d" Version)"; done
} > "$w/manifiesto"
(cd "$w" && sha256sum paquetes/*.deb > SHA256SUMS)
tar --sort=name --owner=0 --group=0 --numeric-owner -C "$w" -cf "$w/contenido.tar" manifiesto SHA256SUMS paquetes
rm -f "$OUTF"; lunous_gpg --compress-algo none --sign -o "$OUTF" "$w/contenido.tar"
rm -rf "$w"; echo "creado: $OUTF ($(du -h "$OUTF" | cut -f1))"; 
