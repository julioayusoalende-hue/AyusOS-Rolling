# AyusOS Rolling Release

AyusOS Rolling Release es la edición de actualización continua de AyusOS para equipos x86‑64. Incluye KDE Plasma, el instalador Calamares y una sesión Live para probar el escritorio antes de instalar.

## Descargar y verificar la ISO

**AyusOS Rolling 2.0 estable · x86-64**

**[Descargar la ISO completa en Internet Archive](https://archive.org/download/ayusos-rolling-2.0-7402a1871b25/ayusos-rolling-2.0-x86_64.iso)** · [SHA-256](https://archive.org/download/ayusos-rolling-2.0-7402a1871b25/ayusos-rolling-2.0-x86_64.iso.sha256)

Guarda ambos archivos en la misma carpeta y ejecuta `sha256sum -c ayusos-rolling-2.0-x86_64.iso.sha256`. Comprueba que el resultado es correcto antes de grabar la imagen.

[Descarga en dos partes e instrucciones para unirlas en GitHub](https://github.com/julioayusoalende-hue/AyusOS-Rolling/releases/tag/v2.0)

El instalador exige un disco de al menos 24 GiB. Comprueba también que queden 16 GiB libres en la raíz tras montarla. Para probar AyusOS en una máquina virtual recomendamos 40 GiB.

- [20 pruebas de instalación superadas](https://github.com/julioayusoalende-hue/AyusOS-Linux/actions/runs/50242424043)

## Novedades de la 2.0

**AyusOS Control Center 1.0** reúne doce accesos en el menú **AyusOS Herramientas**. Desde allí puedes abrir Limine Editor, consultar el estado del equipo y del repositorio, revisar la caché de paquetes, gestionar instantáneas Btrfs y recuperar la apariencia de Plasma. Pulsa **Ctrl+F** para buscar una herramienta.

![AyusOS Control Center en una sesión de Plasma actualizada desde la 1.5](docs/capturas/control-center-1.0.png)

**¿Vienes de la 1.5?** Si ya tienes `ayusos-apps` y el repositorio firmado activo, recibirás el Centro de control al actualizar con `sudo pacman -Syu`. Si instalaste la imagen original sin el repositorio, [actívalo una vez](#actualizar-limine-editor). Puedes conservar tu instalación.

## Escritorio e instalación

| Sesión Live con KDE Plasma | Selección de escritorio en Calamares |
| --- | --- |
| ![AyusOS Bienvenida y el fondo verde en la sesión Live](docs/capturas/plasma-live.png) | ![KDE Plasma como única opción de escritorio de AyusOS Rolling](docs/capturas/calamares-plasma.png) |

![Diapositiva de AyusOS Software en el recorrido de Calamares](docs/capturas/calamares-recorrido.png)

## Galería de fondos

La 2.0 incluye once parejas de fondos para Plasma con variantes claras y oscuras.

| Fondo | Claro | Oscuro |
| --- | --- | --- |
| **Madrid · Gran Vía** | ![Madrid · Gran Vía, versión clara](https://raw.githubusercontent.com/julioayusoalende-hue/AyusOS-Linux/d5b8b8df21b7a3ae3ad6badde0ba1a723ff92cf9/branding/wallpapers/madrid-gran-via/claro.jpg) | ![Madrid · Gran Vía, versión oscura](https://raw.githubusercontent.com/julioayusoalende-hue/AyusOS-Linux/d5b8b8df21b7a3ae3ad6badde0ba1a723ff92cf9/branding/wallpapers/madrid-gran-via/oscuro.jpg) |
| Falla de Jade | ![Falla de Jade, versión clara](https://raw.githubusercontent.com/julioayusoalende-hue/AyusOS-Linux/d5b8b8df21b7a3ae3ad6badde0ba1a723ff92cf9/branding/wallpapers/falla-de-jade/claro.jpg) | ![Falla de Jade, versión oscura](https://raw.githubusercontent.com/julioayusoalende-hue/AyusOS-Linux/d5b8b8df21b7a3ae3ad6badde0ba1a723ff92cf9/branding/wallpapers/falla-de-jade/oscuro.jpg) |
| Anillo de Bruma | ![Anillo de Bruma, versión clara](https://raw.githubusercontent.com/julioayusoalende-hue/AyusOS-Linux/d5b8b8df21b7a3ae3ad6badde0ba1a723ff92cf9/branding/wallpapers/anillo-de-bruma/claro.jpg) | ![Anillo de Bruma, versión oscura](https://raw.githubusercontent.com/julioayusoalende-hue/AyusOS-Linux/d5b8b8df21b7a3ae3ad6badde0ba1a723ff92cf9/branding/wallpapers/anillo-de-bruma/oscuro.jpg) |
| Costa del Flysch | ![Costa del Flysch, versión clara](https://raw.githubusercontent.com/julioayusoalende-hue/AyusOS-Linux/d5b8b8df21b7a3ae3ad6badde0ba1a723ff92cf9/branding/wallpapers/costa-del-flysch/claro.jpg) | ![Costa del Flysch, versión oscura](https://raw.githubusercontent.com/julioayusoalende-hue/AyusOS-Linux/d5b8b8df21b7a3ae3ad6badde0ba1a723ff92cf9/branding/wallpapers/costa-del-flysch/oscuro.jpg) |
| Patio de Azahar | ![Patio de Azahar, versión clara](https://raw.githubusercontent.com/julioayusoalende-hue/AyusOS-Linux/d5b8b8df21b7a3ae3ad6badde0ba1a723ff92cf9/branding/wallpapers/patio-de-azahar/claro.jpg) | ![Patio de Azahar, versión oscura](https://raw.githubusercontent.com/julioayusoalende-hue/AyusOS-Linux/d5b8b8df21b7a3ae3ad6badde0ba1a723ff92cf9/branding/wallpapers/patio-de-azahar/oscuro.jpg) |
| Teide de Obsidiana | ![Teide de Obsidiana, versión clara](https://raw.githubusercontent.com/julioayusoalende-hue/AyusOS-Linux/d5b8b8df21b7a3ae3ad6badde0ba1a723ff92cf9/branding/wallpapers/teide-de-obsidiana/claro.jpg) | ![Teide de Obsidiana, versión oscura](https://raw.githubusercontent.com/julioayusoalende-hue/AyusOS-Linux/d5b8b8df21b7a3ae3ad6badde0ba1a723ff92cf9/branding/wallpapers/teide-de-obsidiana/oscuro.jpg) |
| Lavanda de la Alcarria | ![Lavanda de la Alcarria, versión clara](https://raw.githubusercontent.com/julioayusoalende-hue/AyusOS-Linux/d5b8b8df21b7a3ae3ad6badde0ba1a723ff92cf9/branding/wallpapers/lavanda-de-la-alcarria/claro.jpg) | ![Lavanda de la Alcarria, versión oscura](https://raw.githubusercontent.com/julioayusoalende-hue/AyusOS-Linux/d5b8b8df21b7a3ae3ad6badde0ba1a723ff92cf9/branding/wallpapers/lavanda-de-la-alcarria/oscuro.jpg) |
| Pulso de Terminal | ![Pulso de Terminal, versión clara](https://raw.githubusercontent.com/julioayusoalende-hue/AyusOS-Linux/d5b8b8df21b7a3ae3ad6badde0ba1a723ff92cf9/branding/wallpapers/pulso-de-terminal/claro.jpg) | ![Pulso de Terminal, versión oscura](https://raw.githubusercontent.com/julioayusoalende-hue/AyusOS-Linux/d5b8b8df21b7a3ae3ad6badde0ba1a723ff92cf9/branding/wallpapers/pulso-de-terminal/oscuro.jpg) |
| Blasón de Ayuso | ![Blasón de Ayuso claro](https://raw.githubusercontent.com/julioayusoalende-hue/AyusOS-Linux/d5b8b8df21b7a3ae3ad6badde0ba1a723ff92cf9/branding/wallpapers/blason-ayuso/claro.jpg) | ![Blasón de Ayuso oscuro](https://raw.githubusercontent.com/julioayusoalende-hue/AyusOS-Linux/d5b8b8df21b7a3ae3ad6badde0ba1a723ff92cf9/branding/wallpapers/blason-ayuso/oscuro.jpg) |
| El templario de Ayuso | ![El templario de Ayuso claro](https://raw.githubusercontent.com/julioayusoalende-hue/AyusOS-Linux/d5b8b8df21b7a3ae3ad6badde0ba1a723ff92cf9/branding/wallpapers/templario/claro.jpg) | ![El templario de Ayuso oscuro](https://raw.githubusercontent.com/julioayusoalende-hue/AyusOS-Linux/d5b8b8df21b7a3ae3ad6badde0ba1a723ff92cf9/branding/wallpapers/templario/oscuro.jpg) |
| Tempestad del Atlántico | ![Tempestad del Atlántico claro](https://raw.githubusercontent.com/julioayusoalende-hue/AyusOS-Linux/d5b8b8df21b7a3ae3ad6badde0ba1a723ff92cf9/branding/wallpapers/tempestad/claro.jpg) | ![Tempestad del Atlántico oscuro](https://raw.githubusercontent.com/julioayusoalende-hue/AyusOS-Linux/d5b8b8df21b7a3ae3ad6badde0ba1a723ff92cf9/branding/wallpapers/tempestad/oscuro.jpg) |

[Ver y descargar los originales de la 2.0](https://github.com/julioayusoalende-hue/AyusOS-Linux/tree/d5b8b8df21b7a3ae3ad6badde0ba1a723ff92cf9/branding/wallpapers)

## AyusOS Rolling y AyusOS Debian

| | AyusOS Rolling Release | AyusOS Linux 1.5 |
| --- | --- | --- |
| Base | Arch Linux con el conjunto de paquetes de CachyOS | Debian 13 «trixie» estable |
| Actualizaciones | Continuas con pacman | Actualizaciones de Debian estable con APT |
| Escritorio | KDE Plasma y Dolphin | GNOME y Archivos |
| Aplicaciones de mantenimiento | AyusOS Bienvenida, AyusOS Software y AyusOS Update | AiO Debian GUI |
| Aspecto | Paleta teal, Papirus Dark, fondos verdes y parejas claro/oscuro | Personalización de GNOME y colección de fondos de AyusOS |
| Prueba e instalación | Sesión Live con Calamares y opciones de gestor de arranque | Sesión Live GNOME con Calamares |

[AyusOS Linux 1.5, edición Debian](https://github.com/julioayusoalende-hue/AyusOS-Linux/tree/v1.5-recovery)

Ediciones anteriores · [1.5 estable](https://github.com/julioayusoalende-hue/AyusOS-Rolling/releases/tag/v1.5) · [1.0 estable](https://github.com/julioayusoalende-hue/AyusOS-Rolling/releases/tag/v1.0) · [1.0 BETA1 en GitHub](https://github.com/julioayusoalende-hue/AyusOS-Rolling/releases/tag/v1.0-beta1) · [ISO de 1.0 BETA1 en SourceForge](https://downloads.sourceforge.net/project/ayusos-linux/rolling/1.0-beta1/ayusos-rolling-1.0-beta1-x86_64.iso)

## Probar e instalar

1. En un equipo físico, graba la ISO en un USB con un programa de creación de medios de arranque. En una máquina virtual, conecta la ISO como unidad óptica. Las pruebas automatizadas usan un disco virtual de 32 GB.
2. Arranca la sesión Live. Desde **AyusOS Bienvenida**, abre **Instalar AyusOS** para iniciar Calamares.
3. Selecciona idioma, teclado, gestor de arranque y particiones. KDE Plasma es el escritorio de esta edición. La instalación descarga paquetes y requiere conexión a Internet.
4. Revisa el disco y las operaciones en **Resumen** antes de iniciar la instalación. Una vez terminada, reinicia y retira el medio Live.

## Aplicaciones y ajustes

- **AyusOS Bienvenida** abre los ajustes y el instalador de aplicaciones desde el sistema instalado.
- **AyusOS Software** ofrece un catálogo de aplicaciones. **AyusOS Update** avisa cuando hay actualizaciones.
- Ghostty es la terminal predeterminada. Se incluyen Dolphin, Okular, Thunderbird, GIMP, qBittorrent, htop y btop.
- Plasma usa un tema de iconos basado en Papirus Dark con carpetas teal. El lanzador lleva el símbolo de AyusOS simplificado para el panel.
- `ayusos-branding` conserva el fondo predeterminado en 3840 × 2160 e incluye ocho parejas claro y oscuro en 2560 × 1440 para Plasma.
- Los fondos y la configuración predeterminada de Fastfetch se actualizan con `sudo pacman -Syu`. Fastfetch da prioridad al archivo personal `~/.config/fastfetch/config.jsonc` cuando existe.

## Actualizar Limine Editor

Limine Editor se distribuye desde el repositorio firmado `[ayusos]`. El publicador busca nuevas versiones estables del editor cada tres horas. Las versiones publicadas llegan con la actualización normal del sistema mediante AyusOS Update o `sudo pacman -Syu`.

Si aparece `ayusos` en `pacman-conf --repo-list`, utiliza el actualizador habitual. Si tu instalación original de la 1.5 carece del repositorio, puedes recuperarlo sin reinstalar. Ejecuta este bloque una vez desde el sistema instalado. La [herramienta de recuperación](scripts/recuperar-1.5.sh) verifica los archivos y el índice firmado, guarda una copia de la configuración de Pacman y solicita confirmación para actualizar. La sesión Live queda excluida.

```bash
(
  set -e
  archivo=$(mktemp)
  trap 'unlink "$archivo"' EXIT
  curl -fsSL https://raw.githubusercontent.com/julioayusoalende-hue/AyusOS-Rolling/main/scripts/recuperar-1.5.sh -o "$archivo"
  printf '%s  %s\n' 35cd27f78e60b41e5e9c7c0a57eeb173a76e5669fc3a991850e2fd3f8f8ad84a "$archivo" | sha256sum -c -
  bash "$archivo"
)
```

Comprueba la versión instalada con `pacman -Q limine-editor`.

## Código y soporte

Cuando se verifica una copia de la ISO en SourceForge, se añade su enlace y SHA-256 a la publicación de GitHub. [Automatización de los enlaces](https://github.com/julioayusoalende-hue/AyusOS-Rolling/actions/workflows/enlaces-sourceforge.yml)

El repositorio de AyusOS comprueba cada tres horas las versiones de las aplicaciones de origen. Cuando detecta cambios, compila, prueba y firma los paquetes antes de publicarlos. [Automatización de los paquetes](https://github.com/julioayusoalende-hue/AyusOS-Rolling/actions/workflows/pacman.yml)

- [Código fuente de la edición Rolling](https://github.com/julioayusoalende-hue/AyusOS-Linux/tree/feature/ayusos-cachyos-kde)
- [Procedimiento automatizado para compilar la ISO](https://github.com/julioayusoalende-hue/AyusOS-Linux/blob/feature/ayusos-cachyos-kde/.github/workflows/build.yml)
- [Incidencias de AyusOS](https://github.com/julioayusoalende-hue/AyusOS-Rolling/issues)

Al informar de un problema, indica la fecha y el nombre de la ISO, si ocurre en la sesión Live o tras la instalación, y los pasos para reproducirlo. Si usas una máquina virtual, incluye el hipervisor, el gestor de arranque y el sistema de archivos seleccionados.
