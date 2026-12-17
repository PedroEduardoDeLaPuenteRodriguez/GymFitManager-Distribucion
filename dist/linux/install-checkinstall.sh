#!/usr/bin/env bash
# Script que ejecuta checkinstall para registrar la instalación y generar el .deb.
# Uso (desde la raíz del proyecto, tras mvn clean package):
#   sudo checkinstall --pkgname=gymfit-manager --pkgversion=1.0.0 --pkgrelease=1 \
#        --pkgarch=amd64 --pkgsource="." --pkggroup=utils --requires="openjdk-17-jre" \
#        --maintainer="Pedro Eduardo De La Puente Rodriguez <tu-correo@example.com>" \
#        --nodoc --default --install=no ./dist/linux/install-checkinstall.sh
set -e
APP=/opt/gymfit-manager
install -d "$APP/lib"
install -m 644 release/GymFitManager.jar "$APP/"
cp -r release/lib/. "$APP/lib/"
install -m 644 assets/gymfit.png "$APP/"

cat > /usr/bin/gymfit-manager << 'LAUNCH'
#!/bin/sh
exec java -jar /opt/gymfit-manager/GymFitManager.jar "$@"
LAUNCH
chmod 755 /usr/bin/gymfit-manager

cat > /usr/share/applications/gymfit-manager.desktop << 'DESKTOP'
[Desktop Entry]
Type=Application
Name=GymFit Manager
Comment=Gestión de socios del gimnasio
Exec=gymfit-manager
Icon=/opt/gymfit-manager/gymfit.png
Terminal=false
Categories=Office;
DESKTOP
