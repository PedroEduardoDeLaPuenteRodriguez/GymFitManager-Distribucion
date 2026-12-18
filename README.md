# GymFit Manager · Distribución e instalación

Aplicación de escritorio (JavaFX 21) para dar de alta y gestionar los socios de la cadena de gimnasios **GymFit**.
Este documento recoge cómo se ha empaquetado, firmado, convertido en ejecutable e instalador, y cómo instalar y desinstalar la aplicación.

| | |
|---|---|
| **Autor** | Pedro Eduardo De La Puente Rodriguez |
| **Versión** | 1.0.0 |
| **Módulo / curso** | 2º DAM |
| **Repositorio** | https://github.com/PedroEduardoDeLaPuenteRodriguez/GymFitManager-Distribucion |
| **Descarga del instalador (Windows)** | https://github.com/PedroEduardoDeLaPuenteRodriguez/GymFitManager-Distribucion/releases/tag/v1.0.0 |

## Índice
1. [Contenido del repositorio](#1-contenido-del-repositorio)
2. [Requisitos](#2-requisitos)
3. [JAR ejecutable](#3-jar-ejecutable)
4. [Firma digital](#4-firma-digital)
5. [Ejecutable .exe con Launch4j](#5-ejecutable-exe-con-launch4j)
6. [Asistente de instalación con Inno Setup](#6-asistente-de-instalación-con-inno-setup)
7. [Paquete Linux (.deb)](#7-paquete-linux-deb)
8. [Distribución y prueba](#8-distribución-y-prueba)
9. [Problemas frecuentes](#9-problemas-frecuentes)
10. [Uso de inteligencia artificial](#10-uso-de-inteligencia-artificial)
11. [Licencia](#11-licencia)

---

## 1. Contenido del repositorio

```
GymFitManager/
├── pom.xml                         Configuración Maven (JAR ejecutable + librerías)
├── src/main/java/gymfit/           Código: Launcher (clase main), Main, GymFitController
├── src/main/resources/gymfit/      Interfaz (gymfit.fxml) y estilos (gymfit.css)
├── assets/                         Icono de la aplicación (gymfit.ico y gymfit.png)
├── LICENSE.txt                     Licencia que muestra el instalador
├── dist/launch4j/                  Configuración de Launch4j (gymfit-launch4j.xml)
├── dist/inno/                      Script de Inno Setup (gymfit.iss)
├── dist/linux/                     Scripts para generar el paquete .deb
├── capturas/                       Capturas de todo el proceso
└── .gitignore                      Excluye keystores, contraseñas y ficheros generados
```

Los ficheros generados (`release/`, `installer/`, `target/`) **no** se versionan: el instalador se publica como *asset* en GitHub Releases.
El keystore (`gymfit-keystore.p12`) y cualquier contraseña tampoco están en el repositorio: el `.gitignore` excluye `*.p12`, `*.jks`, `*.keystore`, `*.pem`, `*.key` y ficheros con «password» en el nombre.

## 2. Requisitos

| Herramienta | Para qué | Versión |
|---|---|---|
| JDK | Compilar y usar `keytool` y `jarsigner` | 17 o superior |
| Maven | Construir el JAR (o el integrado en IntelliJ) | 3.8 o superior |
| Launch4j | Generar el `.exe` | 3.50 |
| Inno Setup | Generar el instalador | 7.1.1 (compatible con la serie 6.x) |
| JRE | Ejecutar la aplicación en el equipo destino | 17 o superior |

---

## 3. JAR ejecutable

La clase con el método `main` indicada en el JAR es **`gymfit.Launcher`**. Es una clase auxiliar que solo llama a `Main.main(...)`.
No se usa `Main` directamente porque extiende `Application`: un JAR cuya clase principal extiende `Application` falla al arrancar con el error *«JavaFX runtime components are missing»* cuando JavaFX no está en el *module path*.

El `pom.xml` configura tres cosas:

- **`maven-jar-plugin`**: genera `release/GymFitManager.jar` con `Main-Class: gymfit.Launcher` y un `Class-Path` que apunta a la carpeta `lib/`.
- **`maven-dependency-plugin`**: copia las librerías de JavaFX (`javafx-base`, `javafx-graphics`, `javafx-controls`, `javafx-fxml`) a `release/lib/`.
- **Recursos**: los ficheros `gymfit.fxml` y `gymfit.css` quedan dentro del JAR (paquete `gymfit/`).

**Generar el JAR** (desde IntelliJ: pestaña Maven > Lifecycle > `clean` y `package`; o por terminal):

```
mvn clean package
```

Resultado:

```
release/
├── GymFitManager.jar
└── lib/    javafx-base, javafx-graphics, javafx-controls y javafx-fxml (versión 21.0.2, plataforma Windows)
```

**Comprobar que arranca** (también funciona con doble clic sobre el JAR):

```
java -jar release\GymFitManager.jar
```

![El JAR arranca con java -jar](capturas/00-jar-arranca.png)

> Las librerías de `lib/` dependen del sistema operativo donde se construye. El JAR para Windows se construyó en Windows; para Linux habría que construirlo en Linux.

---

## 4. Firma digital

### 4.1 Conceptos

| Concepto | Qué es |
|---|---|
| **Keystore** | Fichero protegido con contraseña (aquí `gymfit-keystore.p12`, formato PKCS12) que almacena claves privadas y certificados. Es el «llavero» del firmante: no se comparte ni se sube al repositorio. |
| **Alias** | Nombre que identifica una entrada concreta (par de claves + certificado) dentro del keystore. Aquí es `gymfit`. Un mismo keystore puede contener varios alias. |
| **`.SF`** (*Signature File*) | Fichero `META-INF/GYMFIT.SF` añadido al JAR al firmarlo. Contiene el resumen (hash) de cada entrada de `MANIFEST.MF`, que a su vez guarda el hash de cada fichero del JAR. Permite detectar si algún fichero se ha modificado después de firmar. |
| **`.DSA`** (*Signature Block File*) | Fichero `META-INF/GYMFIT.DSA` con la **firma digital del fichero `.SF`** y el **certificado** (clave pública) del firmante. Con él se comprueba quién firmó y que la firma es válida. La extensión depende del algoritmo de la clave: `.DSA` para DSA, `.RSA` para RSA y `.EC` para curva elíptica. |

El nombre `GYMFIT` de ambos ficheros procede del alias, en mayúsculas.

**Cadena de verificación:** el `.DSA` (firma + certificado) valida el `.SF`, que contiene los hashes de las entradas de `MANIFEST.MF`, que contiene los hashes de cada clase y recurso. Si se cambia cualquier fichero del JAR, su hash deja de coincidir y la verificación falla.

> El certificado es **autofirmado** (generado por el propio autor, no por una autoridad certificadora). Demuestra integridad y autoría dentro del proyecto, pero `jarsigner` avisa de que la cadena de certificación no es de confianza. En producción habría que usar un certificado de una autoridad reconocida.

### 4.2 Proceso realizado

Las contraseñas se introducen por teclado cuando las pide cada herramienta; **no se escriben en los comandos ni se guardan en ningún fichero**.

**1. Crear el keystore con su alias** (clave DSA de 2048 bits, firma SHA256withDSA, validez de 365 días):

```
keytool -genkeypair -alias gymfit -keystore gymfit-keystore.p12 -storetype PKCS12 -keyalg DSA -keysize 2048 -sigalg SHA256withDSA -validity 365 -dname "CN=Pedro Eduardo De La Puente Rodriguez, OU=Desarrollo, O=GymFit, L=Sevilla, ST=Andalucia, C=ES"
```

**2. Firmar el JAR con ese keystore y alias:**

```
jarsigner -keystore gymfit-keystore.p12 -storetype PKCS12 release\GymFitManager.jar gymfit
```

![Creación del keystore y firma del JAR](capturas/09-crear-keystone-firmar-jar.png)

**3. Verificar la firma:**

```
jarsigner -verify -verbose -certs release\GymFitManager.jar
```

![Comando de verificación](capturas/09-verificar%20firma-comando.png)

![jar verified](capturas/09-verificar-firma.png)

El resultado confirma el firmante (`CN=Pedro Eduardo De La Puente Rodriguez`), el algoritmo de resumen (SHA-384) y el de firma (SHA256withDSA, clave DSA de 2048 bits), y termina con `jar verified.`

**4. Comprobar los ficheros de firma dentro del JAR:**

```
jar tf release\GymFitManager.jar | findstr META-INF
```

![Ficheros GYMFIT.SF y GYMFIT.DSA en META-INF](capturas/10-sf-dsa.png)

> La firma debe hacerse **antes** de pasar el JAR por Launch4j e Inno Setup. Si se vuelve a ejecutar `mvn package`, Maven regenera el JAR sin firma y hay que firmarlo de nuevo.

---

## 5. Ejecutable .exe con Launch4j

La configuración está guardada en `dist/launch4j/gymfit-launch4j.xml` (en Launch4j: *File > Open*).

| Pestaña | Campo | Valor |
|---|---|---|
| Basic | Output file | `..\..\release\GymFitManager.exe` (carpeta de salida: `release`) |
| Basic | Jar runtime path | `GymFitManager.jar` |
| Basic | Don't wrap the jar, launch only | Marcado: el JAR (firmado) va junto al `.exe`, no embebido |
| Basic | Icon | `..\..\assets\gymfit.ico` |
| Header | Header type | **GUI** (sin ventana de consola) |
| JRE | Min JRE version | **17.0.0** |
| JRE | 64-Bit required | Marcado |
| JRE | JVM options | `-Dfile.encoding=UTF-8` |
| Version Info | Producto y versión | GymFit Manager 1.0.0.0 |

![Launch4j: pestaña Basic](capturas/11-launch4j-basic.png)

![Launch4j: pestaña Header (GUI)](capturas/12-launch4j-header.png)

![Launch4j: pestaña JRE (versión mínima 17.0.0)](capturas/13-launch4j-JRE.png)

Al pulsar *Build wrapper*, el registro confirma que el ejecutable se ha creado en la carpeta `release`:

![Registro de Launch4j](capturas/15-LOG.png)

El `.exe` se ejecuta con doble clic y abre la aplicación sin consola. Necesita estar junto a `GymFitManager.jar` y a la carpeta `lib/`:

![La aplicación arranca desde el .exe](capturas/14-exe-arranca.png)

---

## 6. Asistente de instalación con Inno Setup

El instalador se define en `dist/inno/gymfit.iss`. Se abre en Inno Setup y se compila con *Build > Compile* (Ctrl+F9). El resultado es `installer/GymFitManager-Setup-1.0.0.exe` (unos 10,5 MB).

| Elemento del asistente | Cómo se configura |
|---|---|
| Datos de la aplicación | `AppName`, `AppVersion`, `AppPublisher` y un `AppId` propio |
| Instalar en Program Files | `DefaultDirName={autopf}\GymFit Manager` |
| Elegir la ruta de instalación | `DisableDirPage=no`: se muestra la página de carpeta de destino, editable con *Examinar* |
| Mostrar la licencia | `LicenseFile=..\..\LICENSE.txt` |
| Progreso | Página de instalación estándar con barra de progreso |
| Idioma | Español (`compiler:Languages\Spanish.isl`) |
| Qué copia | `GymFitManager.exe`, `GymFitManager.jar` (firmado), `lib\*` (JavaFX), icono y licencia |
| Accesos directos | Menú Inicio y, opcionalmente, escritorio |
| Ejecutar al terminar | Sección `[Run]` con `postinstall`: casilla *Ejecutar GymFit Manager* |
| Desinstalador | Se genera automáticamente y aparece en *Programas y características* y en el menú Inicio |
| Permisos | `PrivilegesRequired=admin` (necesario para escribir en Program Files) |

![Compilación del instalador en Inno Setup](capturas/15-inno-compilado.png)

---

## 7. Paquete Linux (.deb)

> **Nota:** en esta entrega no se ha generado el `.deb`, porque no se ha dispuesto de un equipo Linux. El proceso queda documentado y los scripts están incluidos en `dist/linux/`.

### 7.1 Con checkinstall

En Ubuntu/Debian, desde la raíz del proyecto (construyendo antes el JAR en Linux con `mvn clean package`):

```bash
sudo apt-get install checkinstall openjdk-17-jdk maven
mvn clean package
sudo checkinstall --pkgname=gymfit-manager --pkgversion=1.0.0 --pkgrelease=1 \
     --pkgarch=amd64 --pkggroup=utils --requires="openjdk-17-jre" \
     --maintainer="Pedro Eduardo De La Puente Rodriguez <pedroeduardodelapurodriguez@gmail.com>" \
     --nodoc --default --install=no ./dist/linux/install-checkinstall.sh
```

`checkinstall` ejecuta `install-checkinstall.sh`, registra los ficheros que se instalan (`/opt/gymfit-manager/`, el lanzador `/usr/bin/gymfit-manager` y la entrada del menú de aplicaciones) y con ellos construye el `.deb`.

### 7.2 Alternativa con dpkg-deb

```bash
./dist/linux/build-deb.sh
```

Construye un paquete equivalente: `gymfit-manager_1.0.0-1_amd64.deb`, con dependencia de `openjdk-17-jre`.

### 7.3 Comandos de instalación y mantenimiento

| Acción | Comando | Efecto |
|---|---|---|
| Instalar | `sudo dpkg -i gymfit-manager_1.0.0-1_amd64.deb` | Copia los ficheros del paquete al sistema y lo registra. No resuelve dependencias: si falta Java se corrige con `sudo apt-get install -f` (o se instala con `sudo apt install ./gymfit-manager_1.0.0-1_amd64.deb`, que sí las resuelve). |
| Desinstalar | `sudo apt-get remove gymfit-manager` | Elimina los ficheros de la aplicación (`/opt/gymfit-manager`, lanzador y entrada de menú), pero **conserva los ficheros de configuración** si los hubiera. |
| Limpiar | `sudo apt-get clean` | Vacía la caché de paquetes `.deb` descargados (`/var/cache/apt/archives`). **No desinstala nada** ni afecta a la aplicación instalada. |
| Purgar | `sudo apt-get purge gymfit-manager` | Desinstala la aplicación **y elimina también sus ficheros de configuración**. Es la eliminación completa. |

Para ejecutar la aplicación: `gymfit-manager` desde la terminal o desde el menú de aplicaciones.

---

## 8. Distribución y prueba

### 8.1 Publicación en GitHub Releases

1. El código se sube al repositorio (sin keystore, contraseñas ni ficheros generados).
2. En GitHub: *Releases > Draft a new release*, con la etiqueta `v1.0.0` y el título «GymFit Manager 1.0.0».
3. Se adjunta como *asset* el instalador `GymFitManager-Setup-1.0.0.exe` y se pulsa *Publish release*.

**Enlace de descarga:** https://github.com/PedroEduardoDeLaPuenteRodriguez/GymFitManager-Distribucion/releases/tag/v1.0.0

### 8.2 Entorno de la prueba

Prueba realizada en: ordenador de clase sin nada instalado previamente para el funcionamiento del ejecutable

### 8.3 Instalación

1. Descargar `GymFitManager-Setup-1.0.0.exe` desde el enlace de la release.
2. Ejecutarlo (pide permisos de administrador) y seguir el asistente.

**Licencia** (hay que aceptarla para continuar):

![Página de licencia](capturas/01-licencia.png)

**Ruta de instalación.** Por defecto es `C:\Program Files\GymFit Manager`. En la prueba se cambió con *Examinar* a `C:\Users\Pedro\Documents\GymFit Manager`, para comprobar que la ruta se puede elegir:

![Elección de la carpeta de destino](capturas/02-ruta.png)

**Progreso:**

![Progreso](capturas/03-progreso.png)

**Resumen antes de instalar:**

![Listo para instalar](capturas/04-final.png)

**Fin del asistente**, con la casilla para ejecutar la aplicación:

![Final del asistente](capturas/04.5-final.png)

### 8.4 Ejecución

Al finalizar con la casilla marcada, la aplicación arranca:

![La aplicación instalada, en ejecución](capturas/05-aplicacion.png)

Además queda registrada en *Panel de control > Programas y características* (editor «Pedro Eduardo De La Puente Rodriguez», versión 1.0.0):

![Aplicación en la lista de programas instalados](capturas/06-instalada.png)

### 8.5 Desinstalación

Se desinstala desde *Programas y características* (o desde el menú Inicio, *Desinstalar GymFit Manager*). El desinstalador confirma el resultado:

![Desinstalación completada](capturas/07-desinstalacion.png)

Tras desinstalar, la carpeta de la aplicación ya no existe:

![Comprobación en el Explorador de archivos](capturas/08-desinstalada.png)

---

## 9. Problemas frecuentes

| Problema | Causa y solución |
|---|---|
| *JavaFX runtime components are missing* | Se ha lanzado `gymfit.Main` en lugar de `gymfit.Launcher`, o falta la carpeta `lib/` junto al JAR. |
| El `.exe` indica que hay que instalar Java | El equipo no tiene JRE 17 o superior. Instalar, por ejemplo, Eclipse Temurin 17. |
| «Una directiva de Control de aplicaciones bloqueó este archivo» (código 4551) | Windows 11 con Smart App Control bloquea ejecutables sin firmar con un certificado de una autoridad reconocida (el certificado autofirmado del proyecto no basta). Soluciones: probar en un equipo sin Smart App Control, firmar el `.exe` con un certificado de confianza (solución de producción) o ejecutar `java -jar GymFitManager.jar`. |
| Windows muestra «Editor desconocido» (SmartScreen) | El instalador no está firmado con un certificado reconocido. Pulsar *Más información > Ejecutar de todas formas*. |
| `jarsigner: unable to open jar file` | Ruta incorrecta: ejecutar el comando desde la raíz del proyecto. |
| `jar is unsigned` al verificar | Se volvió a ejecutar `mvn package` después de firmar. Hay que firmar el JAR otra vez. |
| Launch4j: `No enum constant ... LanguageID` | Valor de idioma no válido en el XML. Debe ser `ENGLISH_US` en `<language>` de `gymfit-launch4j.xml`. |

## 10. Uso de inteligencia artificial

Me he apoyado en el uso de la IA para informarme sobre el apartado 7.0 sobre linux (.deb)

## 11. Licencia

Ver [`LICENSE.txt`](LICENSE.txt). El software se distribuye con fines educativos y de evaluación; incluye las librerías OpenJFX (licencia GPL v2 con Classpath Exception).
