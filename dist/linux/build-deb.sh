#!/usr/bin/env bash
# Genera gymfit-manager_1.0.0-1_amd64.deb con dpkg-deb (alternativa a checkinstall).
# Requisito: haber ejecutado antes "mvn clean package" en Linux (carpeta release/ rellena).
set -euo pipefail

PKG="gymfit-manager"
VERSION="1.0.0"
ARCH="amd64"
MAINTAINER="Pedro Eduardo De La Puente Rodriguez <tu-correo@example.com>"   # <- pon tu correo

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
OUT="$ROOT/installer"
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT

[ -f "$ROOT/release/GymFitManager.jar" ] || { echo "Falta release/GymFitManager.jar (ejecuta mvn clean package)"; exit 1; }

# Estructura del paquete
install -d "$STAGE/DEBIAN" "$STAGE/opt/$PKG/lib" "$STAGE/usr/bin" \
           "$STAGE/usr/share/applications" "$STAGE/usr/share/doc/$PKG"
install -m 644 "$ROOT/release/GymFitManager.jar" "$STAGE/opt/$PKG/"
cp -r "$ROOT/release/lib/." "$STAGE/opt/$PKG/lib/"
install -m 644 "$ROOT/assets/gymfit.png" "$STAGE/opt/$PKG/"
install -m 644 "$ROOT/LICENSE.txt" "$STAGE/usr/share/doc/$PKG/copyright"

# Lanzador en el PATH
cat > "$STAGE/usr/bin/$PKG" << 'LAUNCH'
#!/bin/sh
exec java -jar /opt/gymfit-manager/GymFitManager.jar "$@"
LAUNCH
chmod 755 "$STAGE/usr/bin/$PKG"

# Entrada en el menú de aplicaciones
cat > "$STAGE/usr/share/applications/$PKG.desktop" << DESKTOP
[Desktop Entry]
Type=Application
Name=GymFit Manager
Comment=Gestión de socios del gimnasio
Exec=$PKG
Icon=/opt/$PKG/gymfit.png
Terminal=false
Categories=Office;
DESKTOP

# Metadatos del paquete
SIZE=$(du -sk "$STAGE/opt" | cut -f1)
cat > "$STAGE/DEBIAN/control" << CONTROL
Package: $PKG
Version: $VERSION-1
Section: utils
Priority: optional
Architecture: $ARCH
Depends: openjdk-17-jre | default-jre
Installed-Size: $SIZE
Maintainer: $MAINTAINER
Description: GymFit Manager - gestión de socios
 Aplicación de escritorio (JavaFX) para dar de alta y gestionar
 los socios de la cadena de gimnasios GymFit.
CONTROL

mkdir -p "$OUT"
dpkg-deb --build --root-owner-group "$STAGE" "$OUT/${PKG}_${VERSION}-1_${ARCH}.deb"
echo "Paquete generado en $OUT/${PKG}_${VERSION}-1_${ARCH}.deb"
