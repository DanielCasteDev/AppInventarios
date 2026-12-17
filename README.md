# Inventarios Astroled

Aplicación para gestionar operaciones de almacén e inventario: recepción de mercancía, preparación de salidas, embalaje, traslados y conteos físicos. Permite consultar documentos, capturar artículos mediante códigos de barras y enviar las operaciones para su procesamiento en SAP Business One a través de una API REST.

El proyecto está desarrollado con **Flutter y Dart**, tiene una base generada en **FlutterFlow** e incorpora lógica personalizada para los flujos de inventario. El nombre del paquete es `astroled_ofc`.

## Contenido

- [Funciones principales](#funciones-principales)
- [Flujo general de trabajo](#flujo-general-de-trabajo)
- [Tecnologías y arquitectura](#tecnologías-y-arquitectura)
- [Requisitos](#requisitos)
- [Instalación y ejecución](#instalación-y-ejecución)
- [Configuración del servidor](#configuración-del-servidor)
- [Estructura del proyecto](#estructura-del-proyecto)
- [Verificación y pruebas](#verificación-y-pruebas)
- [Compilación](#compilación)
- [Manuales de uso](#manuales-de-uso)
- [Mantenimiento](#mantenimiento)

## Funciones principales

| Módulo | Funciones |
| --- | --- |
| Acceso y sesión | Inicio de sesión con las credenciales de la empresa y presentación de módulos según los permisos del usuario. |
| Página principal | Acceso a las operaciones y consulta de documentos abiertos para continuar capturas pendientes. |
| Entradas de mercancía | Consulta y búsqueda de órdenes de compra asignadas al usuario, revisión del detalle y captura de mercancía recibida. |
| Salidas de mercancía | Consulta y búsqueda de órdenes de venta, revisión de artículos y captura de cantidades para surtir. |
| Captura de artículos | Lectura de códigos mediante cámara, lector o ingreso manual; captura de cantidades, consulta de pendientes y revisión de registros capturados. |
| Embalaje | Creación de paquetes, selección de su tipo y distribución de las cantidades capturadas entre los paquetes de una salida. |
| Traslados | Transferencias directas o basadas en solicitudes, captura de artículos y procesamiento del movimiento entre almacenes o ubicaciones. |
| Conteos | Creación y captura de conteos físicos, revisión de artículos y envío para su procesamiento. |
| Ubicaciones | Consulta de ubicaciones para apoyar la captura y la identificación del destino u origen de la mercancía. |
| Conexión | Configuración de la dirección de la API desde la pantalla de acceso, prueba de conexión y almacenamiento de la preferencia en el dispositivo. |

La información de órdenes, artículos, almacenes, ubicaciones y lotes depende de los datos y permisos disponibles en el servicio de la empresa.

## Flujo general de trabajo

1. Abrir la aplicación y comprobar la conexión con el servidor.
2. Iniciar sesión con el usuario asignado.
3. Elegir el módulo y crear una operación o continuar un documento abierto.
4. Seleccionar la orden, solicitud, almacén o ubicación que corresponda.
5. Leer los códigos de los artículos y registrar sus cantidades.
6. Revisar los artículos capturados y, en las salidas que lo requieran, organizar el embalaje.
7. Finalizar o procesar el documento y comprobar la respuesta del sistema.

**Guardar una captura y procesar un documento son pasos distintos.** El registro de artículos permite preparar la operación; la acción de finalizar o enviar a SAP solicita su procesamiento. En los traslados, crear la captura no mueve ni reserva inventario.

## Tecnologías y arquitectura

| Componente | Tecnología o responsabilidad |
| --- | --- |
| Interfaz | Flutter, Material y componentes de FlutterFlow. |
| Lenguaje | Dart; el rango declarado en `pubspec.yaml` es `>=3.0.0 <4.0.0`. |
| Navegación | `go_router`, con rutas y control de acceso según el estado de la sesión. |
| Estado compartido | `provider` y `FFAppState`. |
| Persistencia local | `shared_preferences` para preferencias, datos de sesión y configuración. |
| Comunicación | Peticiones HTTP y respuestas JSON mediante una API REST. |
| Códigos de barras | `mobile_scanner` para lectura con cámara y lógica propia de captura. |
| Integración empresarial | Servicio intermedio que comunica las operaciones con SAP Business One. |

```text
Aplicación Flutter → API REST de inventarios → SAP Business One
```

Este repositorio contiene el cliente Flutter. Para realizar las operaciones de inventario se necesita el servicio backend correspondiente y su conexión con SAP; estos servicios se despliegan y administran por separado.

El repositorio incluye las carpetas de plataforma **Android, iOS y web**. La disponibilidad de funciones como la cámara depende de la plataforma, el navegador, los permisos y el dispositivo.

## Requisitos

- Flutter instalado en el canal estable, con un SDK de Dart compatible con las dependencias del proyecto.
- Git para obtener el repositorio.
- Para Android: SDK de Android, herramientas de compilación y un dispositivo o emulador. La configuración actual utiliza `compileSdkVersion` y `targetSdkVersion` 36.
- Para iOS: macOS con Xcode y las herramientas necesarias para compilar Flutter en esa plataforma.
- Para web: un navegador compatible; para desarrollar se puede ejecutar en Chrome.
- Acceso de red a la API de inventarios y credenciales válidas proporcionadas por la empresa.
- Permiso de cámara cuando se utilice el escáner integrado.

## Instalación y ejecución

Después de clonar el repositorio, abrir una terminal en la carpeta raíz del proyecto.

Comprobar el entorno e instalar las dependencias:

```bash
flutter doctor
flutter pub get
```

Consultar los dispositivos disponibles y ejecutar la aplicación:

```bash
flutter devices
flutter run
```

Para elegir un dispositivo concreto:

```bash
flutter run -d <id-del-dispositivo>
```

Para ejecutar la versión web en Chrome:

```bash
flutter run -d chrome
```

Antes de iniciar sesión, configurar una API accesible desde el equipo donde se ejecuta la aplicación. En web, el servidor también debe permitir las solicitudes desde el origen de la aplicación mediante su configuración de CORS.

## Configuración del servidor

La dirección de la API se puede cambiar desde la aplicación:

1. En la pantalla de inicio de sesión, abrir **Configurar servidor**.
2. Escribir la dirección base de la API, incluyendo el puerto y la ruta si corresponden. Ejemplo: `https://inventarios.ejemplo.com/api`.
3. Pulsar **Probar conexión** para comprobar que el servicio responde.
4. Pulsar **Guardar** y continuar con el inicio de sesión.

La dirección queda guardada en ese dispositivo hasta que se cambie o se borren los datos de la aplicación. Si se omite el protocolo se agrega `http://`; si no se especifica una ruta se agrega `/api`. El diálogo también permite recuperar la dirección original configurada en el código.

La implementación está en [server_config.dart](lib/backend/api_requests/server_config.dart) y la interfaz en [server_config_dialog.dart](lib/login/server_config_dialog.dart). La prueba de conexión consulta el servicio de ubicaciones; una respuesta correcta confirma que ese servicio es accesible, mientras que el inicio de sesión verifica el acceso del usuario.

Las peticiones están centralizadas en [api_calls.dart](lib/backend/api_requests/api_calls.dart), con servicios para autenticación, órdenes de compra y venta, documentos de inventario, códigos de barras, ubicaciones, embalaje, solicitudes de traslado y conteos.

## Estructura del proyecto

```text
astroled_ofc/
├── android/                  Configuración de Android
├── ios/                      Configuración de iOS
├── web/                      Archivos de la versión web
├── assets/                   Imágenes, fuentes y otros recursos
├── docs/manual/              Manuales de uso y capturas de pantalla
├── lib/
│   ├── main.dart             Punto de entrada de la aplicación
│   ├── app_state.dart        Estado compartido
│   ├── auth/                 Gestión de autenticación y sesión
│   ├── backend/              API, configuración del servidor y estructuras de datos
│   ├── flutter_flow/         Componentes, tema y navegación de FlutterFlow
│   ├── custom_code/          Escáner, utilidades y lógica personalizada
│   ├── login/                Acceso y configuración de conexión
│   ├── principal/            Menú y documentos abiertos
│   ├── entrada_mercancias/   Creación de entradas
│   ├── salida_mercancias/    Creación de salidas
│   ├── captura_entrada/      Artículos pendientes y seguimiento de capturas
│   ├── captura_articulos/    Captura individual de artículos
│   ├── captura_rapida/       Captura continua
│   ├── articulos_capturados/ Revisión de registros capturados
│   ├── lista_embalaje/       Lista de paquetes de una salida
│   ├── detalle_paquete/      Administración del contenido de un paquete
│   ├── tipo_paquete/         Selección del tipo de paquete
│   ├── traslados/            Transferencias y solicitudes de traslado
│   ├── conteos/              Creación y captura de conteos físicos
│   ├── ubicaciones/          Consulta de ubicaciones
│   ├── detalle_orden/        Detalle de órdenes de compra
│   ├── detalle_orden_v/      Detalle de órdenes de venta
│   └── splash/               Pantalla inicial
├── test/                     Pruebas automatizadas
├── pubspec.yaml              Dependencias, recursos y versión
└── README.md                 Presentación y guía general del proyecto
```

## Verificación y pruebas

Ejecutar el análisis estático:

```bash
flutter analyze
```

Ejecutar las pruebas automatizadas:

```bash
flutter test
```

La carpeta `test/` incluye pruebas de configuración del servidor, búsquedas de órdenes, códigos y cantidades, mensajes de guardado y errores de API, embalaje, conteos y transferencias, entre otros comportamientos.

Para ejecutar una prueba específica:

```bash
flutter test test/server_config_test.dart
```

La validación completa de una operación requiere comprobar también su resultado con la API y el entorno SAP correspondiente.

## Compilación

Ejecutar el comando correspondiente a la plataforma de destino:

| Plataforma | Comando | Salida habitual |
| --- | --- | --- |
| Android APK | `flutter build apk --release` | `build/app/outputs/flutter-apk/app-release.apk` |
| Android App Bundle | `flutter build appbundle --release` | `build/app/outputs/bundle/release/app-release.aab` |
| Web | `flutter build web --release` | `build/web/` |
| iOS | `flutter build ios --release` | `build/ios/`; requiere macOS y Xcode. |

Para distribuir la aplicación se deben configurar la firma, los certificados y los datos de publicación correspondientes. Actualmente, el bloque `release` de Android utiliza la firma de depuración, por lo que debe ajustarse antes de publicar en una tienda.

## Manuales de uso

- [Manual de uso en PDF](docs/manual/Manual_de_uso_Astroled.pdf).
- [Manual de uso en Word](docs/manual/Manual_de_uso_Astroled.docx).
- [Capturas de pantalla](docs/manual/capturas/).

Los manuales explican los procedimientos de acceso, entradas, salidas, embalaje, traslados, conteos y configuración de conexión. Sus ejemplos y capturas utilizan datos ficticios.

## Mantenimiento

- Mantener las llamadas a servicios y la configuración de conexión en `lib/backend/api_requests/`.
- Concentrar las acciones y utilidades propias en `lib/custom_code/` cuando corresponda.
- Considerar que una nueva exportación desde FlutterFlow puede sobrescribir archivos generados; revisar los cambios antes de integrarlos.
- Actualizar este README y los manuales cuando cambien los módulos o los procedimientos de operación.
- Ejecutar el análisis y las pruebas pertinentes antes de integrar cambios de código.
