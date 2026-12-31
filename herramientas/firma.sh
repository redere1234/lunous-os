# shellcheck shell=bash
# Sourced: prepares a throw-away GnuPG home with the Lunous signing key.
# Key source (first found): $LUNOUS_GPG_PRIVATE_KEY (armored key text, e.g. a CI secret),
# $LUNOUS_GPG_KEY_FILE (path to lunous-private-key.asc), or ./lunous-private-key.asc.
# Sets: GNUPGHOME, LUNOUS_FPR; defines lunous_gpg (gpg with the right options).
lunous_firma_preparar() {
  export GNUPGHOME; GNUPGHOME=$(mktemp -d /tmp/lunous-gpg.XXXXXX); chmod 700 "$GNUPGHOME"
  if [ -n "${LUNOUS_GPG_PRIVATE_KEY:-}" ]; then
    if ! printf '%s\n' "$LUNOUS_GPG_PRIVATE_KEY" | gpg --batch --quiet --import; then
      echo "ERROR: no se pudo importar la llave desde LUNOUS_GPG_PRIVATE_KEY; verifica que el secreto contenga el bloque privado ASCII completo." >&2
      return 1
    fi
  elif [ -n "${LUNOUS_GPG_KEY_FILE:-}" ] && [ -r "$LUNOUS_GPG_KEY_FILE" ]; then
    gpg --batch --quiet --import "$LUNOUS_GPG_KEY_FILE" 2>/dev/null
  elif [ -r ./lunous-private-key.asc ]; then
    gpg --batch --quiet --import ./lunous-private-key.asc 2>/dev/null
  else
    echo "ERROR: falta la llave privada de Lunous (LUNOUS_GPG_PRIVATE_KEY o LUNOUS_GPG_KEY_FILE)" >&2; return 1
  fi
  LUNOUS_FPR=$(gpg --batch --list-secret-keys --with-colons | awk -F: '/^fpr/{print $10; exit}')
  [ -n "$LUNOUS_FPR" ] || { echo "ERROR: la llave no se pudo importar" >&2; return 1; }
  trap 'gpgconf --kill all 2>/dev/null; rm -rf "$GNUPGHOME"' EXIT
}
lunous_gpg() { gpg --batch --yes --pinentry-mode loopback --passphrase '' --digest-algo SHA512 --local-user "$LUNOUS_FPR" "$@"; }
