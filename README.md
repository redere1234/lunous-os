# ☾ Lunous OS

Distribución ligera basada en **Debian 13 «trixie»** (amd64) para equipos con pocos recursos:
escritorio Openbox + tint2 + rofi, Firefox ESR en español, LightDM, NetworkManager, PipeWire,
instalador Calamares y tema nocturno azul/plata/violeta (escritorio estilo «Eclipse»: barra superior en píldoras, dock flotante, íconos y widgets en el escritorio —reloj, clima, notas y uso del PC—, menú de inicio en cuadrícula con búsqueda, esquinas redondeadas y fuente Inter). Usa unos 335 MB de RAM en reposo.

- **Descargar la ISO:** [Releases](https://github.com/redere1234/lunous-os/releases) (cada lunes se publica una ISO nueva con las últimas actualizaciones de seguridad de Debian).
- **Repositorio apt firmado:** <https://redere1234.github.io/lunous-os/>
- Huella de la llave de firma: `A9F8 9874 E4BA 48F9 F1B9 C2C8 6F0A 8339 E17F C26D`

## Reinicio después de actualizar

Cada actualización que instala algo termina pidiendo reiniciar («Reiniciar ahora» o «Más tarde»), para que
el núcleo, los servicios y el escritorio carguen los cambios de forma segura. Si eliges «Más tarde», un aviso
te lo recuerda cada pocas horas hasta que reinicies.

## Publicación segura

Las actualizaciones solo se habilitan cuando la versión está **publicada por completo**: GitHub Actions
construye los paquetes y la ISO, sube la ISO a un release en borrador, publica el repositorio apt (con la
versión del release en su campo `Version` y los índices por hash) y al final hace público el release.
`lunous-update` compara el repositorio con el último release público y, si el repositorio es más nuevo
(publicación en curso), no instala nada y pide esperar unos minutos.

## Actualizar Lunous OS

En el menú (clic derecho en el escritorio o tecla Super) abre **«Actualizar Lunous»**:

| Botón | Qué hace |
|---|---|
| Buscar actualizaciones | `apt update` y lista lo que se puede actualizar (de Debian y de Lunous) |
| Actualizar todo | instala todas las actualizaciones |
| Instalar desde archivo… | instala un archivo `.lunous` sin conexión (también con doble clic en el gestor de archivos) |

En la terminal:

```sh
lunous-update                     # buscar actualizaciones
lunous-update --actualizar        # instalar todas
lunous-update archivo.lunous      # instalar una actualización sin conexión
lunous-update --verificar archivo.lunous   # solo comprobar la firma
```

El actualizador valida las firmas de los repositorios. Si falla la búsqueda (por ejemplo, por una fecha/hora incorrecta), no instala paquetes con índices antiguos y muestra un error.

Los miembros del grupo `sudo` no necesitan contraseña para actualizar (regla polkit): el programa solo
instala desde las fuentes apt firmadas o desde archivos `.lunous` firmados por Lunous.
Una vez al día el sistema consulta si hay actualizaciones y, si las hay, muestra un aviso en el escritorio.

## Atajos

| Tecla | Acción |
|---|---|
| Super | lanzador de aplicaciones |
| Super+L | bloquear la pantalla |
| Impr Pant / Mayús+Impr Pant | captura de pantalla completa / de una zona (en Imágenes/Capturas) |
| Super+X | apagar, reiniciar, suspender (pide confirmación) |
| Super+I | centro de control |
| Super+Intro / Super+E / Super+B | terminal / archivos / navegador |
| Super+←/→/↑ | ventana a la izquierda / derecha / maximizar |

## Centro de control

Abre el centro de control desde el icono de Lunous en el panel, desde el menú del escritorio o con
**Super+I**. Desde allí puedes ajustar el volumen y, en equipos compatibles, el brillo; también
ofrece acceso a red, sonido, actualizaciones, energía, pantalla, tienda, fondo, tema e interfaces
Bluetooth/discos. Puedes ocultar los widgets del escritorio o desactivar sombras y transiciones
desde el mismo panel; los cambios se guardan por usuario y se pueden revertir cuando quieras.

El tema Eclipse unifica la barra, el lanzador, las ventanas GTK, el instalador y las notificaciones
con la paleta azul noche/plata/violeta. Las transiciones son breves y el fondo sigue siendo estático
por defecto para no gastar CPU continuamente.

## Reproducción y rendimiento

PipeWire usa un búfer de 1024 muestras (aprox. 21 ms a 48 kHz) para reducir cortes cuando el equipo
está bajo carga. Firefox intenta usar decodificación VA-API cuando el hardware lo admite y evita
decodificar AV1 por software en procesadores antiguos; sin soporte de hardware conserva la
decodificación normal. Los controladores VA-API se cargan solo cuando una aplicación los necesita.

## Paquetes de Lunous

Todo lo propio de Lunous está empaquetado en `paquetes/` (se construyen con `herramientas/construir-debs.sh`):

| Paquete | Contenido |
|---|---|
| `lunous-base` | scripts `lunous-*`, centro de control y sesión personalizables, identidad (os-release, issue, motd), sincronización de hora, GRUB y configuración inicial |
| `lunous-themes` | fondo, paleta Eclipse coherente en GTK/Openbox/LightDM, iconos Papirus y compositor con transiciones breves |
| `lunous-tuning` | zram (zstd), sysctl, buffer PipeWire tolerante a interrupciones, diario limitado, earlyoom, fstrim y limpieza de paquetes |
| `lunous-update` | `lunous-update`, ventana «Actualizar Lunous», tipo de archivo `.lunous`, regla polkit, aviso diario; corrige la hora antes de buscar |
| `lunous-hora` | ventana «Fecha y hora» (`lunous-hora`, clic en el reloj del panel o Centro de control): zona horaria, hora automática o manual, reloj en hora local para equipos con Windows; corrige la hora al arrancar, al conectar la red y cada 6 h, por NTP o, si la red bloquea NTP, por HTTP |
| `lunous-tienda` | «Tienda Lunous»: instala con un clic LibreOffice, VLC, mpv, GIMP, OBS, Chromium, Thunderbird, impresoras, Flatpak y más desde Debian; nada se descarga hasta que lo pides |
| `lunous-utilidades` | editor de texto, visor de imágenes, calculadora, zip/7z, administrador de tareas, pantallas, apariencia, Bluetooth, discos, USB NTFS/exFAT, teléfonos y red (gvfs), curl, wget, nano, htop |
| `lunous-fondos-extra` | fondos adicionales y «Cambiar fondo» (`lunous-fondo`) |

Los archivos de `/etc` son *conffiles*: si los cambias, una actualización no pisa tus cambios.

## Publicar una actualización

### Opción fácil (recomendada): GitHub Actions

1. Cambia lo que quieras en `paquetes/<paquete>/`.
2. **Sube la versión** en `paquetes/<paquete>/DEBIAN/control` (por ejemplo `1.0.3` → `1.0.4`).
   Una versión ya publicada nunca se reemplaza.
3. Haz commit y push a `main` (o acepta un pull request).

El flujo **Construir y publicar** construye los paquetes, los firma con el secreto
`LUNOUS_GPG_PRIVATE_KEY`, actualiza el repositorio apt en GitHub Pages y genera una ISO nueva en
Releases. En 2-3 minutos los equipos con Lunous ven la actualización con «Buscar actualizaciones».

### Opción manual: `publicar.sh`

Necesitas tu copia de la llave privada (`lunous-private-key.asc`):

```sh
sudo apt install git dpkg-dev apt-utils gnupg xz-utils
export LUNOUS_GPG_KEY_FILE=~/lunous-keys/lunous-private-key.asc
./publicar.sh                                                     # publica en el repositorio apt
./publicar.sh --lunous 1.0.4 "Nuevo fondo" lunous-themes          # y además crea lunous-extras-1.0.4.lunous
```

> **Guarda la llave privada en un lugar seguro** (USB cifrada, gestor de contraseñas). Sin ella no se
> pueden firmar actualizaciones que los equipos acepten. Nunca la subas a este repositorio.

## Formato `.lunous`

Un `.lunous` es un mensaje OpenPGP firmado (`gpg --sign`, sin compresión) que contiene un `tar` con:

- `manifiesto` — `Formato`, `Nombre`, `Version`, `Descripcion`, `Fecha` y la lista de paquetes
- `SHA256SUMS` — suma SHA-256 de cada paquete
- `paquetes/*.deb`

`lunous-update` comprueba la firma con `/usr/share/keyrings/lunous-archive-keyring.gpg` (gpgv) y las sumas
antes de instalar con apt. Un archivo modificado o firmado con otra llave se rechaza sin instalar nada.
Para crear uno: `herramientas/crear-lunous.sh -n NOMBRE -v VERSION -d "descripción" -o salida.lunous paquetes.deb…`

## Construir la ISO

En un Debian 13 (cualquier arquitectura; fuera de amd64 se usa qemu-user):

```sh
sudo apt install mmdebstrap xorriso squashfs-tools isolinux syslinux-common grub-common mtools dosfstools \
     imagemagick apt-utils dpkg-dev fonts-dejavu-core gnupg xz-utils
sudo ./build.sh            # paquetes -> 01-bootstrap -> 02-customize -> 03-iso  => out/lunous-os-<versión>-amd64.iso
```

| Archivo | Función |
|---|---|
| `01-bootstrap.sh` | Debian 13 mínimo con `mmdebstrap` (lista en `packages.list`, sin Recommends) |
| `02-customize.sh` | actualizaciones de seguridad, paquetes Lunous, `overlay/` (solo sesión en vivo: instalador), idioma, Calamares |
| `03-iso.sh` | SquashFS zstd nivel 6 + ISO híbrida BIOS (isolinux) / UEFI (GRUB); prioriza arranque y lectura rápidos frente al menor tamaño posible |
| `calamares-config.sh` | configuración del instalador |
| `herramientas/` | construir paquetes, repositorio apt, archivos `.lunous` |
| `assets/` | generadores del arte (`gen.py`, `gen-extra.py`) |

Variables: `ROOT` (directorio del chroot), `POOL`, `OUT`, `DEBS_DIR`.

## Contribuir

Los cambios llegan como *pull requests*. El flujo **Comprobar pull request** construye e instala los
paquetes en un contenedor Debian 13, revisa los scripts y avisa si cambiaste un paquete sin subir su versión.
Al aceptar el PR en `main` se publica todo automáticamente.
