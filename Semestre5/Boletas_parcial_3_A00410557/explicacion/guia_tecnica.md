# Guía Técnica Completa: Sistema Distribuido de Reserva de Boletas (`Icesi Live Arena`)

> Documento integral de estudio y sustentación técnica del proyecto **Sistema Distribuido de Reserva de Boletas con ZeroC Ice y Vanilla JS (Webpack)**. Todas las rutas, líneas de código, clases, puertos, configuraciones y salidas de ejecución descritas aquí han sido verificadas directamente sobre el código fuente del repositorio.

---

## Tabla de Contenidos

1. [Estructura General del Proyecto](#1-estructura-general-del-proyecto)
2. [Estructura de Directorios](#2-estructura-de-directorios)
3. [Configuración WebSocket (Doble Transporte TCP + WS)](#3-configuración-websocket-doble-transporte-tcp--ws)
4. [Arquitectura del Servidor-Cliente](#4-arquitectura-del-servidor-cliente)
5. [Archivos JSON (`package.json` y `package-lock.json`)](#5-archivos-json-packagejson-y-package-lockjson)
6. [Clases Auto-generadas y Artefactos Derivados ("Las Tripas" del Proyecto)](#6-clases-auto-generadas-y-artefactos-derivados-las-tripas-del-proyecto)
7. [Control de Concurrencia (`synchronized(lock)`)](#7-control-de-concurrencia-synchronizedlock)
8. [Error de Concurrencia: Qué Pasaba Sin `synchronized` y Cómo Se Corrigió](#8-error-de-concurrencia-qué-pasaba-sin-synchronized-y-cómo-se-corrigió)
9. [Polling (Mecanismo de Sincronización) vs. Callbacks / Server-Push](#9-polling-mecanismo-de-sincronización-vs-callbacks--server-push)
10. [Content Hash (`[contenthash]`) y Funcionamiento del Bundle](#10-content-hash-contenthash-y-funcionamiento-del-bundle)
11. [Webpack en Profundidad](#11-webpack-en-profundidad)
12. [Build y Etapas de Desarrollo](#12-build-y-etapas-de-desarrollo)
13. [Resumen Maestro para Sustentación (Todos los Conceptos)](#13-resumen-maestro-para-sustentación-todos-los-conceptos)
14. [Apéndice A: Lista Completa de Solicitudes de Explicación (Cobertura 1 a 1)](#14-apéndice-a-lista-completa-de-solicitudes-de-explicación-cobertura-1-a-1)
15. [Verificación de Ejecución Realizada](#15-verificación-de-ejecución-realizada)
16. [Anexo B: Comunicación Cliente-Servidor y ZeroC Ice en Profundidad](#16-anexo-b-comunicación-cliente-servidor-y-zeroc-ice-en-profundidad)
17. [Anexo C: Empaquetado (Bundling): Qué Es, Cómo Se Hizo y Para Qué Sirve](#17-anexo-c-empaquetado-bundling-qué-es-cómo-se-hizo-y-para-qué-sirve)
18. [Anexo D: Alternativas de Concurrencia y Justificación del Diseño](#18-anexo-d-alternativas-de-concurrencia-y-justificación-del-diseño)

---

## 1. Estructura General del Proyecto

### Ficha de Identificación
- **¿Dónde está?**: `/home/mejia/Documentos/Boletas_parcial_3_A00410557/` (directorio raíz del proyecto).
- **¿Qué es / Para qué sirve?**: Sistema distribuido de venta y reserva de boletas (**Icesi Live Arena** — evento `"EVT-2026-LIVE"`, `"Concierto Icesi Live Rock & Pop 2026"`, `"Auditorio Manuelita - Universidad Icesi"`, fecha `"2026-11-28 20:00"`), con **90 sillas** distribuidas en **3 zonas** y **9 filas** (`A`–`I`, 10 sillas por fila):
  - **VIP (`ZONEVIP`)**: filas `A` y `B` — 20 sillas a **$120.000 COP**.
  - **Platea (`ZONEPLATEA`)**: filas `C`, `D` y `E` — 30 sillas a **$75.000 COP**.
  - **General (`ZONEGENERAL`)**: filas `F`, `G`, `H` e `I` — 40 sillas a **$45.000 COP**.
  Su función principal es permitir que múltiples usuarios reserven boletas de forma concurrente evitando la sobreventa (*overbooking* / *double-booking*), mediante bloqueos temporales de **90 segundos** (`LOCKED`) antes de confirmar la compra (`BOOKED`).
- **¿De dónde viene?**: Proyecto final integrador de la **Universidad Icesi**, curso **Computación en Internet I (`09810 - TIC`, NRC 12378, período 2026-2)**, desarrollado por **Sebastián Mejía Trujillo (`A00410557`)**.
- **¿Cómo se genera?**: Estructurado a partir de la especificación académica en PDF/LaTeX ([Proyecto_Reserva_Boletas_Ice_Webpack.pdf](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/Proyecto_Reserva_Boletas_Ice_Webpack.pdf) y [Proyecto_Reserva_Boletas_Ice_Webpack.tex](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/Proyecto_Reserva_Boletas_Ice_Webpack.tex)) junto con el wireframe [mockup_componentes.png](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/mockup_componentes.png). A partir de esa guía se implementó el backend multi-módulo en **Java 17 + Gradle + ZeroC Ice 3.7** (`codigo_base/`) y el frontend en **JavaScript vanilla (ES6+) + Webpack 5** (`client-js/`), integrados por el lanzador `scripts/dev.js`.

### Explicación Técnica
Es una arquitectura cliente-servidor híbrida orientada a **RPC (Remote Procedure Call)** sobre **ZeroC Ice 3.7**. El backend en Java publica el servicio remoto `BookingService` definido en el contrato neutro Slice (`BookingService.ice`) a través de un único `ObjectAdapter` con **doble transporte**:
1. **Canal TCP nativo** (`default -p 10000`) para el cliente Java de consola y pruebas de estrés concurrente.
2. **Canal WebSocket** (`ws -h 0.0.0.0 -p 10002`) para clientes web en navegadores sin necesidad de servidores puente intermedios (sin Express/Node proxy).

El estado del inventario reside en memoria RAM protegido por un monitor único (`synchronized (lock)`). El frontend es una **SPA (Single Page Application)** sin frameworks (cumpliendo el requisito `RNF-2`), construida con módulos ES6 desacoplados en un grafo acíclico unidireccional (`index.js` → `controller.js` → componentes → hojas `state.js`, `iceClient.js`, `utils.js`, `toast.js`) y empaquetada por **Webpack 5**.

### Explicación Sencilla (Analogía de la Vida Real)
> Es como una **taquilla digital para un concierto**. Hay un solo computador central (el servidor en Java) que guarda el mapa oficial de las 90 sillas en un cuaderno maestro. Muchas personas entran desde sus navegadores web (en JavaScript) al mismo tiempo para elegir dónde sentarse. El sistema asegura que si dos personas hacen clic en la misma silla al mismo segundo, solo una la aparta por 90 segundos para pagar, y la otra recibe aviso inmediato de que ya fue tomada, evitando vender dos veces el mismo asiento.

---

## 2. Estructura de Directorios

### Ficha de Identificación
- **¿Dónde está?**: `/home/mejia/Documentos/Boletas_parcial_3_A00410557/` (documentada también en [README.md](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/README.md#L28-L75)).
- **¿Qué incluye / Para qué sirve?**: Organiza el repositorio separando el contrato compartido, el servidor de negocio, el cliente de consola/pruebas, la interfaz web, los scripts de orquestación y la documentación técnica.
- **¿De dónde viene?**: Definida desde el código base inicial del curso (`codigo_base/`) y ampliada progresivamente durante las fases del proyecto universitario (`client-js/`, `scripts/`, `docs/`, `explicacion/`).
- **¿Cómo se genera?**: Creación de directorios base (`mkdir`), proyecto multi-módulo Gradle (`codigo_base/settings.gradle` con `include 'common', 'server', 'client'`), inicialización Node/npm en `client-js/` (`npm init`), scripts auxiliares en `scripts/`, diagramas Mermaid en `docs/` y compilación de stubs/bundles en carpetas `build/` y `dist/`.

### Mapa Real de Directorios del Repositorio

```text
/home/mejia/Documentos/Boletas_parcial_3_A00410557/
├── codigo_base/                         # Backend Java 17 + Gradle 8.6 (Wrapper)
│   ├── build.gradle                     # Configuración raíz: Java 17, Ice 3.7.10, JUnit 4.13.2, runServer, runClient
│   ├── settings.gradle                  # Define rootProject 'seat-booking-ice' e incluye: common, server, client
│   ├── gradlew / gradlew.bat            # Gradle Wrapper portable (Linux/macOS y Windows)
│   ├── common/                          # Contrato Slice y stubs Java auto-generados
│   │   ├── build.gradle                 # Aplica plugin 'com.zeroc.gradle.ice-builder.slice' y detecta ICE_HOME
│   │   ├── src/main/slice/
│   │   │   └── BookingService.ice       # Contrato IDL Slice compartido (enums, structs, excepciones, 10 RPCs)
│   │   └── build/generated-src/BookingApp/ # 18 archivos .java generados por slice2java
│   ├── server/                          # Servidor ZeroC Ice (TCP 10000 + WS 10002)
│   │   ├── build.gradle                 # Plugin 'application', mainClass = BookingServerApp
│   │   ├── src/main/java/co/icesi/booking/server/
│   │   │   ├── BookingServerApp.java    # Bootstrap Ice, ObjectAdapter dual, ThreadPool (10-100 hilos)
│   │   │   └── BookingServiceImpl.java  # Implementación del servant + monitor synchronized(lock)
│   │   └── src/test/java/co/icesi/booking/server/
│   │       └── BookingServiceImplConcurrencyTest.java # 10 pruebas JUnit de concurrencia y copias defensivas
│   └── client/                          # Cliente Java de consola y prueba de estrés TCP
│       ├── build.gradle                 # Plugin 'application', mainClass = BookingClientApp
│       └── src/main/java/co/icesi/booking/client/
│           └── BookingClientApp.java    # Menú CLI interactivo + bandera --test-concurrency (10 hilos)
├── client-js/                           # Frontend web Vanilla JS + Webpack 5
│   ├── package.json                     # Dependencias (ice 3.7.100), devDependencies (Webpack 5) y scripts npm
│   ├── package-lock.json                # Lockfile (4.530 líneas, lockfileVersion 3) con hashes SHA-512
│   ├── webpack.config.js                # Configuración Webpack 5 (entry, [contenthash], loaders CSS, devServer:3000)
│   ├── scripts/
│   │   └── gen-slice.js                 # Invoca slice2js sobre BookingService.ice → src/generated/BookingService.js
│   ├── src/
│   │   ├── index.html                   # Plantilla HTML5 semántica, modal de checkout y puntos de montaje
│   │   ├── index.js                     # Bootstrap: importa CSS base y llama a start() de controller.js
│   │   ├── controller.js                # Orquestador: polling (1.5s), reloj (500ms), acciones RPC y renderAll()
│   │   ├── state.js                     # Singleton de estado compartido + clientId en sessionStorage ("WEB-...")
│   │   ├── iceClient.js                 # Cliente RPC ZeroC Ice sobre WebSocket (ws://host:10002)
│   │   ├── seatMap.js                   # Renderizado del plano interactivo de 90 sillas y delegación de clics
│   │   ├── utils.js                     # Formateadores Intl (COP y fecha/hora es-CO)
│   │   ├── generated/
│   │   │   └── BookingService.js        # Stubs JS generados desde BookingService.ice (429 líneas)
│   │   ├── components/                  # 7 componentes UI desacoplados:
│   │   │   ├── cart.js                  # Carrito de sillas retenidas y botones Liberar / Confirmar
│   │   │   ├── checkout.js              # Modal de formulario (nombre/correo) y comprobante RES-XXXXXX
│   │   │   ├── connection.js            # Indicador Online/Offline/Conectando y panel de reintento
│   │   │   ├── eventInfo.js             # Panel superior del evento y contadores en vivo
│   │   │   ├── history.js               # Historial de compras confirmadas de la sesión
│   │   │   ├── timer.js                 # Temporizador 90s + alerta urgente (<=10s)
│   │   │   └── toast.js                 # Notificaciones flotantes auto-cerrables (4.2s)
│   │   └── styles/                      # 8 hojas CSS modulares:
│   │       ├── main.css, seat-map.css, cart.css, checkout-modal.css,
│   │       └── event-info.css, booking-history.css, timer.css, toast.css
│   └── dist/                            # Salida de `npm run build`: bundle.[contenthash].js, .map e index.html
├── scripts/
│   └── dev.js                           # Lanzador portable (valida Java, npm, Ice, puertos 10000/10002/3000)
├── docs/                                # Documentación visual y sustentación (Mermaid)
│   ├── 01-diagrama-sistema-completo.md  # C4 Nivel 2, estructura global y flujograma E2E
│   ├── 02-diagramas-backend-java.md     # UML de clases, modelo monitor thread-safe, lockSeat y confirmBooking
│   ├── 03-diagramas-frontend-js.md      # Grafo acíclico (DAG) de módulos y bucles de polling/timer
│   ├── 04-diagramas-flujo-y-secuencia.md# Secuencias de carrera concurrente, timeout 90s y checkout
│   └── 05-guia-sustentacion-oral.md     # Guion y preguntas frecuentes para sustentación
├── explicacion/
│   └── guia_tecnica.md                  # Esta guía técnica completa
├── README.md                            # Documentación principal del repositorio (345 líneas)
├── Proyecto_Reserva_Boletas_Ice_Webpack.tex / .pdf # Enunciado y rúbrica oficial del proyecto
├── mockup_componentes.png / .svg        # Wireframe de referencia de la interfaz
├── logo-icesi.png                       # Logo institucional usado en el LaTeX
└── video/IMG_1736.MOV                   # Video demostrativo del proyecto
```

### Explicación Técnica
La separación en módulos evita acoplamientos circulares:
- En Java (`codigo_base/`), `server` y `client` dependen únicamente de `common` (`implementation project(':common')` en `server/build.gradle` y `client/build.gradle`), por lo que ambos compilan contra los mismos tipos generados desde `BookingService.ice`.
- En JavaScript (`client-js/src/`), `index.js` arranca `controller.js`, el cual orquesta `seatMap.js` y los 7 archivos de `components/`, mientras todos leen `state.js` sin importar nunca a `controller.js`.
- En la raíz, `scripts/dev.js` abstrae el arranque multi-plataforma (Linux, macOS y Windows) de ambos mundos.

### Explicación Sencilla (Analogía de la Vida Real)
> Imagina que tu casa tiene habitaciones especializadas para que nada se mezcle: en la cocina se prepara la comida (`codigo_base/server/`), el libro de recetas común que todos leen está en el pasillo (`codigo_base/common/`), la sala donde entran los invitados es el frontend (`client-js/`), la caja de herramientas está en el cuarto útil (`scripts/`), y los planos de la casa están en la carpeta del escritorio (`docs/`). Así cualquiera sabe exactamente dónde buscar o arreglar algo sin romper lo demás.

---

## 3. Configuración WebSocket (Doble Transporte TCP + WS)

### Ficha de Identificación
- **¿Dónde está?**:
  - **Servidor Java**: [BookingServerApp.java](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/codigo_base/server/src/main/java/co/icesi/booking/server/BookingServerApp.java#L15-L67) (líneas 15, 44–54, 63–67).
  - **Cliente Web JS**: [iceClient.js](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/client-js/src/iceClient.js#L7-L29) (líneas 7, 13–29).
  - **Cliente Nativo Java (TCP)**: [BookingClientApp.java](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/codigo_base/client/src/main/java/co/icesi/booking/client/BookingClientApp.java#L15-L49) (líneas 15–17, 37, 46–48).
  - **Configuración Webpack para WebSocket en navegador**: [webpack.config.js](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/client-js/webpack.config.js#L25-L31) (líneas 6, 25–31).
  - **Orquestador de desarrollo**: [dev.js](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/scripts/dev.js#L308-L353) (líneas 308, 337, 352).
- **¿Qué es / Para qué sirve?**: Encapsulación del protocolo binario de ZeroC Ice dentro de conexiones WebSocket (`ws://host:10002`) para que los navegadores web (Chrome, Firefox, Edge, Safari) puedan invocar métodos RPC directamente sobre el servidor Java, dado que los navegadores bloquean las conexiones TCP crudas por seguridad.
- **¿De dónde viene?**: Decisión de diseño de arquitectura (requisito `RNF-4`) para conectar el navegador directamente al `ObjectAdapter` de Java sin introducir un backend intermedio HTTP/REST en Node.js.
- **¿Cómo se genera / configura?**:
  1. En `BookingServerApp.java` (líneas 50–54):
     ```java
     int wsPort = port + 2; // Puerto 10002 para WebSocket de navegadores
     String endpoint = String.format("default -p %d:ws -h 0.0.0.0 -p %d", port, wsPort);
     ObjectAdapter adapter = communicator.createObjectAdapterWithEndpoints("BookingServerAdapter", endpoint);
     ```
     Esto registra un **único adaptador** escuchando simultáneamente en `default -p 10000` (TCP para clientes Java) y `ws -h 0.0.0.0 -p 10002` (WebSocket en todas las interfaces de red para navegadores).
  2. En `client-js/src/iceClient.js` (líneas 13–29):
     ```javascript
     const WS_PORT = 10002;
     const host = new URLSearchParams(window.location.search).get("host") || window.location.hostname || "localhost";
     communicator = Ice.initialize();
     const proxy = communicator.stringToProxy(`BookingService:ws -h ${host} -p ${WS_PORT}`);
     service = await BookingApp.BookingServicePrx.checkedCast(proxy);
     ```
  3. En `client-js/webpack.config.js` (líneas 6, 25–31):
     `target: "web"` y `resolve: { fallback: { net: false, fs: false } }` desactivan las dependencias de sockets/archivos de Node.js que trae el paquete `ice`, haciendo que Ice utilice la API nativa `window.WebSocket` del navegador (verificado en `node_modules/ice/src/Ice/WSEndpoint.js`, línea 211: `return typeof WebSocket !== "undefined";`).

> **Precisión de ubicación verificada:** la cadena de endpoints y la creación del `ObjectAdapter` viven en **`BookingServerApp.java`** (líneas 50–54), no en `BookingServiceImpl.java`. `BookingServiceImpl` no abre puertos ni sockets: es el *servant* que Ice publica dentro de ese adaptador. El endpoint real es un único string con dos transportes: `default -p 10000:ws -h 0.0.0.0 -p 10002`; no son dos adaptadores separados.

### Explicación Técnica
Los navegadores web operan dentro de un entorno *sandbox* donde JavaScript no tiene acceso a sockets TCP directos (`java.net.Socket` o `net.Socket` de Node) por políticas de seguridad de red y aislamiento de origen. ZeroC Ice resuelve esto implementando un transporte `ws` que encapsula los mensajes del protocolo Ice dentro de tramas binarias de **WebSocket**.
- **Navegadores**: se conectan al proxy `"BookingService:ws -h <host> -p 10002"`. Además, `getEndpoint()` y `getService()` leen el parámetro de URL `?host=...` (útil si el servidor Java corre en una máquina distinta a la que sirve el frontend en el puerto `3000`, o usando `window.location.hostname` automáticamente si están en el mismo servidor/VM).
- **Clientes Java nativos (`BookingClientApp`)**: se conectan por TCP directo usando `"BookingService:default -h localhost -p 10000"`.
- **Unicidad de servant**: ambos canales apuntan al mismo objeto `BookingServiceImpl` registrado bajo la identidad `"BookingService"` en `BookingServerAdapter`, garantizando que las reservas hechas desde consola Java y desde el navegador compartan exactamente el mismo estado y el mismo candado `synchronized(lock)`.

### Explicación Sencilla (Analogía de la Vida Real)
> Imagina que el servidor Java es un edificio con dos entradas:
> - La **puerta principal (TCP puerto 10000)**, por donde entran directo las aplicaciones Java de escritorio.
> - Un **túnel especial autorizado (WebSocket puerto 10002)** para los navegadores web.
>
> Los navegadores como Chrome o Firefox tienen un guardia de seguridad muy estricto que dice *"aquí nadie puede abrir conexiones TCP crudas por la puerta principal"*. Entonces ZeroC Ice mete sus paquetes de mensajes dentro de un tren que viaja por el túnel WebSocket. Al llegar al edificio, ambos canales llegan a la misma taquilla (`BookingServiceImpl`), así que el vendedor atiende igual a quien llegó por la puerta principal que a quien llegó por el túnel.

---

## 4. Arquitectura del Servidor-Cliente

### Ficha de Identificación
- **¿Dónde está?**:
  - **Bootstrap y Red del Servidor**: [BookingServerApp.java](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/codigo_base/server/src/main/java/co/icesi/booking/server/BookingServerApp.java) (108 líneas).
  - **Lógica de Negocio y Estado Thread-Safe**: [BookingServiceImpl.java](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/codigo_base/server/src/main/java/co/icesi/booking/server/BookingServiceImpl.java) (486 líneas).
  - **Contrato Compartido**: [BookingService.ice](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/codigo_base/common/src/main/slice/BookingService.ice) (127 líneas).
  - **Cliente RPC Web**: [iceClient.js](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/client-js/src/iceClient.js) (118 líneas).
  - **Orquestador Frontend y Estado**: [controller.js](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/client-js/src/controller.js) (175 líneas) y [state.js](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/client-js/src/state.js) (25 líneas).
  - **Nota importante sobre `webconfig.server.js`**: **No existe ningún archivo llamado `webconfig.server.js`** en el proyecto. Toda la configuración de red, pool de hilos y endpoints del servidor está en `BookingServerApp.java` (y la configuración del servidor web de desarrollo del frontend en `client-js/webpack.config.js` bajo `devServer`).
- **¿Qué es / Para qué sirve?**: Define cómo el frontend en el navegador (o el cliente CLI en Java) se comunica mediante llamadas RPC tipadas con el servidor Java, cómo se gestionan los hilos concurrentes y cómo se mantiene desacoplada la interfaz de usuario.
- **¿De dónde viene?**: Diseño arquitectónico en capas documentado en [docs/01-diagrama-sistema-completo.md](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/docs/01-diagrama-sistema-completo.md), [docs/02-diagramas-backend-java.md](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/docs/02-diagramas-backend-java.md) y [docs/03-diagramas-frontend-js.md](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/docs/03-diagramas-frontend-js.md).
- **¿Cómo se genera el flujo?**:
  1. **Inicio del Servidor (`BookingServerApp.java`, líneas 41–75)**: crea `InitializationData` con `Ice.MessageSizeMax = "4096"` (4 MB), `Ice.ThreadPool.Server.Size = "10"` y `Ice.ThreadPool.Server.SizeMax = "100"`, abre el `ObjectAdapter` `"BookingServerAdapter"` con `"default -p 10000:ws -h 0.0.0.0 -p 10002"`, instancia `new BookingServiceImpl()`, lo registra con identidad `"BookingService"` y llama `adapter.activate()` y `communicator.waitForShutdown()`.
  2. **Inicio del Frontend (`index.js` → `controller.js`)**: `index.js` importa `main.css` y `seat-map.css` y ejecuta `start()`. `controller.js` inicializa los callbacks de `connection`, `cart` y `checkout`, dispara `refresh()` inicial y arranca dos timers (`POLL_INTERVAL = 1500` ms y `TIMER_INTERVAL = 500` ms).
  3. **Conexión y Llamada RPC (`iceClient.js`)**: `getService()` inicializa el `Communicator` (`Ice.initialize()`), crea el proxy (`stringToProxy("BookingService:ws -h <host> -p 10002")`) y valida el tipo remoto mediante `checkedCast(proxy)`.
  4. **Ejecución en el Servidor (`BookingServiceImpl.java`)**: Un hilo del `ThreadPool` de Ice recibe la invocación, adquiere `synchronized (lock)`, limpia bloqueos expirados (`releaseExpiredLocks()`), ejecuta la lógica de negocio, genera copias defensivas y retorna la respuesta binaria al navegador.
  5. **Actualización de UI (`controller.js` + `state.js` + `components/`)**: `controller.js` guarda el resultado en el singleton `state` y ejecuta `renderAll()`, redibujando cada componente desacoplado.

> **Precisión sobre la cadena del proxy:** la cadena real usada por el cliente web es `BookingService:ws -h <host> -p 10002` (construida en `iceClient.js` con `WS_PORT = 10002`). La forma `"WS:tcp -h localhost -p 10002/BookingService"` que aparece en algunas listas de estudio **no** corresponde al código actual: Ice usa el formato `identidad:transporte -h host -p puerto`, no un esquema `WS:` ni una ruta `/BookingService` al final.

### Arquitectura de Capas del Frontend (Grafo Acíclico / DAG)

```text
Hojas compartidas (sin dependencias hacia arriba):
   state.js      utils.js      toast.js      iceClient.js
      ↑             ↑             ↑               ↑
Componentes UI desacoplados (solo leen state y emiten callbacks):
   connection    eventInfo    timer    history    cart    checkout    seatMap
                                  ↑
Orquestador único (muta state, ejecuta RPC, llama renderAll()):
                            controller.js
                                  ↑
Bootstrap:                    index.js
```

**Reglas clave del diseño**:
- **`state.js`** genera `clientId` (`"WEB-..."`) en **`sessionStorage`** (`"arena-client-id"`), no en `localStorage`. Esto aísla cada pestaña del navegador para poder simular múltiples compradores compitiendo desde el mismo computador.
- **Unidireccionalidad**: Ningún componente importa a `controller.js` ni a otro componente hermano (salvo `checkout.js`, que invoca `api.confirmBooking(...)` y `toast.notify(...)` y recibe `{ refresh }` inyectado).
- **Guardia `state.isBusy`**: Evita que el usuario dispare dos clics de bloqueo/liberación simultáneos mientras una llamada RPC está en curso.

### Explicación Técnica
El patrón RPC con ZeroC Ice elimina la necesidad de construir endpoints REST, controladores HTTP, parseo manual de JSON o códigos de estado HTTP. El proxy generado (`BookingServicePrx`) actúa como un representante local del objeto remoto: realiza el **marshaling** (serialización binaria de argumentos como `seatId`, `clientId`, `StringSeq`) en el cliente, lo transporta por WebSocket o TCP hasta el `ObjectAdapter` de Java, y el esqueleto hace el **unmarshaling**, invoca `BookingServiceImpl` dentro de uno de los 10–100 hilos del `ThreadPool`, y devuelve estructuras tipadas o excepciones remotas tipadas (`SeatNotAvailableException`, `LockExpiredException`, `InvalidBookingException`).

### Explicación Sencilla (Analogía de la Vida Real)
> Piensa en un **restaurante de lujo**:
> - Tú (el navegador web en JavaScript) estás sentado en la mesa; no puedes entrar directo a la cocina a mover las ollas.
> - La cocina es el **servidor Java (`BookingServiceImpl`)**, donde está el inventario real de las 90 sillas y el chef que atiende en orden.
> - El **Proxy (`iceClient.js` + `BookingService.js`)** es el **mesero**: tú le hablas en tu idioma (*"apártame la silla A-1"*), el mesero anota la orden en un código estándar (Slice), cruza el pasillo (WebSocket en puerto 10002), se lo entrega al chef, espera la respuesta (con el candado `synchronized` para que no choque con otro mesero) y vuelve a tu mesa con el resultado en la mano.

> **Ampliación:** el detalle completo de cómo viaja una llamada RPC, qué hace ZeroC Ice en cada extremo, cómo se mapean los tipos Slice a Java/JavaScript y por qué se eligió Ice frente a REST, gRPC, RMI o WebSocket puro se desarrolla en el **Anexo B (sección 16)**.

---

## 5. Archivos JSON (`package.json` y `package-lock.json`)

### Ficha de Identificación
- **¿Dónde están?**: En el directorio del frontend, siendo los **únicos 2 archivos JSON del código fuente del repositorio** (sin contar `node_modules/`):
  1. [client-js/package.json](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/client-js/package.json) (23 líneas).
  2. [client-js/package-lock.json](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/client-js/package-lock.json) (4.530 líneas).
- **¿Para qué sirven?**:
  - `package.json`: Archivo de manifiesto humano del proyecto frontend. Declara nombre, scripts (`start`, `build`, `slice`, `postinstall`), dependencia de ejecución (`ice`) y herramientas de empaquetado/desarrollo (`devDependencies`).
  - `package-lock.json`: Archivo de bloqueo (*lockfile*, versión 3) que registra el árbol exacto de todas las dependencias directas y transitivas instaladas en `node_modules/`, con su versión precisa, URL de descarga y hash de integridad criptográfica (`SHA-512`).
- **¿De dónde vienen?**: `package.json` fue creado manualmente al inicializar `client-js/` (commit `2c85710`) y actualizado luego para garantizar compatibilidad con Node.js 18 (commit `2b97673`); `package-lock.json` fue generado automáticamente por `npm install` leyendo `package.json`.
- **¿Cómo se generan?**: `package.json` se edita manualmente o con `npm init` / `npm install --save[-dev]`; `package-lock.json` es generado y actualizado automáticamente por `npm` cuando resuelve el árbol completo de dependencias desde el registro de npm (`registry.npmjs.org`).

### 5.1 Análisis Detallado de `client-js/package.json`

Contenido real completo del archivo (23 líneas):
```json
{
  "name": "icesi-live-arena-client",
  "version": "1.0.0",
  "private": true,
  "description": "Cliente web Vanilla JS para Icesi Live Arena usando ZeroC Ice sobre WebSocket",
  "scripts": {
    "start": "webpack serve --mode development",
    "build": "webpack --mode production",
    "slice": "node scripts/gen-slice.js",
    "postinstall": "node -e \"const f=require('path').join('node_modules','webpack-dev-server','lib','Server.js');if(require('fs').existsSync(f)){let c=require('fs').readFileSync(f,'utf8');if(c.includes('with { type: \\\"json\\\" }')){c=c.replace('import schema from \\\"./options.json\\\" with { type: \\\"json\\\" };','const schema = createRequire(import.meta.url)(\\\"./options.json\\\");');require('fs').writeFileSync(f,c);}}\""
  },
  "dependencies": {
    "ice": "3.7.100"
  },
  "devDependencies": {
    "css-loader": "7.1.5",
    "html-webpack-plugin": "5.6.8",
    "style-loader": "4.0.0",
    "webpack": "5.112.2",
    "webpack-cli": "7.3.1",
    "webpack-dev-server": "6.1.0"
  }
}
```

#### Por qué cada campo es crítico

| Campo / Clave | ¿Qué hace exactamente? | Si lo quitas o falla... |
| :--- | :--- | :--- |
| `"private": true` | Evita que el paquete se publique accidentalmente en el registro público de npm. | Riesgo de publicación accidental si se corre `npm publish`. |
| `"dependencies": { "ice": "3.7.100" }` | Instala la biblioteca oficial de ZeroC Ice para JS (necesaria en tiempo de ejecución dentro del navegador). | `iceClient.js` y `BookingService.js` fallarían al importar `"ice"`; no habría RPC sobre WebSocket. |
| `"devDependencies"` | Herramientas usadas solo al compilar/desarrollar (`webpack` 5.112.2, `webpack-cli` 7.3.1, `webpack-dev-server` 6.1.0, `html-webpack-plugin` 5.6.8, `css-loader` 7.1.5, `style-loader` 4.0.0). | No habría servidor de desarrollo (`npm start`), ni compilación CSS/HTML, ni bundle de producción (`npm run build`). |
| `"start"` | Lanza `webpack serve --mode development` en el puerto `3000` con HMR (Hot Module Replacement). | No podrías levantar el servidor local de desarrollo del frontend. |
| `"build"` | Lanza `webpack --mode production`, minifica y emite `dist/bundle.[contenthash].js` + `dist/index.html`. | No podrías empaquetar el cliente web optimizado para producción. |
| `"slice"` | Ejecuta `node scripts/gen-slice.js`, leyendo `BookingService.ice` y regenerando `src/generated/BookingService.js`. | No podrías regenerar los proxies JavaScript si cambia el contrato `.ice`. |
| `"postinstall"` | Parche automático tras `npm install`: reemplaza la sintaxis ESM `import schema from "./options.json" with { type: "json" };` de `webpack-dev-server` por `createRequire(...)` para que funcione en **Node.js 18** (`v18.19.1`), que aún no soporta `import ... with { type: "json" }`. | En Node.js 18, `npm start` fallaría con `SyntaxError` al arrancar `webpack-dev-server`. |

### 5.2 Análisis Detallado de `client-js/package-lock.json`

- **Tamaño real**: **4.530 líneas**, `"lockfileVersion": 3`.
- **Qué contiene**:
  1. Metadatos de la raíz (`"name": "icesi-live-arena-client"`, `"hasInstallScript": true` por el `postinstall`, dependencias directas).
  2. Sección `"packages"` con cada paquete directo y transitivo (sub-dependencias de Webpack, Ice, loaders, etc.), su ruta en `node_modules/...`, `"version"`, `"resolved"` (URL exacta del tarball `.tgz`) e `"integrity"` (hash `sha512-...`).
- **Para qué sirve**: Garantiza **reproducibilidad determinista**. Si dos estudiantes o un servidor de despliegue ejecutan `npm install` (o `npm ci`), obtienen exactamente las mismas versiones y los mismos binarios verificados criptográficamente, evitando el clásico *"en mi computador sí funciona"*.

### 5.3 Explicación Sencilla: La Lista de Regalos y la Foto de Seguridad

> - **`package.json` = Tu Lista de Deseos de Cumpleaños**: Le dices a tus papás (npm): *"Quiero la librería Ice `3.7.100`, Webpack `5.112.2`, y estas instrucciones para armar todo (`scripts`)"*. Si olvidas poner Ice en la lista, nadie sabe que hay que comprarlo.
> - **`package-lock.json` = La Foto Sellada de Cada Caja que Llegó**: Cuando el repartidor (`npm install`) trae los regalos y todas las piezas pequeñas que necesitan por dentro (dependencias transitivas), toma una foto con el peso exacto, el número de serie y el sello de seguridad (`SHA-512`) de cada caja. Así, si tu compañero instala el proyecto en otro computador, la foto garantiza que reciba exactamente las mismas piezas sin alteraciones ni versiones incompatibles.

| Característica | `package.json` (La Lista) | `package-lock.json` (La Foto Sellada) |
| :--- | :--- | :--- |
| **¿Para qué sirve?** | Decirle a npm qué necesita el proyecto y qué scripts ejecutar | Fijar la versión exacta, URL y hash de cada librería instalada |
| **¿Quién lo crea?** | El desarrollador (manualmente) | npm (automáticamente al ejecutar `npm install`) |
| **¿Cuándo se edita?** | Cuando agregas/quitas librerías o cambias scripts | No se edita a mano; npm lo actualiza solo |
| **Tamaño en el repo** | 23 líneas | 4.530 líneas |
| **Analogía** | Lista de deseos de cumpleaños / orden de pizza | Sello de garantía, número de serie y foto de entrega |

### 5.4 Por Qué No Existen Otros JSON de Configuración (y Comparación con Gradle)

El proyecto cumple `RNF-2` (Vanilla JS puro, sin TypeScript ni frameworks) y usa JUnit en Java, por lo que deliberadamente **no existen** estos archivos JSON habituales en otros stacks:

| Posible archivo | ¿Por qué NO está en el proyecto? |
| :--- | :--- |
| `tsconfig.json` | El frontend usa JavaScript moderno (ES6+) puro, no TypeScript. |
| `jest.config.js` | Las pruebas automatizadas están en Java con **JUnit 4.13.2** (`codigo_base/server/src/test/`). |
| `.babelrc` / `babelrc.json` | No se usa Babel; los navegadores modernos soportan ES6+ nativamente y Webpack 5 procesa directamente los módulos JS y CSS. |
| `eslint.config.js` | No hay configuración de linter externa; el proyecto mantiene estilo consistente directo. |

**Relación con Gradle (Backend)**: En Java el equivalente a `package.json` son `codigo_base/settings.gradle` (3 líneas, declara los submódulos `common`, `server`, `client`) y `codigo_base/build.gradle` (59 líneas, declara `Java 17`, `com.zeroc:ice:3.7.10`, `junit:junit:4.13.2`, plugin `com.zeroc.gradle.ice-builder.slice` `1.5.0` y las tareas `runServer` y `runClient`).

### 5.5 Flujo Completo de Cómo Interactúan los JSON con el Build

```text
1. Desarrollador define dependencias y scripts en client-js/package.json
      ↓
2. Ejecuta `npm install` dentro de client-js/
      ↓
3. npm resuelve dependencias directas y transitivas → verifica hashes SHA-512
   → descarga en client-js/node_modules/ → actualiza client-js/package-lock.json
   → ejecuta script `postinstall` (parche Node 18 en webpack-dev-server)
      ↓
4. Desarrollador ejecuta comandos definidos en package.json:
   • `npm run slice` → node scripts/gen-slice.js → BookingService.js
   • `npm start`     → webpack serve --mode development (puerto 3000 + HMR)
   • `npm run build` → webpack --mode production → dist/bundle.[contenthash].js + dist/index.html
```

---

## 6. Clases Auto-generadas y Artefactos Derivados ("Las Tripas" del Proyecto)

Esta sección explica qué archivos del proyecto se generan automáticamente a partir de otros, dónde viven, de dónde vienen y para qué sirven.

### 6.1 Clases Java Auto-generadas desde Slice (`slice2java`)

- **¿Dónde están?**: `codigo_base/common/build/generated-src/BookingApp/*.java` (**18 archivos Java** verificados en disco).
- **¿Para qué sirven?**: Constituyen los **stubs cliente**, **esqueletos servidor**, **estructuras de datos**, **enumeraciones**, **excepciones tipadas** y **helpers de serialización binaria** que permiten a `BookingServerApp`, `BookingServiceImpl`, `BookingClientApp` y `BookingServiceImplConcurrencyTest` comunicarse con el protocolo Ice por TCP (`10000`) y WebSocket (`10002`).
- **¿De dónde vienen?**: Del contrato único [BookingService.ice](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/codigo_base/common/src/main/slice/BookingService.ice) (127 líneas), compilado por `slice2java` mediante el plugin `com.zeroc.gradle.ice-builder.slice` versión `1.5.0` configurado en [codigo_base/build.gradle](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/codigo_base/build.gradle#L4) y [codigo_base/common/build.gradle](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/codigo_base/common/build.gradle#L46-L64).
- **¿Cómo se generan?**: Al ejecutar `./gradlew :common:compileSlice` o `./gradlew build` (o `runServer`/`runClient`/`test`), el plugin detecta `ICE_HOME` (o `/usr/bin/slice2java`), lee `codigo_base/common/src/main/slice/BookingService.ice`, ejecuta `slice2java` y deposita los **18 archivos** en `codigo_base/common/build/generated-src/BookingApp/`, carpeta añadida al `sourceSet` principal en `common/build.gradle`.

#### Lista Completa y Verificada de los 18 Archivos Java Generados

| # | Archivo generado en `BookingApp/` | Tipo / Origen en `BookingService.ice` | Función en el sistema |
|---|---|---|---|
| 1 | `BookingService.java` | `interface BookingService` | Interfaz servant Java que implementa `BookingServiceImpl` (las 10 operaciones RPC). |
| 2 | `BookingServicePrx.java` | `interface BookingService` | Interfaz del proxy tipado usada por `BookingClientApp` para invocar métodos remotos por TCP. |
| 3 | `_BookingServicePrxI.java` | `interface BookingService` | Implementación concreta interna del proxy generada por Ice (`checkedCast`, envío binario). |
| 4 | `SeatZone.java` | `enum SeatZone` | Enumeración de zonas: `ZONEVIP`, `ZONEPLATEA`, `ZONEGENERAL`. |
| 5 | `SeatState.java` | `enum SeatState` | Enumeración de estados: `AVAILABLE`, `LOCKED`, `BOOKED`. |
| 6 | `Seat.java` | `struct Seat` | Modelo de silla (`id`, `zone`, `row`, `number`, `price`, `state`, `lockedByClientId`, `lockTimestamp`, `lockDurationSeconds`) con `.clone()`. |
| 7 | `EventInfo.java` | `struct EventInfo` | Metadatos del concierto, precios por zona y contadores (`totalSeats`, `availableSeats`, `lockedSeats`, `bookedSeats`). |
| 8 | `BookingRecord.java` | `struct BookingRecord` | Registro de reserva confirmada almacenado en `bookingsList` (`bookingCode`, `seatIds`, `totalAmount`, `timestamp`, datos comprador). |
| 9 | `LockResult.java` | `struct LockResult` | Respuesta de `lockSeat`: `success`, `seatId`, `message`, `expiresAt`. |
| 10 | `BookingResult.java` | `struct BookingResult` | Respuesta de `confirmBooking`: `success`, `bookingCode`, `message`, `seatIds`, `totalAmount`, `timestamp`. |
| 11 | `SeatListHelper.java` | `sequence<Seat> SeatList` | Helper de lectura/escritura binaria en Ice streams para arreglos `Seat[]`. |
| 12 | `BookingListHelper.java` | `sequence<BookingRecord> BookingList` | Helper de serialización en Ice streams para arreglos `BookingRecord[]`. |
| 13 | `LockResultListHelper.java` | `sequence<LockResult> LockResultList` | Helper de serialización en Ice streams para listas `LockResult[]`. |
| 14 | `BookingException.java` | `exception BookingException` | Excepción remota base con campo `reason`. |
| 15 | `SeatNotFoundException.java` | `exception SeatNotFoundException` | Subclase lanzada cuando un `seatId` no existe en `seatsMap`. |
| 16 | `SeatNotAvailableException.java` | `exception SeatNotAvailableException` | Subclase lanzada en `lockSeat` si la silla está `BOOKED` o `LOCKED` por otro cliente. |
| 17 | `LockExpiredException.java` | `exception LockExpiredException` | Subclase lanzada en `confirmBooking` si los 90 s del bloqueo vencieron. |
| 18 | `InvalidBookingException.java` | `exception InvalidBookingException` | Subclase lanzada si faltan sillas, hay IDs duplicados, falta el nombre, el email es inválido o la silla está `AVAILABLE`. |

*(Nota: `sequence<string> StringSeq` en Slice se mapea nativamente a `String[]` en Java usando helpers internos de Ice, por eso no requiere un `StringSeqHelper.java` separado en Java, aunque sí genera `StringSeqHelper` dentro de `BookingService.js`).*

> **Nota sobre el conteo (17 vs. 18 archivos):** La lista original de solicitudes menciona **17** archivos Java generados. En el repositorio actual hay **18** porque, además de los 17 nombres solicitados, `slice2java` genera `LockResultListHelper.java` para la secuencia `sequence<LockResult> LockResultList` definida en el contrato. Los 17 archivos de la lista original están todos presentes; el archivo adicional es ese helper de serialización.

### 6.2 Stubs JavaScript Auto-generados desde Slice (`slice2js`)

- **¿Dónde están?**: [client-js/src/generated/BookingService.js](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/client-js/src/generated/BookingService.js) (429 líneas).
- **¿Para qué sirven?**: Traducen el contrato `BookingService.ice` a clases JavaScript ES6 compatibles con el paquete npm `ice` (`3.7.100`), incluyendo serialización `_write`/`_read`, tamaños mínimos en wire (`minWireSize`), enums (`SeatZone`, `SeatState`), excepciones (`BookingException` y sus 4 hijas) y la definición `Slice.defineOperations(BookingApp.BookingService, BookingApp.BookingServicePrx, ...)` de las **10 operaciones RPC**. Es importado por `iceClient.js`, **no** genera ni sobreescribe `iceClient.js`.
- **¿De dónde vienen y cómo se generan?**: Mediante [client-js/scripts/gen-slice.js](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/client-js/scripts/gen-slice.js) al correr `npm run slice` dentro de `client-js/`:
  1. Localiza `codigo_base/common/src/main/slice/BookingService.ice`.
  2. Crea un directorio temporal en el SO (`os.tmpdir()`), copia el `.ice` e antepone la directiva `[["js:cjs-module"]]` **sin modificar el archivo `.ice` original** (para que el build Java no falle).
  3. Busca el compilador `slice2js` (en `SLICE2JS`, `node_modules/.bin/slice2js` o `/usr/bin/slice2js` en `PATH`) y ejecuta `slice2js --output-dir src/generated <tempContract>`.
  4. Escribe `client-js/src/generated/BookingService.js` exportando `exports.BookingApp = BookingApp;` y borra la carpeta temporal.

### 6.3 Otros Artefactos Generados del Proyecto

1. **Bundle de producción Webpack (`client-js/dist/`)**: Generado por `npm run build` (`webpack --mode production`) leyendo `client-js/webpack.config.js` a partir de `./src/index.js`. Produce `bundle.<contenthash>.js` (observado: `bundle.520e075bd1dd9eea7c8a.js`, ~443 KiB), su mapa de depuración `bundle.<contenthash>.js.map` (~1.5 MB) y `dist/index.html` (~3.62 KiB) generado por `HtmlWebpackPlugin`.
2. **Dependencias instaladas (`client-js/node_modules/`)**: Generado por `npm install` leyendo `package.json` + `package-lock.json`; descarga las librerías (`ice`, `webpack`, loaders, plugins y sus dependencias transitivas) verificando sus hashes SHA-512 y aplicando el script `postinstall`.
3. **Orquestador de desarrollo (`scripts/dev.js`)**: Script Node.js escrito manualmente (362 líneas) que realiza validaciones de entorno (`java`, `npm`, `ICE_HOME`/`slice2java`), verifica que los puertos `10000`, `10002` y `3000` estén libres, instala `node_modules` si falta, aplica la compatibilidad Node 18 a `webpack-dev-server/lib/Server.js`, levanta `./gradlew runServer`, espera a que abra el puerto `10002`, levanta `npm start` en `client-js/`, espera al puerto `3000` y muestra las URLs locales y de red LAN.

### Explicación Técnica y Sencilla de las Clases Auto-generadas
- **Técnica**: En sistemas distribuidos heterogéneos (Java en el backend + JavaScript en el navegador), escribir manualmente código de serialización binaria en ambos lenguajes es propenso a desajustes de tipos o de orden de bytes. El compilador IDL (`slice2java` / `slice2js`) parte de una **única fuente de verdad** (`BookingService.ice`) y garantiza compatibilidad binaria exacta extremo a extremo en tipos, firmas y excepciones.
- **Sencilla (Analogía)**:
  > Imagina que el servidor habla español (Java) y el navegador habla inglés (JavaScript). En vez de que cada programador traduzca a mano cada mensaje, escriben **un único diccionario oficial** (`BookingService.ice`). Luego pasan ese diccionario por dos traductores automáticos (`slice2java` y `slice2js`): uno imprime las 18 fichas técnicas en Java y el otro imprime la ficha en JavaScript. Así los dos hablan exactamente el mismo idioma y nunca se confunden con los nombres o datos.

---

## 7. Control de Concurrencia (`synchronized(lock)`)

### Ficha de Identificación
- **¿Dónde está?**: [BookingServiceImpl.java](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/codigo_base/server/src/main/java/co/icesi/booking/server/BookingServiceImpl.java#L32-L485):
  - Constante de bloqueo: línea 32 (`public static final long DEFAULT_LOCK_DURATION_SECONDS = 90;`).
  - Monitor único privado: línea 35 (`private final Object lock = new Object();`).
  - Bloques `synchronized (lock)` en el constructor y en los **10 métodos públicos** (11 secciones críticas en total).
- **¿Para qué sirve?**: Prevenir condiciones de carrera (*race conditions*), garantizar exclusión mutua y asegurar visibilidad entre hilos (*happens-before*) cuando el `ThreadPool` de ZeroC Ice (10–100 hilos concurrentes configurados en `BookingServerApp.java`) atiende múltiples clientes intentando consultar, bloquear, liberar o confirmar las mismas sillas al mismo tiempo.
- **¿De dónde viene?**: Diseñado e implementado en el commit `b6b429e` (`fix(server): protect seat state with a single monitor`) como corrección formal al código inicial del servidor (`53e81b5`).
- **¿Cómo se genera / implementa?**: Envolviendo toda lectura o escritura de los recursos compartidos (`seatsMap`, `bookingsList`, `eventInfo` y los atributos mutables de cada objeto `Seat`) dentro de `synchronized (lock)`, ejecutando `releaseExpiredLocks()` al inicio de las operaciones de inventario, realizando validación completa antes de mutar en `confirmBooking` y retornando **copias defensivas** antes de liberar el monitor.

### Tabla Completa de Métodos Protegidos por `synchronized (lock)` en `BookingServiceImpl.java`

| # | Bloque / Método | Líneas exactas | Qué hace dentro de `synchronized (lock)` |
|---|---|---|---|
| 1 | Constructor `BookingServiceImpl()` | 44–57 (lock 54–56) | Llama `initSeats()` creando las 90 sillas iniciales y calculando contadores bajo el monitor. |
| 2 | `getEventInfo(Current)` | 223–230 | Ejecuta `releaseExpiredLocks()`, `updateEventCounters()` y retorna `copyEventInfo()` (copia defensiva). |
| 3 | `getAllSeats(Current)` | 234–245 | Ejecuta `releaseExpiredLocks()`, clona cada silla (`copySeat`), ordena por fila y número, y retorna `Seat[]`. |
| 4 | `getSeatsByZone(SeatZone, Current)` | 249–261 | Ejecuta `releaseExpiredLocks()`, filtra por zona, clona (`copySeat`), ordena y retorna `Seat[]`. |
| 5 | `getSeat(String, Current)` | 265–275 | Ejecuta `releaseExpiredLocks()`, busca en `seatsMap`, lanza `SeatNotFoundException` si es `null`, o retorna `copySeat(seat)`. |
| 6 | `lockSeat(String, String, Current)` | 279–324 | **Crítico**: purga expirados, renueva si es el mismo `clientId`, valida `AVAILABLE`, simula 25 ms I/O (`Thread.sleep(25)` **dentro** del lock), marca `LOCKED` por 90 s y retorna `LockResult`. |
| 7 | `releaseSeat(String, String, Current)` | 328–347 | Purga expirados; si la silla está `LOCKED` por ese `clientId`, la vuelve a `AVAILABLE` y retorna `true`; de lo contrario `false`. |
| 8 | `confirmBooking(...)` | 351–441 (lock 365–440) | **Atómico "todo-o-nada"**: valida entradas fuera del lock; dentro del lock valida duplicados, existencia, estado `LOCKED`, vigencia y dueño de TODAS las sillas antes de mutar ninguna a `BOOKED`, genera `RES-XXXXXX` y guarda copia en `bookingsList`. |
| 9 | `getMyLockedSeats(String, Current)` | 445–459 | Ejecuta `releaseExpiredLocks()` y retorna copias defensivas (`copySeat`) de las sillas `LOCKED` vigentes de ese `clientId`. |
| 10 | `getMyBookings(String, Current)` | 463–476 | Filtra `bookingsList` por `clientId` y retorna copias defensivas (`copyBookingRecord`, clonando `seatIds`). |
| 11 | `resetSeats(Current)` | 480–485 | Ejecuta `initSeats()` dejando todas las sillas libres y borrando el historial (usado en pruebas). |

> **Precisión sobre "11 métodos":** la lista original habla de **11 métodos públicos**; en el código real hay **10 métodos públicos de la interfaz `BookingService`** (`getEventInfo`, `getAllSeats`, `getSeatsByZone`, `getSeat`, `lockSeat`, `releaseSeat`, `confirmBooking`, `getMyLockedSeats`, `getMyBookings`, `resetSeats`) **más el constructor** `BookingServiceImpl()`, que también toma el monitor. Eso da **11 secciones críticas** protegidas por el mismo `lock`.

### Decisiones Técnicas Críticas del Modelo de Concurrencia

1. **¿Por qué un monitor único (`private final Object lock`) y no un cerrojo por silla ni `synchronized(this)`?**
   - **Cero deadlocks en compras multi-silla**: En `confirmBooking` un usuario puede comprar varias sillas juntas (ej. `["A-1", "A-2"]`). Si hubiera un lock por silla, dos hilos adquiriendo `A-1 → A-2` y `A-2 → A-1` simultáneamente caerían en un **deadlock (bloqueo mutuo)**. Un monitor único elimina por completo el riesgo de espera circular.
   - **Encapsulamiento frente a `synchronized(this)`**: Usar `private final Object lock` impide que código externo que tenga referencia a la instancia del servant adquiera el mismo monitor y provoque bloqueos inesperados.
   - **Rendimiento suficiente**: Con 90 sillas en RAM, cada operación tarda microsegundos (excepto el `Thread.sleep(25)` intencional de simulación en `lockSeat`).
2. **¿Por qué no basta `ConcurrentHashMap`?**
   - `ConcurrentHashMap` solo hace seguros los accesos estructurales al mapa (`get`, `put`), pero **no** protege los múltiples campos mutables internos de cada `Seat` (`state`, `lockedByClientId`, `lockTimestamp`), ni hace atómica una secuencia compuesta `leer estado → validar vigencia → escribir estado` ni transacciones sobre múltiples sillas.
3. **Copias defensivas (`copySeat`, `copyEventInfo`, `copyBookingRecord`)**:
   - ZeroC Ice serializa los objetos de respuesta hacia la red **después** de que el método Java retorna y libera el monitor `lock`. Si se devolviera la referencia original dentro de `seatsMap` o `bookingsList`, otro hilo podría entrar al monitor y modificar los campos de la silla mientras Ice aún los está serializando, generando corrupción de datos o `ConcurrentModificationException`.
4. **Expiración perezosa en milisegundos (sin hilos extra)**:
   - No hay `Timer` ni hilos en segundo plano consumiendo CPU por cada silla. Al entrar a las operaciones sincronizadas, `releaseExpiredLocks()` evalúa `now - seat.lockTimestamp >= seat.lockDurationSeconds * 1000L` (línea 111) en milisegundos exactos (garantizando 90,000 s exactos). En `confirmBooking` no se llama a `releaseExpiredLocks()` antes del bucle, sino que se verifica `isLockExpired(seat)` directamente (línea 391) para poder lanzar explícitamente **`LockExpiredException`** al usuario cuyo bloqueo venció.

### Explicación Sencilla (Analogía de la Vida Real)
> - **El monitor `synchronized(lock)` = La Taquilla con Un Solo Cuaderno y Puerta con Cerrojo**: Aunque lleguen 10 compradores corriendo al mismo tiempo, solo uno puede entrar por la puerta y abrir el cuaderno maestro. Si la silla `A-1` está libre, anota su nombre y la hora, cierra el cuaderno y sale. Recién ahí entra el segundo, ve que la silla ya tiene dueño y se le responde *"ya está ocupada"*.
> - **¿Por qué un solo cerrojo y no uno por silla? (Analogía de los cubiertos en un restaurante)**: Si hubiera dos cucharas (un candado para `A-1` y otro para `A-2`), Juan podría agarrar la de `A-1` esperando la de `A-2`, mientras María agarra la de `A-2` esperando la de `A-1`; ambos se quedarían congelados para siempre (**Deadlock**). Con un solo cuarto para todo el inventario, entras, anotas tus dos sillas y sales en un instante sin trabarte jamás.
> - **Expiración perezosa de 90s = Tiquete de Parqueadero**: El parqueadero no contrata a un vigilante con cronómetro detrás de cada carro; solo anota la hora de entrada (`lockTimestamp`) en el tiquete. Cuando alguien vuelve o intenta pasar, el sistema resta `hora_actual - hora_entrada`: si pasaron 90 segundos, el cupo vuelve a quedar libre.
> - **Copias defensivas = Dar una Fotocopia**: Si alguien te pide ver el mapa oficial, no le prestas el cuaderno original donde sigues escribiendo; le entregas una fotocopia (`clone()`) para que nadie manche ni altere el original mientras la respuesta viaja por internet.

> **Ampliación:** la comparación completa con otras estrategias de concurrencia (`ReentrantLock`, `ReadWriteLock`/`StampedLock`, cerrojos por silla, `Semaphore`, CAS/`AtomicReference`, `ConcurrentHashMap.compute`, estado inmutable, transacciones de base de datos, *actor model*, locks distribuidos, STM, etc.), sus ventajas, riesgos y la razón concreta de cada descarte está en el **Anexo D (sección 18)**.

---

## 8. Error de Concurrencia: Qué Pasaba Sin `synchronized` y Cómo Se Corrigió

### Ficha de Identificación
- **¿Dónde está?**: Historial real observable en el commit inicial `53e81b5` frente a la corrección en `b6b429e` y `1c14fb0`, sobre [BookingServiceImpl.java](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/codigo_base/server/src/main/java/co/icesi/booking/server/BookingServiceImpl.java#L279-L441) y probado en [BookingClientApp.java](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/codigo_base/client/src/main/java/co/icesi/booking/client/BookingClientApp.java#L261-L330) y [BookingServiceImplConcurrencyTest.java](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/codigo_base/server/src/test/java/co/icesi/booking/server/BookingServiceImplConcurrencyTest.java).
- **¿Qué sucedía SIN `synchronized(lock)`?**: Vulnerabilidad clásica de **condición de carrera (*check-then-act*)**: múltiples hilos leían simultáneamente que la silla estaba `AVAILABLE` y varios terminaban bloqueándola a la vez, produciendo *double-booking* e inconsistencia de inventario.
- **¿De dónde viene?**: Bug de diseño del código base inicial (`53e81b5`) dejado explícitamente como misión de corrección de concurrencia del proyecto (con la simulación `Thread.sleep(25)` marcada como `// Simulación de latencia de red / I/O en base de datos (No remover).`).

### Análisis Técnico Comparativo: Código Inicial (`53e81b5`) vs. Código Corregido (`b6b429e` / Actual)

En el commit inicial `53e81b5`, `BookingServiceImpl.java` presentaba **5 fallas críticas de concurrencia e integridad**:

1. **Condición de carrera (*check-then-act*) en `lockSeat`**:
   ```java
   // CÓDIGO INICIAL VULNERABLE (commit 53e81b5, sin synchronized):
   if (seat.state != SeatState.AVAILABLE) { ... } // Hilo A y Hilo B ven AVAILABLE al mismo tiempo!
   Thread.sleep(25);                              // Ventana amplia de carrera (25 ms)
   seat.state = SeatState.LOCKED;                 // Ambos escriben LOCKED y ambos retornan success=true!
   seat.lockedByClientId = clientId;              // El último hilo sobrescribe el dueño del primero!
   ```
   **Consecuencia**: Al ejecutar `./gradlew runClient --args="--test-concurrency"` (10 hilos compitiendo por `A-1`), sin el monitor `synchronized (lock)`, hasta los **10 hilos creían ganar el bloqueo** (`[VULNERABILIDAD CONFIRMADA]: ¡CONDICIÓN DE CARRERA DETECTADA!`), mientras que el servidor quedaba con un único `lockedByClientId` sobrescrito. Luego, al confirmar compra, los clientes perdían o chocaban entre sí.

2. **Compra de sillas no bloqueadas (`AVAILABLE`) e IDs duplicados en `confirmBooking`**:
   En `53e81b5`, el bucle de `confirmBooking` verificaba `if (seat.state == SeatState.BOOKED)` e `if (seat.state == SeatState.LOCKED)`, pero **no rechazaba `seat.state == SeatState.AVAILABLE`** ni IDs repetidos como `["A-2", "A-2"]` (cobraba doble por la misma silla y vendía sillas sin bloqueo previo). Ahora valida `uniqueSeatIds.add(seatId)` y exige estrictamente `seat.state == SeatState.LOCKED` vigente del `clientId`.

3. **Lecturas sucias y `ConcurrentModificationException` durante serialización**:
   Sin `synchronized` ni copias defensivas (`copySeat`, `copyEventInfo`, `copyBookingRecord`), un hilo leyendo `getAllSeats()` o `getEventInfo()` mientras otro ejecutaba `resetSeats()` o `lockSeat()` podía observar inventario a medio modificar o sufrir excepciones de concurrencia durante la serialización de Ice.

4. **Truncamiento en el cálculo de expiración**:
   El código inicial calculaba `(System.currentTimeMillis() - seat.lockTimestamp) / 1000L > seat.lockDurationSeconds`, haciendo que 90 s duraran ~91 s por división entera y uso de `>` en lugar de `>=`. Hoy compara en milisegundos exactos: `now - seat.lockTimestamp >= seat.lockDurationSeconds * 1000L`.

5. **Validación débil de correo y código de reserva**:
   Antes solo validaba `customerEmail.contains("@")` y usaba 8 caracteres del UUID (`substring(0, 8)`). En el código actual (`1c14fb0`) usa regex `^[^\s@]+@[^\s@]+\.[^\s@]+$` y genera exactamente 6 caracteres `RES-XXXXXX` garantizando unicidad contra `bookingsList`.

### Resultados Verificados al Ejecutar las Pruebas Reales

1. **Prueba de estrés distribuida sobre TCP** (`BookingServerApp` + `BookingClientApp --test-concurrency` con 10 hilos sobre `A-1`):
   ```text
   --- RESULTADOS DE LA PRUEBA CONCURRENTE ---
   Peticiones que creyeron ganar el bloqueo : 1
   Peticiones correctamente rechazadas     : 9
    [SIN CONDICIÓN DE CARRERA]: Solo 1 hilo obtuvo el bloqueo. Servidor seguro.
   ```
2. **Suite automatizada JUnit** (`BookingServiceImplConcurrencyTest` — **10 pruebas, 0 fallos, 0 saltadas**):
   - `onlyOneThreadLocksTheSameSeat`: 10 hilos sobre `A-1` → exactamente 1 éxito y 9 `SeatNotAvailableException`.
   - `onlyTheLockOwnerCanConfirmTheBooking`: dueño vs intruso sobre `B-1` → solo el dueño compra; intruso recibe `BookingException`.
   - `confirmBookingRejectsAnAvailableSeat`: rechaza silla `AVAILABLE` con `InvalidBookingException`.
   - `confirmBookingRejectsDuplicateSeatIds`: rechaza `["A-2", "A-2"]` sin mutar la silla (sigue `LOCKED`).
   - `confirmBookingRejectsAnInvalidEmail`: rechaza `"ana@icesi"` con `InvalidBookingException`.
   - `bookingCodeUsesSixCharactersAndIsUnique`: valida formato `^RES-[A-Z0-9]{6}$` y unicidad.
   - `readingSeatsWhileResettingDoesNotThrowConcurrentModification`: 1.000 lecturas concurrentes con 100 `resetSeats()` sin errores.
   - `getAllSeatsReturnsDefensiveCopies`, `getEventInfoReturnsADefensiveCopy`, `getMyBookingsReturnsDefensiveCopies`: verifican que mutar la respuesta recibida no altera el estado interno del servidor.

> **Precisión sobre la frase "10 sillas bloqueadas":** el bug sin `synchronized` no bloquea 10 sillas distintas. Lo que ocurre es que **hasta 10 hilos creen ganar simultáneamente el bloqueo de la misma silla `A-1`**; el último en escribir sobrescribe el `lockedByClientId` y varios clientes quedan con un bloqueo "fantasma". La prueba real ejecutada en este repositorio confirma el comportamiento correcto con el monitor: **1 ganador y 9 rechazos**.

### Explicación Sencilla (Analogía de la Vida Real)
> Imagina que queda **1 solo boleto** en el mostrador y dos personas llegan corriendo al mismo instante.
> - **SIN `synchronized`**: No hay turno. Los dos ven el boleto disponible al mismo tiempo, estiran la mano, anotan su nombre uno encima del otro mientras el vendedor se demora 25 milisegundos buscando el sello (`Thread.sleep(25)`), y ambos se van felices creyendo que el asiento es suyo. Al momento de pagar o entrar al concierto, ¡hay sobreventa y caos!
> - **CON `synchronized(lock)`**: Se pone una baranda donde solo entra una persona a la vez. La primera toma el boleto y lo bloquea; cuando la segunda pasa un instante después, ve el letrero *"ocupado"* y se le informa limpiamente antes de cobrarle nada.

---

## 9. Polling (Mecanismo de Sincronización) vs. Callbacks / Server-Push

### Ficha de Identificación
- **¿Dónde está?**: [client-js/src/controller.js](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/client-js/src/controller.js#L18-L171) (líneas 18–19, 25, 113–147, 168–170).
- **¿Qué es / Para qué sirve?**: Mecanismo de consulta periódica (*pulling*) ejecutado por el navegador cada **1,5 segundos** (`POLL_INTERVAL = 1500` ms) para sincronizar el estado local (`state.event`, `state.seats`, `state.locked`, `state.bookings`) con el servidor Java, combinado con un bucle local cada **500 ms** (`TIMER_INTERVAL = 500` ms) para actualizar visualmente el temporizador regresivo de 90 s sin tráfico de red adicional.
- **¿De dónde viene?**: Decisión arquitectónica del proyecto (documentada en [README.md](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/README.md#L320-L324) y [docs/03-diagramas-frontend-js.md](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/docs/03-diagramas-frontend-js.md#L100-L141)).
- **¿Cómo se genera / funciona?**:
  ```javascript
  const POLL_INTERVAL = 1500;
  const TIMER_INTERVAL = 500;

  export function start() {
      initConnection({ onRetry: retryConnection });
      initCart({ onCheckout: openCheckout, onRelease: releaseSeat, onReleaseAll: releaseAll });
      initCheckout({ refresh });

      renderAll();
      refresh();
      setInterval(refresh, POLL_INTERVAL);
      setInterval(renderTimer, TIMER_INTERVAL);
  }
  ```
  Dentro de `refresh()`:
  1. Verifica la guardia `if (isRefreshing) return;` para evitar solapar peticiones si la red está lenta.
  2. Ejecuta en paralelo `Promise.all([api.getEventInfo(), api.getAllSeats(), api.getMyLockedSeats(state.clientId), api.getMyBookings(state.clientId)])`.
  3. Compara `prevLockedIds` vs `currentLockedIds`: si alguna silla retenida desapareció del servidor y no se está mostrando un comprobante recién emitido (`!isShowingReceipt()`), dispara un `toast` de advertencia: *"El bloqueo de la silla X expiró"*.
  4. Actualiza `state`, marca `state.connection = "online"` y llama `renderAll()`.
  5. Si falla la comunicación, marca `state.connection = "offline"`, llama `api.resetConnection()` (destruye el `Communicator` Ice para reintentar limpio) y muestra el panel de reconexión.

### ¿Por Qué Polling y No Callbacks / WebSocket Push?

| Criterio | Polling cada 1.5 s (Usado) | Callbacks / Server-Push |
| :--- | :--- | :--- |
| **Estado en el servidor** | **Stateless de conexiones**: el servidor Java no mantiene listas de clientes suscritos ni maneja cierres abruptos de pestañas. | **Stateful**: el servidor debe registrar proxies/callbacks de cada cliente y limpiar clientes desconectados. |
| **Recuperación tras cortes de red** | **Autocuración inmediata**: si hay un microcorte de 3 segundos, el siguiente `refresh()` trae la foto completa y real del inventario. | Si se pierde un evento push durante un microcorte, la UI queda desincronizada hasta implementar resincronización manual. |
| **Adecuación al lock de 90 s** | Natural: con un margen de 90 segundos, refrescar cada 1.5 s es suficientemente reactivo sin saturar la red; el reloj de `500 ms` da fluidez visual. | Complejidad innecesaria para 90 asientos y requisito `RNF-2` (Vanilla JS simple sin frameworks ni buses complejos). |
| **Escalabilidad de pestañas** | Cada pestaña maneja su propio `clientId` en `sessionStorage` de forma independiente. | Requiere gestionar múltiples suscripciones activas por pestaña y callbacks bidireccionales en Ice (Glacier2/BiDir). |

### Explicación Técnica
Aunque ZeroC Ice sobre WebSocket permite conexiones bidireccionales, utilizar **polling** desacopla completamente al servidor del ciclo de vida de las pestañas del navegador. El servidor `BookingServiceImpl` solo responde peticiones RPC puntuales y purga pasivamente los bloqueos vencidos en cada llamada; no necesita hilos planificadores ni listas de observadores. En paralelo, el intervalo independiente de `500 ms` para `renderTimer()` calcula `msLeft = expireAt - Date.now()` en memoria local del navegador, logrando transiciones suaves de `01:30 → 00:10` (activando la clase `.timer--urgent` cuando `msLeft <= 10000`) sin hacer peticiones extra al servidor.

### Explicación Sencilla (Analogía de la Vida Real)
> **Polling** es como **mirar el tablero de vuelos en el aeropuerto o revisar tu buzón de correos**:
> - En vez de contratar a un empleado del aeropuerto que tenga que perseguirte por todas las tiendas cada vez que cambia una puerta (Server-Push), tú miras la pantalla cada 1.5 segundos para ver la foto actualizada del tablero.
> - Si vas al baño o pierdes señal un momento (corte de red), no pasa nada: apenas vuelves a mirar la pantalla, ves exactamente qué sillas están ocupadas y cuáles libres. Y para saber cuánto te falta para abordar (el reloj de 90 s), miras tu propio reloj de pulsera cada medio segundo (`500 ms`).

---

## 10. Content Hash (`[contenthash]`) y Funcionamiento del Bundle

### Ficha de Identificación
- **¿Dónde está?**: [client-js/webpack.config.js](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/client-js/webpack.config.js#L8-L13) (línea 10: `filename: "bundle.[contenthash].js"`) y en los artefactos generados dentro de `client-js/dist/` (verificados al ejecutar `npm run build`: `bundle.520e075bd1dd9eea7c8a.js`, `bundle.520e075bd1dd9eea7c8a.js.map` y `index.html`).
- **¿Qué es / Para qué sirve?**: Un **bundle** es el archivo único final donde Webpack empaca todo el código JS, librerías (`ice`) y estilos CSS de la aplicación para el navegador. El **`[contenthash]`** es una huella digital alfanumérica (20 caracteres hexadecimales calculados a partir del contenido final del bundle) que resuelve el problema de **cache-busting**: permite que el navegador guarde en caché el archivo indefinidamente cuando no hay cambios, pero lo descargue de inmediato si cambia aunque sea un solo carácter en el código.
- **¿De dónde viene?**: Configuración estándar de optimización en producción de Webpack 5 combinada con `HtmlWebpackPlugin`.
- **¿Cómo se genera?**:
  1. Se ejecuta `npm run build` (`webpack --mode production`) en `client-js/`.
  2. `clean: true` vacía `client-js/dist/` para que no queden bundles viejos acumulados.
  3. Webpack recorre desde `./src/index.js` todos los imports JS, `generated/BookingService.js`, `node_modules/ice` (112+ módulos) y los 8 archivos `.css` procesados por `css-loader` + `style-loader`.
  4. En modo producción minifica el código resultante (Terser integrado en Webpack 5).
  5. Calcula un hash determinista del contenido final ya compilado (`[contenthash]`), produciendo por ejemplo:
     - `dist/bundle.520e075bd1dd9eea7c8a.js` (443 KiB reales observados)
     - `dist/bundle.520e075bd1dd9eea7c8a.js.map` (source map)
     - `dist/index.html` (3.62 KiB), donde `HtmlWebpackPlugin` inyecta automáticamente:
       `<script defer src=/bundle.520e075bd1dd9eea7c8a.js></script>`

### ¿Para qué sirve el Bundle en este Proyecto?
- **Menos peticiones HTTP**: Sin bundler, el navegador tendría que hacer más de 120 peticiones separadas (todos los módulos propios más más de 112 módulos internos de `node_modules/ice/src/Ice/*.js`, `IceGrid`, `Glacier2`, `IceStorm`, y los 8 CSS). Con Webpack todo viaja en **1 solo archivo JS** de ~443 KiB.
- **Compatibilidad de módulos**: Convierte tanto ES Modules (`import`/`export` en `src/`) como módulos CommonJS (`exports.BookingApp` en `BookingService.js` y `ice`) en código ejecutable por el navegador sin librerías externas.
- **Tree-shaking y minificación**: Elimina código muerto, espacios y comentarios en `npm run build`, reduciendo peso y tiempo de carga.

### Explicación Técnica
A diferencia de un hash por fecha o de build (`[fullhash]`), **`[contenthash]`** depende exclusivamente de los bytes finales de ese archivo específico. Si se recompila el proyecto sin cambiar el código fuente, el hash (`520e075bd1dd9eea7c8a`) permanece idéntico y el caché del navegador/CDN sigue siendo válido. Si un desarrollador cambia un texto o una línea en `controller.js` o `main.css` y ejecuta `npm run build`, el hash cambia por completo (efecto avalancha del hashing), `HtmlWebpackPlugin` actualiza el `<script src="...">` en `dist/index.html` y todos los usuarios obtienen la versión nueva sin tener que pulsar `Ctrl+F5`.

### Explicación Sencilla (Analogía de la Vida Real)
> Imagina un supermercado que vende frascos de salsa con un **código de barras mágico en la etiqueta**. Si la receta no cambia, la etiqueta mantiene el mismo código (`bundle.520e075bd1dd9eea7c8a.js`), así que tu despensa (el caché del navegador) dice *"ya tengo este mismo frasco, no necesito ir a comprarlo otra vez"*. Pero si el cocinero cambia aunque sea una pizca de sal en la receta, el código de barras cambia automáticamente a uno nuevo (`bundle.e9f1a2b3...js`), y el navegador ve la etiqueta distinta y descarga el frasco actualizado de inmediato.

> **Ampliación:** qué significa exactamente empaquetar, cómo se construyó el bundle paso a paso en este proyecto, qué archivos entran y cuáles no, cómo se diferencia el modo desarrollo del de producción y por qué se eligió Webpack frente a Vite, Rollup, Parcel, esbuild o no usar *bundler* se desarrolla en el **Anexo C (sección 17)**.

---

## 11. Webpack en Profundidad

### Ficha de Identificación
- **¿Dónde está?**: [client-js/webpack.config.js](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/client-js/webpack.config.js) (43 líneas) y [client-js/package.json](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/client-js/package.json).
- **¿Qué es / Para qué sirve?**: Empaquetador de módulos (*module bundler*) versión **Webpack `5.112.2`** encargado de resolver dependencias JavaScript y CSS del frontend, adaptar la librería `ice` al entorno navegador, servir la app en desarrollo con recarga en caliente (`webpack-dev-server` `6.1.0` en puerto `3000`) y compilar la versión optimizada de producción en `dist/`.
- **¿De dónde viene?**: Requisito técnico `RNF-3` del proyecto (`Tooling y Empaquetado Profesional con Webpack`), configurado en `client-js/`.
- **¿Cómo se genera / configura?**: Configuración declarativa en `client-js/webpack.config.js`:

```javascript
const path = require("path");
const HtmlWebpackPlugin = require("html-webpack-plugin");

module.exports = {
    target: "web",
    entry: "./src/index.js",
    output: {
        path: path.resolve(__dirname, "dist"),
        filename: "bundle.[contenthash].js",
        publicPath: "/",
        clean: true
    },
    module: {
        rules: [
            {
                test: /\.css$/i,
                use: ["style-loader", "css-loader"]
            }
        ]
    },
    plugins: [
        new HtmlWebpackPlugin({ template: "./src/index.html" })
    ],
    resolve: {
        fallback: {
            net: false,
            fs: false
        }
    },
    devServer: {
        port: 3000,
        host: "0.0.0.0",
        hot: true,
        open: false,
        allowedHosts: "all"
    },
    devtool: "source-map",
    performance: { hints: false }
};
```

### Explicación Técnica de Cada Bloque de `webpack.config.js`

1. **`target: "web"` y `resolve.fallback: { net: false, fs: false }`**:
   - La librería `ice` (`3.7.100`) es isomórfica (sirve tanto para Node.js como para navegadores). En sus archivos internos importa `net` y `fs` para soportar TCP o lectura de certificados en Node.js.
   - Como el navegador no tiene `net` ni `fs`, sin `fallback: { net: false, fs: false }` Webpack fallaría con errores de compilación. Al ponerlos en `false`, Webpack los ignora limpiamente (`fs (ignored) 15 bytes`, `net (ignored) 15 bytes` en la salida real del build) y deja activa la rama `WebSocket` del navegador.
2. **Loaders (`module.rules`) — Solo CSS**:
   - Cada componente importa su propia hoja CSS (ej. `import "../styles/cart.css";` en `cart.js`).
   - Webpack evalúa los loaders **de derecha a izquierda**: primero `css-loader` (`7.1.5`) interpreta el archivo `.css` y resuelve `@import`/`url()`, luego `style-loader` (`4.0.0`) genera código JS que inyecta etiquetas `<style>` dentro del `<head>` en el navegador.
   - *Aclaración importante*: **no** existe loader de Babel ni loader `.ice` dentro de `webpack.config.js`. El archivo `BookingService.ice` se compila previamente por fuera mediante `npm run slice` (`scripts/gen-slice.js`), generando `src/generated/BookingService.js`, el cual Webpack empaqueta como un módulo JS normal.
3. **Plugins (`HtmlWebpackPlugin`)**:
   - Toma `./src/index.html` como plantilla y produce `dist/index.html` agregando automáticamente la etiqueta `<script defer src=/bundle.[contenthash].js></script>`, evitando mantener rutas de scripts con hash a mano.
4. **Servidor de desarrollo (`devServer`)**:
   - Escucha en `0.0.0.0:3000` (permite acceso desde otra máquina/VM en la red local), habilita `hot: true` (HMR para actualizar estilos/módulos sin perder estado innecesariamente) y `allowedHosts: "all"` para acceso por IP remota.
5. **Source Maps (`devtool: "source-map"`)**:
   - Genera `bundle.[contenthash].js.map` para poder depurar en DevTools del navegador viendo los archivos originales en `src/` con sus líneas reales incluso en producción.

### Explicación Sencilla (Analogía de la Vida Real)
> Webpack es como una **empresa profesional de mudanza**:
> En lugar de mandar 130 cajas sueltas en 130 viajes por separado (cada archivo JS de `src/`, las librerías de `ice` y los 8 archivos CSS), Webpack entra por la puerta principal (`./src/index.js`), sigue el inventario de qué caja depende de cuál (`import`/`require`), deja fuera lo que no cabe en el destino (`net: false`, `fs: false`), dobla y compacta todo (`css-loader`, minificación), lo mete en un solo camión optimizado (`bundle.[contenthash].js`), y le deja al cliente el mapa exacto para abrirlo (`index.html` + `.map`).

---

## 12. Build y Etapas de Desarrollo

### Ficha de Identificación
- **¿Dónde está?**:
  - Orquestación y validaciones: [scripts/dev.js](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/scripts/dev.js)
  - Scripts frontend: [client-js/package.json](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/client-js/package.json)
  - Configuración backend Gradle: [codigo_base/build.gradle](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/codigo_base/build.gradle)
  - Especificación y fases académicas: [Proyecto_Reserva_Boletas_Ice_Webpack.tex](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/Proyecto_Reserva_Boletas_Ice_Webpack.tex#L297-L398)
- **¿Para qué sirve?**: Estructurar de principio a fin el proceso de ingeniería del sistema (desde la definición del contrato y arquitectura hasta la compilación, pruebas concurrentes y despliegue) y automatizar su ejecución reproducible.
- **¿De dónde viene?**: De la guía metodológica del curso (`Proyecto_Reserva_Boletas_Ice_Webpack.pdf`) y del flujo real de commits del repositorio.
- **¿Cómo se genera / ejecuta?**: A través de Gradle (`./gradlew`), npm (`npm start`, `npm run build`, `npm run slice`) y Node (`node scripts/dev.js`).

### 12.1 Las 5 Etapas de Ingeniería del Proyecto

1. **Etapa 1 — Requerimientos y Diseño**:
   - Levantamiento de los 7 Requerimientos Funcionales (`RF-1` a `RF-7`) y 4 No Funcionales (`RNF-1` a `RNF-4`) en el documento oficial (`Proyecto_Reserva_Boletas_Ice_Webpack.pdf`).
   - Definición del contrato neutro Slice (`BookingService.ice`) con tipos, enums, excepciones y 10 métodos RPC.
   - Wireframe (`mockup_componentes.png`) y diagramas de arquitectura/secuencia en `docs/01..04`.
2. **Etapa 2 — Implementación (Backend Java + 2 Fases de Frontend)**:
   - **Backend (`codigo_base/`)**: `BookingServerApp` (doble transporte TCP/WS + ThreadPool) y `BookingServiceImpl` (inventario de 90 sillas, bloqueo 90 s, monitor `synchronized(lock)`).
   - **Fase 1 Frontend (Estructura y Bundling)**: creación de `client-js/`, `package.json`, `webpack.config.js`, `npm start` en puerto `3000`, arquitectura modular Vanilla JS con 7 componentes en `components/`, `seatMap.js` y 8 hojas CSS en `styles/`.
   - **Fase 2 Frontend (Integración RPC y E2E)**: `gen-slice.js` (`BookingService.js`), `iceClient.js` sobre WebSocket `10002`, `controller.js` con polling `1.5s`, temporizador reactivo `500ms` y modal de checkout atómico.
3. **Etapa 3 — Testing y Verificación de Concurrencia**:
   - **Pruebas unitarias JUnit** (`./gradlew test` en `codigo_base/`): ejecuta `BookingServiceImplConcurrencyTest` (10 casos: carrera de 10 hilos, dueño vs intruso, silla `AVAILABLE`, duplicados, email inválido, código `RES-XXXXXX`, lecturas simultáneas con `resetSeats` y copias defensivas). **Resultado verificado: 10/10 pruebas aprobadas**.
   - **Prueba de estrés TCP en vivo** (`./gradlew runClient --args="--test-concurrency"`): dispara 10 hilos concurrentes contra `A-1` sobre el servidor real en ejecución. **Resultado verificado: 1 ganador y 9 rechazados**.
   - **Pruebas E2E multi-pestaña**: gracias a `sessionStorage`, abrir varias pestañas en `http://localhost:3000` permite simular múltiples compradores compitiendo en tiempo real.
4. **Etapa 4 — Build y Despliegue**:
   - **Desarrollo unificado (`node scripts/dev.js`)**: verifica `java`, `npm`, `ICE_HOME`/`slice2java` y puertos `10000`, `10002`, `3000` libres; instala `node_modules` si falta; levanta `./gradlew runServer` y espera el puerto `10002`; levanta `npm start` y espera el puerto `3000`; imprime `http://localhost:3000`, IP LAN y `ws://IP:10002`.
   - **Build de producción frontend (`cd client-js && npm run build`)**: genera `dist/bundle.520e075bd1dd9eea7c8a.js` (443 KiB), `.map` e `index.html`.
   - **Ejecución multi-máquina / VM**: el servidor escucha en `0.0.0.0` (puertos `3000` y `10002`), soportando `?host=IP-BACKEND` si frontend y backend corren en hosts distintos.
5. **Etapa 5 — Documentación y Entrega**:
   - `README.md` completo (345 líneas), diagramas Mermaid y guía oral en `docs/01..05`, `explicacion/guia_tecnica.md`, screencast en `video/IMG_1736.MOV` e historial con *Conventional Commits*.

### Comandos Clave Verificados

| Propósito | Directorio | Comando |
| :--- | :--- | :--- |
| Levantar todo (Backend + Frontend) | Raíz | `node scripts/dev.js` |
| Levantar solo Servidor Java | `codigo_base/` | `./gradlew runServer` |
| Ejecutar Pruebas JUnit (10 tests) | `codigo_base/` | `./gradlew test` |
| Cliente Java CLI interactivo | `codigo_base/` | `./gradlew runClient` |
| Prueba estrés concurrencia (10 hilos) | `codigo_base/` | `./gradlew runClient --args="--test-concurrency"` |
| Compilar contrato Slice → Java (18 archivos) | `codigo_base/` | `./gradlew :common:compileSlice` |
| Compilar contrato Slice → JS | `client-js/` | `npm run slice` |
| Levantar Frontend dev (puerto 3000) | `client-js/` | `npm start` |
| Generar Bundle producción (`dist/`) | `client-js/` | `npm run build` |

### Explicación Sencilla (Analogía de la Vida Real)
> Son las **5 etapas de construir un edificio o montar un gran concierto**:
> 1. **Planos y reglas** (Requerimientos, contrato Slice y diagramas).
> 2. **Construcción** (programar el servidor Java y las pantallas web).
> 3. **Pruebas de resistencia** (simular 10 personas entrando por la misma puerta a la vez para comprobar que no se cae ni vende doble).
> 4. **Empaquetado e inauguración** (`npm run build` y `node scripts/dev.js` para abrir las puertas al público).
> 5. **Manual de operación** (`README.md`, diagramas y esta guía para explicar cómo funciona cada tuerca).

---

## 13. Resumen Maestro para Sustentación (Todos los Conceptos)

Tabla de referencia rápida para responder con precisión técnica y analogías cotidianas durante la defensa oral (`Fs = 1.0`):

| Concepto | Ubicación Técnica Exacta | Explicación Técnica Corta | Explicación Sencilla (Analogía) |
| :--- | :--- | :--- | :--- |
| **Estructura General** | Raíz `/home/mejia/Documentos/Boletas_parcial_3_A00410557/` | Sistema distribuido cliente-servidor RPC (Java 17 + ZeroC Ice 3.7 y Vanilla JS + Webpack 5) para 90 sillas en 3 zonas. | Taquilla de conciertos donde un computador central vende 90 boletas a muchos navegadores sin vender dos veces la misma silla. |
| **WebSocket** | `BookingServerApp.java:50-54`, `iceClient.js:7,25`, `webpack.config.js:27-30` | ZeroC Ice encapsula tramas binarias en `ws://host:10002` porque los navegadores prohíben sockets TCP crudos. | El navegador tiene prohibido entrar por la puerta principal (TCP), así que Ice usa un túnel seguro (WebSocket) para hablar con Java. |
| **Doble Transporte** | `BookingServerApp.java:52` (`default -p 10000:ws -h 0.0.0.0 -p 10002`) | Un único `ObjectAdapter` atiende TCP (`10000`) para apps Java/CLI y WS (`10002`) para navegadores sobre el mismo servant. | El edificio tiene carretera normal para camiones Java (TCP 10000) y túnel para carros Web (WS 10002), llegando a la misma taquilla. |
| **Arquitectura Servidor-Cliente** | `BookingServerApp.java`, `BookingServiceImpl.java`, `iceClient.js`, `controller.js`, `state.js` | `iceClient.js` crea proxy `BookingServicePrx` por WS; Ice despacha en `ThreadPool` (10–100 hilos) hacia `BookingServiceImpl`. *(No existe `webconfig.server.js`)*. | El proxy es un mesero que lleva el pedido desde tu mesa (navegador) hasta el chef (Java) y te trae la respuesta tipada. |
| **Archivos JSON** | `client-js/package.json` (23 líneas) y `client-js/package-lock.json` (4.530 líneas) | `package.json` declara scripts y librerías (`ice`, Webpack 5); `package-lock.json` fija versiones exactas y hashes SHA-512. | `package.json` es la lista de cumpleaños; `package-lock.json` es la foto con sellos y números de serie de cada caja entregada. |
| **Clases Auto-generadas** | `BookingService.ice` → 18 `.java` en `common/build/generated-src/BookingApp/` y `client-js/src/generated/BookingService.js` | `slice2java` y `slice2js` (`npm run slice`) generan stubs, proxies, structs, enums y excepciones desde un contrato único. | Un diccionario maestro traducido automáticamente a Java y a JavaScript para que ambos hablen exactamente el mismo idioma binario. |
| **Concurrencia (`synchronized`)** | `BookingServiceImpl.java:35` (`private final Object lock`) en 11 bloques | Monitor único que serializa lectura/escritura, aplica expiración pasiva, copias defensivas y compra atómica "todo-o-nada". | Taquilla con un solo cuaderno maestro y puerta con cerrojo: solo pasa una persona a la vez; evita el *deadlock* de usar varios candados. |
| **Error de Concurrencia** | `BookingServiceImpl.java` (`lockSeat` 279–324, `confirmBooking` 351–441; vs commit `53e81b5`) | Sin `synchronized`, el *check-then-act* + `Thread.sleep(25)` causaba doble bloqueo. Con lock: **1 ganador y 9 rechazos** en `--test-concurrency` y **10/10 JUnit OK**. | Sin fila, dos personas agarran el último boleto al mismo segundo y hay sobreventa; con fila (`synchronized`), gana el primero y al segundo se le avisa. |
| **Duración Lock (90s)** | `BookingServiceImpl.java:32,109-130`, `timer.js:23-41` | Expiración perezosa en milisegundos (`now - lockTimestamp >= 90 * 1000L`) evaluada dentro del monitor, sin hilos extra. | Tiquete de parqueadero: se anota la hora de entrada y al consultar se resta contra la hora actual; si pasaron 90 s, se libera la silla. |
| **Polling** | `controller.js:18-19,113-147,169-170` (`1500 ms` + reloj `500 ms`) | Consulta periódica *stateless* con autocuración tras cortes de red y guardia `isRefreshing`, sin callbacks complejos. | Mirar el tablero de vuelos cada 1.5 s: si se corta la vista un segundo, apenas miras de nuevo tienes la foto real completa. |
| **Webpack y Bundle** | `client-js/webpack.config.js`, `client-js/dist/bundle.520e075bd1dd9eea7c8a.js` | Empaqueta `src/index.js`, CSS (`style-loader` + `css-loader`) e `ice` (`fallback` `net`/`fs: false`) en 1 bundle minificado + `index.html`. | Camión de mudanza que comprime y junta más de 120 archivos sueltos en 1 solo viaje rápido hacia el navegador. |
| **Content Hash** | `webpack.config.js:10` (`bundle.[contenthash].js`) | Huella digital del contenido compilado; cambia solo si cambia el código, forzando actualización inmediata del caché del navegador. | Código de barras en una etiqueta: si cambia un ingrediente de la receta, cambia el código y el navegador descarga la nueva versión. |
| **Build y Etapas** | `scripts/dev.js`, `package.json`, `build.gradle`, `Proyecto_Reserva_Boletas_Ice_Webpack.tex` | 5 etapas: Requerimientos/Diseño, Implementación (Java + 2 fases JS), Testing (JUnit + estrés), Despliegue (`dev.js` / `npm run build`), Documentación. | Las 5 fases de una obra: planos, construcción, pruebas de resistencia, apertura de puertas y entrega del manual. |
| **Aislamiento de Sesión** | `client-js/src/state.js:7-14` (`sessionStorage`) | Genera `WEB-XXXXXXX` por pestaña (`sessionStorage`) en vez de `localStorage` compartido, permitiendo simular clientes compitiendo en un mismo PC. | Cada pestaña del navegador recibe su propia manilla de comprador independiente para competir en vivo en una sola pantalla. |
| **Comunicación Cliente-Servidor / ZeroC Ice** | `BookingService.ice`; `BookingServerApp.java:41-75`; `iceClient.js:19-29`; `src/generated/BookingService.js` | Middleware RPC tipado: el proxy hace *marshaling* binario, viaja por WebSocket (`10002`) o TCP (`10000`), el `ObjectAdapter` despacha en un hilo del `ThreadPool` y el servant responde con structs o excepciones tipadas. | El mesero (proxy) traduce tu pedido a un idioma binario común, lo lleva por el túnel correcto hasta la cocina (servant) y te devuelve el plato o la queja exacta; no hay JSON ni HTTP REST de por medio. |
| **Empaquetado (Bundling)** | `client-js/webpack.config.js`; `client-js/package.json`; `client-js/dist/` | Webpack 5 recorre el grafo desde `src/index.js`, adapta `ice` al navegador (`net`/`fs: false`), procesa CSS y genera `bundle.[contenthash].js` + `index.html` minificados. | Empresa de mudanza que recoge más de 130 cajas sueltas (módulos, `ice`, CSS), las organiza, las comprime y las entrega en un solo camión con etiqueta única. |
| **Alternativas de Concurrencia** | `BookingServiceImpl.java:32-35,223-485`; comparación conceptual del Anexo D | Se evaluaron cerrojos por silla, `ReentrantLock`, `ReadWriteLock`, CAS, `ConcurrentHashMap.compute`, base de datos, *actor model* y locks distribuidos; se eligió un monitor único por corrección, simplicidad y ausencia de *deadlocks* en compras multi-silla. | Un solo cuaderno con un solo cerrojo evita que dos personas agarren cucharas en orden inverso y se queden trabadas; para 90 sillas es más que suficiente. |

---

## 14. Apéndice A: Lista Completa de Solicitudes de Explicación (Cobertura 1 a 1)

> Este apéndice responde, en el mismo orden de la lista original, cada uno de los 13 bloques solicitados. Para no repetir tablas completas, se indica la ubicación exacta y se resume la explicación técnica y la analogía; el desarrollo extenso está en las secciones 1–13. Al final se incluyen las **precisiones verificadas contra el código real** (por ejemplo: 18 archivos Java generados en lugar de 17, la cadena real del proxy WebSocket y la diferencia entre "11 métodos" y "constructor + 10 métodos"). Los tres temas ampliados solicitados después de la lista original (comunicación cliente-servidor/ZeroC Ice, empaquetado y alternativas de concurrencia) se desarrollan con la misma estructura en los **Anexos B, C y D (secciones 16–18)**.

### 14.1 Estructura General del Proyecto

- **¿Dónde está?**: `/home/mejia/Documentos/Boletas_parcial_3_A00410557/` (raíz del repositorio). La guía está en `explicacion/guia_tecnica.md`; la documentación principal, en `README.md`.
- **¿Qué es / para qué sirve?**: Sistema distribuido de reserva de boletas para el evento **Icesi Live Arena** (`EVT-2026-LIVE`, “Concierto Icesi Live Rock & Pop 2026”, Auditorio Manuelita, 2026-11-28 20:00). Tiene **90 sillas** en **3 zonas**: VIP (`A`–`B`, 20 sillas, $120.000 COP), Platea (`C`–`E`, 30 sillas, $75.000 COP) y General (`F`–`I`, 40 sillas, $45.000 COP). Su propósito es permitir compras concurrentes sin sobreventa, usando bloqueos temporales de **90 segundos** antes de confirmar la compra.
- **¿De dónde viene?**: Proyecto final de **Computación en Internet I** de la **Universidad Icesi** (período 2026-2), desarrollado por **Sebastián Mejía Trujillo (`A00410557`)** a partir del enunciado `Proyecto_Reserva_Boletas_Ice_Webpack.pdf`/`.tex` y del wireframe `mockup_componentes.png`.
- **¿Cómo se genera?**: El enunciado PDF/LaTeX define requisitos y rúbrica; el backend se estructura como proyecto multi-módulo **Gradle** (`codigo_base/common`, `server`, `client`) con **Java 17** y **ZeroC Ice 3.7**; el frontend se inicializa con **npm** en `client-js/` usando **JavaScript vanilla ES6+** y **Webpack 5**; `scripts/dev.js` orquesta ambos mundos.
- **Explicación técnica**: Arquitectura cliente-servidor con **RPC tipado** sobre ZeroC Ice. El backend Java publica el servant `BookingService` en un `ObjectAdapter` con doble transporte (TCP `10000` para clientes Java y WebSocket `10002` para navegadores). El estado de las 90 sillas vive en memoria RAM y está protegido por un monitor único (`synchronized(lock)`). El frontend es una SPA sin frameworks, con módulos ES6 desacoplados y empaquetada por Webpack 5.
- **Explicación sencilla**: Es una **taquilla digital de concierto**: un computador central (servidor Java) guarda el mapa oficial de las 90 sillas en un cuaderno maestro; muchas personas entran desde sus navegadores (JavaScript) al mismo tiempo. Si dos hacen clic en la misma silla al mismo segundo, solo una la aparta por 90 segundos para pagar y la otra recibe aviso inmediato, evitando vender dos veces el mismo asiento.

### 14.2 Estructura de Directorios

- **¿Dónde está?**: Raíz del repositorio; documentada también en `README.md` (sección de estructura) y en la sección 2 de esta guía.
- **¿Qué incluye?**: `codigo_base/` (backend Java/Gradle), `client-js/` (frontend/Webpack), `scripts/` (lanzador `dev.js`), `docs/` (diagramas Mermaid y guía oral), `explicacion/` (esta guía), `README.md`, el PDF/LaTeX del proyecto, mockups, logo y `video/IMG_1736.MOV`.
- **¿Para qué sirve?**: Separar responsabilidades para que el contrato compartido, el servidor, el cliente de consola, la interfaz web, las herramientas y la documentación evolucionen sin acoplarse ni romperse entre sí.
- **¿De dónde viene?**: Del código base inicial del curso (`codigo_base/`) y de las fases posteriores del proyecto (`client-js/`, `scripts/`, `docs/`, `explicacion/`).
- **¿Cómo se genera?**: Directorios creados con `mkdir`; proyecto Gradle multi-módulo (`settings.gradle` con `include 'common', 'server', 'client'`); frontend inicializado con `npm init`; stubs y bundles generados en `codigo_base/common/build/generated-src/` y `client-js/dist/`.
- **Explicación técnica**: En Java, `server` y `client` dependen solo de `common` (`implementation project(':common')`), por lo que comparten los tipos generados desde `BookingService.ice`. En JavaScript, `index.js` arranca `controller.js`; este orquesta `seatMap.js` y los 7 componentes de `components/`, mientras todos leen `state.js` sin importar nunca al controlador (grafo acíclico). `scripts/dev.js` abstrae el arranque multiplataforma.
- **Explicación sencilla**: Es como una casa con habitaciones especializadas: la cocina es el servidor (`codigo_base/server/`), el libro de recetas común está en el pasillo (`codigo_base/common/`), la sala de invitados es el frontend (`client-js/`), la caja de herramientas está en el cuarto útil (`scripts/`) y los planos de la casa están en `docs/`. Así cada cosa está donde debe estar.

### 14.3 Configuración WebSocket (Doble Transporte TCP + WS)

- **¿Dónde está?**: La cadena de endpoints y el `ObjectAdapter` están en `BookingServerApp.java` (líneas 50–54). El proxy del navegador está en `client-js/src/iceClient.js` (líneas 7 y 13–29). La compatibilidad de Webpack está en `client-js/webpack.config.js` (líneas 6 y 25–31). El servant `BookingServiceImpl.java` **no abre sockets**: solo implementa la lógica que Ice publica.
- **¿Qué es / para qué sirve?**: Es la configuración que permite que ZeroC Ice encapsule sus mensajes binarios dentro de **WebSocket** (`ws://host:10002`) para que los navegadores puedan invocar RPC directamente contra el servidor Java, sin un backend HTTP/Node intermedio.
- **¿De dónde viene?**: Decisión de arquitectura del proyecto (requisito `RNF-4`) para que el navegador hable directamente con el `ObjectAdapter` de Java. No es una limitación de CORS: los navegadores simplemente **no exponen una API de sockets TCP crudos** a JavaScript.
- **¿Cómo se genera / configura?**: En el servidor se crea un único adaptador con `String endpoint = "default -p 10000:ws -h 0.0.0.0 -p 10002"`; `default` atiende TCP para clientes Java y `ws` atiende WebSocket para navegadores. En el cliente, `iceClient.js` ejecuta `Ice.initialize()`, crea el proxy con `stringToProxy("BookingService:ws -h <host> -p 10002")` y valida el tipo con `BookingServicePrx.checkedCast(proxy)`. En Webpack, `target: "web"` y `fallback: { net: false, fs: false }` desactivan las ramas de Node.js del paquete `ice` para que use `window.WebSocket`.
- **Explicación técnica**: Ice implementa un transporte `ws` que envuelve las tramas del protocolo Ice en frames WebSocket. Ambos transportes (`default` y `ws`) apuntan al **mismo servant** registrado con identidad `"BookingService"` en `"BookingServerAdapter"`, por lo que una reserva hecha desde la consola Java y una hecha desde el navegador comparten exactamente el mismo inventario y el mismo `synchronized(lock)`. El `ThreadPool` del servidor se configura con 10 hilos iniciales y 100 máximos.
- **Explicación sencilla**: El servidor es un edificio con **puerta principal (TCP 10000)** para las aplicaciones Java y un **túnel autorizado (WebSocket 10002)** para los navegadores. Chrome o Firefox tienen un guardia que prohíbe abrir conexiones TCP crudas, así que Ice mete los paquetes en un tren que viaja por el túnel. Al llegar, ambos caminos conducen a la misma taquilla (`BookingServiceImpl`), y el vendedor atiende igual a quien llegó por la puerta principal que a quien llegó por el túnel.

### 14.4 Arquitectura del Servidor-Cliente

- **¿Dónde está?**: `BookingServerApp.java` (bootstrap y red), `BookingServiceImpl.java` (lógica y estado), `BookingService.ice` (contrato), `client-js/src/iceClient.js` (proxy RPC), `client-js/src/controller.js` (orquestador) y `client-js/src/state.js` (estado). **No existe `webconfig.server.js`** en el proyecto.
- **¿Qué es / para qué sirve?**: Define el flujo completo mediante el cual el navegador (o el cliente CLI Java) consulta el evento, bloquea sillas, libera bloqueos y confirma reservas contra el servidor Java, manteniendo la interfaz desacoplada de la red.
- **¿De dónde viene?**: Diseño en capas documentado en `docs/01-diagrama-sistema-completo.md`, `docs/02-diagramas-backend-java.md`, `docs/03-diagramas-frontend-js.md` y `docs/04-diagramas-flujo-y-secuencia.md`.
- **¿Cómo se genera el flujo?**:
  1. `BookingServerApp` crea `InitializationData`, configura `Ice.MessageSizeMax = "4096"`, `Ice.ThreadPool.Server.Size = "10"` y `SizeMax = "100"`, abre el adaptador dual, instancia `BookingServiceImpl`, lo registra como `"BookingService"` y llama `activate()` + `waitForShutdown()`.
  2. `index.js` importa los CSS globales y llama `start()` de `controller.js`; el controlador inicializa callbacks, dispara `refresh()` y arranca `setInterval(refresh, 1500)` y `setInterval(renderTimer, 500)`.
  3. `iceClient.js` inicializa el `Communicator`, crea el proxy `"BookingService:ws -h <host> -p 10002"` y hace `checkedCast`.
  4. Un hilo del `ThreadPool` de Ice recibe la llamada, entra a `synchronized(lock)`, purga bloqueos vencidos, ejecuta la lógica, genera copias defensivas y responde por el mismo túnel.
  5. `controller.js` guarda el resultado en `state` y ejecuta `renderAll()`, que redibuja los componentes desacoplados.
- **Explicación técnica**: El proxy generado (`BookingServicePrx`) actúa como representante local del objeto remoto: hace **marshaling** de argumentos (`seatId`, `clientId`, `StringSeq`) en el cliente, los transporta por WebSocket o TCP, el esqueleto hace **unmarshaling** en Java, invoca `BookingServiceImpl` en un hilo del pool y devuelve estructuras tipadas o excepciones remotas (`SeatNotAvailableException`, `LockExpiredException`, `InvalidBookingException`). Esto elimina la necesidad de endpoints REST, parseo manual de JSON y códigos HTTP.
- **Explicación sencilla**: Es un **restaurante de lujo**: tú (navegador) estás en la mesa y no entras a la cocina; la cocina es el servidor Java con el inventario real; el **proxy** (`iceClient.js` + `BookingService.js`) es el mesero que anota tu pedido en un código estándar (Slice), cruza el pasillo (WebSocket 10002), se lo entrega al chef, espera la respuesta y vuelve a tu mesa con el resultado.

### 14.5 Archivos JSON (`package.json` y `package-lock.json`)

- **¿Dónde están?**: `client-js/package.json` (23 líneas) y `client-js/package-lock.json` (4.530 líneas, `lockfileVersion: 3`). Son los dos únicos JSON del código fuente del repositorio (sin contar `node_modules/`).
- **¿Para qué sirven?**: `package.json` es el manifiesto humano: declara nombre, scripts (`start`, `build`, `slice`, `postinstall`), dependencia de ejecución `ice: 3.7.100` y `devDependencies` de Webpack/loaders/plugins. `package-lock.json` fija el árbol exacto de dependencias directas y transitivas con versión, URL del tarball y hash de integridad `sha512-...`.
- **¿De dónde vienen?**: `package.json` se creó manualmente al inicializar `client-js/` y se actualizó para compatibilidad con Node.js 18; `package-lock.json` lo genera automáticamente `npm install` al resolver el árbol de dependencias.
- **¿Cómo se generan?**: `package.json` se edita a mano o con `npm init` / `npm install --save[-dev]`; `package-lock.json` se crea y actualiza solo con `npm install`/`npm ci`, verificando hashes contra `registry.npmjs.org`. El script `postinstall` parchea `webpack-dev-server` para que la sintaxis `import ... with { type: "json" }` funcione en Node.js 18.
- **Explicación técnica**: `package.json` define el grafo de dependencias de primer nivel y los comandos del proyecto. `package-lock.json` garantiza **reproducibilidad determinista**: dos personas o un servidor CI que ejecuten `npm ci` obtienen exactamente las mismas versiones y binarios verificados criptográficamente, evitando el clásico “en mi computador sí funciona”. En Java, el equivalente conceptual es `codigo_base/build.gradle` + `settings.gradle`.
- **Explicación sencilla**: `package.json` es la **lista de regalos de cumpleaños**: dice exactamente qué librerías quieres y qué instrucciones seguir. `package-lock.json` es la **foto sellada de cada caja que llegó**, con número de serie, peso y sello de seguridad (`SHA-512`), para que tu compañero reciba exactamente las mismas piezas y no versiones distintas o dañadas.

### 14.6 Control de Concurrencia (`synchronized(lock)`)

- **¿Dónde está?**: `BookingServiceImpl.java` línea 32 (`DEFAULT_LOCK_DURATION_SECONDS = 90`) y línea 35 (`private final Object lock = new Object();`). El monitor se usa en el constructor y en los **10 métodos públicos** de la interfaz, es decir, **11 secciones críticas**.
- **¿Qué es / para qué sirve?**: Es un monitor único de Java que garantiza **exclusión mutua** y visibilidad entre hilos cuando el `ThreadPool` de Ice atiende varias peticiones concurrentes. Evita que dos clientes lean “disponible” al mismo tiempo y ambos bloqueen o compren la misma silla.
- **¿De dónde viene?**: Se implementó en el commit `b6b429e` (`fix(server): protect seat state with a single monitor`) como corrección al código inicial `53e81b5`, que no tenía sincronización.
- **¿Cómo se genera / implementa?**: Toda lectura o escritura de `seatsMap`, `bookingsList`, `eventInfo` y de los campos mutables de cada `Seat` se envuelve en `synchronized(lock)`. Al inicio de las operaciones de inventario se ejecuta `releaseExpiredLocks()`. En `confirmBooking` se valida **todo** antes de mutar **nada** (todo-o-nada) y se devuelven **copias defensivas** (`copySeat`, `copyEventInfo`, `copyBookingRecord`) antes de liberar el monitor.
- **Explicación técnica**: Un solo monitor evita **deadlocks** en compras multi-silla: si hubiera un lock por silla, dos hilos podrían adquirir `A-1 → A-2` y `A-2 → A-1` y quedar bloqueados mutuamente. Usar `private final Object lock` en vez de `synchronized(this)` impide que código externo con referencia al servant adquiera el mismo monitor. `ConcurrentHashMap` no basta porque no protege los campos internos de `Seat` ni hace atómica la secuencia “leer estado → validar vigencia → escribir estado”. La expiración es perezosa: no hay hilos extra; `releaseExpiredLocks()` compara `now - lockTimestamp >= lockDurationSeconds * 1000L` en milisegundos exactos.
- **Explicación sencilla**: Es una **taquilla con un solo cuaderno maestro y una puerta con cerrojo**: aunque lleguen 10 compradores corriendo, solo uno entra, abre el cuaderno, anota su silla y sale; luego entra el siguiente y ve si quedó libre. Usar un solo cerrojo evita el problema de dos personas que agarran dos cucharas distintas y se quedan esperando para siempre (deadlock). La expiración de 90 s es como un **tiquete de parqueadero**: se anota la hora de entrada y al consultar se resta contra la hora actual. Las copias defensivas son **fotocopias**: no se presta el cuaderno original mientras se sigue escribiendo.

### 14.7 Error de Concurrencia: Qué Pasaba Sin `synchronized`

- **¿Dónde está?**: `BookingServiceImpl.java` (`lockSeat` 279–324 y `confirmBooking` 351–441), comparado con el commit inicial `53e81b5` y probado en `BookingClientApp.java` (`--test-concurrency`) y `BookingServiceImplConcurrencyTest.java`.
- **¿Qué sucedía SIN `synchronized(lock)`?**: Ocurría una **condición de carrera *check-then-act***: varios hilos leían `seat.state == AVAILABLE`, el `Thread.sleep(25)` ampliaba la ventana de carrera y todos escribían `LOCKED`; el último sobrescribía `lockedByClientId`. Varios clientes creían haber ganado la misma silla y luego `confirmBooking` producía estados inconsistentes o *double-booking*.
- **¿Qué se observa con la corrección?**: En la prueba de estrés real (`./gradlew runClient --args="--test-concurrency"`), **1 hilo gana y 9 son rechazados** con `SeatNotAvailableException`. La suite JUnit ejecuta **10 pruebas, 0 fallos**: carrera de 10 hilos, dueño vs intruso, silla `AVAILABLE`, IDs duplicados, email inválido, código `RES-XXXXXX`, lecturas concurrentes con `resetSeats` y copias defensivas.
- **¿Por qué se hizo?**: Era el riesgo crítico del proyecto: vender dos veces la misma silla. El test de concurrencia se incluyó para demostrar empíricamente la diferencia entre el código vulnerable y el corregido.
- **Explicación técnica**: Sin el monitor, la secuencia no es atómica: dos hilos pueden validar `AVAILABLE` antes de que ninguno escriba `LOCKED`. El `Thread.sleep(25)` dentro de `lockSeat` es una **simulación didáctica de latencia de E/S** (no se debe quitar) que hace evidente la ventana de carrera. Con `synchronized(lock)`, el segundo hilo espera a que el primero libere el monitor y encuentra la silla ya bloqueada. Además, `confirmBooking` rechaza sillas `AVAILABLE`, IDs duplicados, correos inválidos y bloqueos vencidos o de otro cliente.
- **Explicación sencilla**: Queda **un solo boleto** y dos personas llegan al mismo instante. **Sin control**, ambas ven el boleto, estiran la mano mientras el vendedor se demora 25 ms buscando el sello y ambas se van creyendo que el asiento es suyo: sobreventa y caos. **Con `synchronized`**, hay una baranda donde solo pasa una persona; la primera toma el boleto y la segunda ve “ocupado” y recibe un aviso limpio antes de que le cobren.

### 14.8 Polling (Mecanismo de Sincronización)

- **¿Dónde está?**: `client-js/src/controller.js` (constantes en líneas 18–19; `refresh()` en 113–147; arranque de intervalos en 168–170).
- **¿Qué es / para qué sirve?**: Es una consulta periódica (*polling*) cada **1.500 ms** que sincroniza el estado local (`state.event`, `state.seats`, `state.locked`, `state.bookings`) con el servidor Java, más un reloj local cada **500 ms** para actualizar la cuenta regresiva de 90 s sin tráfico de red adicional.
- **¿De dónde viene?**: Decisión de arquitectura para un servidor **stateless** (sin suscripciones por cliente), documentada en `README.md` y `docs/03-diagramas-frontend-js.md`. El lock de 90 s hace que 1.5 s sea suficientemente reactivo.
- **¿Cómo se genera?**: `start()` registra callbacks, llama `renderAll()`, ejecuta `refresh()` y lanza `setInterval(refresh, POLL_INTERVAL)` con `POLL_INTERVAL = 1500` y `setInterval(renderTimer, TIMER_INTERVAL)` con `TIMER_INTERVAL = 500`. `refresh()` usa `Promise.all([api.getEventInfo(), api.getAllSeats(), api.getMyLockedSeats(state.clientId), api.getMyBookings(state.clientId)])`, compara los IDs retenidos para avisar si alguno expiró y, si falla la red, marca `offline`, destruye el `Communicator` y muestra el panel de reintento.
- **Explicación técnica**: El servidor no mantiene listas de callbacks ni hilos planificadores por cliente; solo responde RPC puntuales y purga bloqueos vencidos de forma pasiva. El polling se **autocura**: tras un microcorte, el siguiente `refresh()` trae la foto completa del inventario. La guardia `isRefreshing` evita peticiones solapadas. El reloj de 500 ms calcula `msLeft = expireAt - Date.now()` en el navegador y activa la clase `.timer--urgent` cuando quedan 10 s o menos.
- **Explicación sencilla**: Es como **mirar el tablero de vuelos o revisar el buzón** cada cierto tiempo: en vez de contratar a alguien que te persiga por el aeropuerto cada vez que cambia una puerta (server-push), tú miras la pantalla cada 1.5 s y ves la foto actualizada. Si pierdes señal un momento, al volver a mirar ves exactamente qué sillas están ocupadas. Para saber cuánto falta para que expire tu retención, miras tu propio reloj cada medio segundo.

### 14.9 Content Hash (`[contenthash]`)

- **¿Dónde está?**: `client-js/webpack.config.js` línea 10 (`filename: "bundle.[contenthash].js"`). Los artefactos generados están en `client-js/dist/`: `bundle.520e075bd1dd9eea7c8a.js`, su `.map` e `index.html`.
- **¿Qué es / para qué sirve?**: Es una huella digital determinista del contenido final del bundle. Resuelve el **cache-busting**: el navegador puede guardar el archivo en caché indefinidamente mientras no cambie, pero lo descarga de inmediato si cambia aunque sea un carácter.
- **¿De dónde viene?**: Configuración estándar de producción de Webpack 5 combinada con `HtmlWebpackPlugin`; se genera automáticamente en `npm run build`.
- **¿Cómo se genera?**: `npm run build` ejecuta `webpack --mode production`; `clean: true` vacía `dist/`; Webpack recorre `./src/index.js`, los módulos de `ice` y los 8 CSS; minifica con Terser; calcula el hash del contenido final y produce `dist/bundle.<hash>.js`, `dist/bundle.<hash>.js.map` y `dist/index.html` con el `<script>` inyectado. En la verificación de este repositorio el bundle de producción fue `bundle.520e075bd1dd9eea7c8a.js` (~443 KiB) e `index.html` (~3.62 KiB).
- **Explicación técnica**: `[contenthash]` depende solo de los bytes finales del archivo, no de la fecha ni del número de build. Si se recompila sin cambios, el hash se mantiene y el caché sigue válido; si cambia una línea, el hash cambia por completo (efecto avalancha) y `HtmlWebpackPlugin` actualiza la referencia en `index.html`. Es un hash determinista interno de Webpack, no necesariamente un SHA criptográfico; los hashes `sha512` sí aparecen en `package-lock.json` para verificar los tarballs de npm.
- **Explicación sencilla**: Es como un **código de barras mágico en la etiqueta de un frasco de salsa**: si la receta no cambia, la etiqueta conserva el mismo código y tu despensa (caché) dice “ya lo tengo”. Si el cocinero cambia aunque sea una pizca de sal, el código cambia y el navegador descarga el frasco actualizado de inmediato.

### 14.10 Build y Etapas de Desarrollo

- **¿Dónde está?**: `scripts/dev.js` (orquestación y validaciones), `client-js/package.json` (scripts npm), `codigo_base/build.gradle` (tareas `runServer`, `runClient`, pruebas) y `Proyecto_Reserva_Boletas_Ice_Webpack.tex` (fases académicas).
- **¿Para qué sirve?**: Estructurar el ciclo de ingeniería desde los requisitos hasta la entrega y automatizar la ejecución reproducible en desarrollo y producción.
- **¿De dónde viene?**: De la guía metodológica del curso y del flujo real de commits del repositorio.
- **¿Cómo se genera / ejecuta?**: Las **5 etapas** son: (1) Requerimientos y Diseño (PDF, contrato `.ice`, wireframe, diagramas); (2) Implementación (backend Java + dos fases de frontend: estructura/bundling y integración RPC); (3) Testing (JUnit y `--test-concurrency`); (4) Despliegue (`node scripts/dev.js`, `npm run build`, configuración de red/VM); (5) Documentación (`README.md`, `docs/`, esta guía, video y commits convencionales).
- **Explicación técnica**: `scripts/dev.js` valida Java, npm, ZeroC Ice y puertos `10000`, `10002` y `3000`; instala `node_modules` si falta; aplica el parche de compatibilidad de Node 18; levanta `./gradlew runServer`; espera el puerto `10002`; levanta `npm start`; espera el puerto `3000`; e imprime las URLs local y LAN. `npm run build` genera el bundle de producción. `./gradlew test` ejecuta la suite JUnit. `./gradlew runClient --args="--test-concurrency"` ejecuta la prueba de estrés TCP.
- **Explicación sencilla**: Son las **5 fases de montar un concierto**: primero los planos y reglas (requisitos, contrato y diagramas); luego la construcción (servidor Java y pantallas web); después las pruebas de resistencia (10 personas entrando por la misma puerta para ver si hay sobreventa); luego el empaquetado e inauguración (`npm run build` y `dev.js`); y finalmente el manual de operación (`README.md`, diagramas y esta guía).

### 14.11 Webpack

- **¿Dónde está?**: `client-js/webpack.config.js` (43 líneas) y `client-js/package.json`.
- **¿Qué es / para qué sirve?**: Es el **module bundler** Webpack `5.112.2`. Toma todos los módulos JS/CSS del frontend, resuelve el grafo de dependencias, adapta la librería `ice` al navegador, sirve la app en desarrollo con HMR en el puerto `3000` y genera el bundle optimizado de producción en `dist/`.
- **¿De dónde viene?**: Requisito `RNF-3` del proyecto (tooling y empaquetado profesional). Se instaló como `devDependency` junto con `webpack-cli` `7.3.1`, `webpack-dev-server` `6.1.0`, `html-webpack-plugin` `5.6.8`, `css-loader` `7.1.5` y `style-loader` `4.0.0`.
- **¿Cómo se genera / configura?**: `entry: "./src/index.js"`; `output` a `dist/bundle.[contenthash].js` con `clean: true`; regla CSS con `style-loader` + `css-loader`; `HtmlWebpackPlugin` con `./src/index.html`; `target: "web"` y `fallback: { net: false, fs: false }`; `devServer` en `0.0.0.0:3000` con `hot: true` y `allowedHosts: "all"`; `devtool: "source-map"`.
- **Explicación técnica**: Webpack evalúa los loaders de derecha a izquierda: `css-loader` interpreta `@import`/`url()` y `style-loader` inyecta el CSS como etiquetas `<style>` en el `<head>`. No hay loader de Babel ni de `.ice`: el contrato se compila antes con `npm run slice` (`scripts/gen-slice.js`), que genera `src/generated/BookingService.js` y Webpack lo empaqueta como un módulo JS normal. En producción aplica tree-shaking y minificación; el build verificado empaquetó 112 módulos de `node_modules/ice/src/Ice/*.js`, 8 módulos de `IceGrid`, 5 de `Glacier2`, 2 de `IceStorm` y los módulos propios en un solo bundle.
- **Explicación sencilla**: Es una **empresa de mudanza**: en vez de mandar 130 cajas sueltas en 130 viajes (cada JS, cada CSS y las librerías de Ice), Webpack entra por `index.js`, sigue el inventario de qué caja depende de cuál, deja fuera lo que no aplica en el navegador (`net` y `fs`), dobla y compacta todo y lo mete en un solo camión optimizado (`bundle.[contenthash].js`), dejando además el mapa (`index.html` y `.map`) para abrirlo.

### 14.12 Clases Auto-generadas

- **¿Dónde están?**: `codigo_base/common/build/generated-src/BookingApp/*.java` (**18 archivos Java** verificados en disco) y `client-js/src/generated/BookingService.js` (**429 líneas**).
- **¿Qué son?**: Stubs cliente, esqueletos servidor, estructuras (`Seat`, `EventInfo`, `BookingRecord`, `LockResult`, `BookingResult`), enumeraciones (`SeatZone`, `SeatState`), excepciones (`BookingException` y sus 4 hijas) y helpers de serialización (`SeatListHelper`, `BookingListHelper`, `LockResultListHelper`) generados desde el contrato Slice.
- **¿De dónde vienen?**: Del contrato único `BookingService.ice` (127 líneas). `slice2java` los genera vía el plugin Gradle `com.zeroc.gradle.ice-builder.slice` `1.5.0`; `slice2js` genera el stub JS vía `client-js/scripts/gen-slice.js` (`npm run slice`).
- **¿Para qué sirven?**: Permiten RPC tipado y compatible entre Java (TCP `10000`) y JavaScript (WebSocket `10002`) sin escribir a mano serialización binaria. Los **17 nombres solicitados** están todos presentes: `BookingService.java`, `BookingServicePrx.java`, `_BookingServicePrxI.java`, `BookingRecord.java`, `BookingResult.java`, `BookingException.java`, `InvalidBookingException.java`, `LockExpiredException.java`, `LockResult.java`, `Seat.java`, `SeatState.java`, `SeatZone.java`, `SeatNotFoundException.java`, `SeatNotAvailableException.java`, `EventInfo.java`, `BookingListHelper.java`, `SeatListHelper.java`. El archivo adicional es `LockResultListHelper.java` (helper de `sequence<LockResult> LockResultList`).
- **¿Cómo se generan?**: `./gradlew :common:compileSlice` (o `./gradlew build`) detecta `ICE_HOME`/`slice2java`, lee el `.ice` y deposita los Java en `common/build/generated-src/BookingApp/`, carpeta agregada al `sourceSet`. `npm run slice` copia el `.ice` a un directorio temporal, antepone `[["js:cjs-module"]]` sin modificar el original, ejecuta `slice2js --output-dir src/generated` y deja `BookingService.js` exportando `BookingApp`.
- **Explicación técnica**: En sistemas heterogéneos, escribir serialización binaria a mano en Java y JavaScript es propenso a desajustes de tipos y orden de bytes. El compilador IDL parte de una **única fuente de verdad** (`BookingService.ice`) y garantiza compatibilidad binaria exacta en tipos, firmas y excepciones. Los helpers de secuencia permiten enviar arreglos (`Seat[]`, `BookingRecord[]`, `LockResult[]`) por el protocolo Ice.
- **Explicación sencilla**: El servidor habla español (Java) y el navegador habla inglés (JavaScript). En vez de que cada programador traduzca a mano, escriben **un único diccionario oficial** (`BookingService.ice`) y lo pasan por dos traductores automáticos (`slice2java` y `slice2js`): uno imprime las fichas en Java y el otro en JavaScript. Así ambos hablan exactamente el mismo idioma y nunca se confunden con nombres o datos.

### 14.13 Resumen para Sustentación (Todos los Conceptos)

- **WebSocket**: Los navegadores no pueden usar TCP crudo; Ice encapsula el protocolo en `ws://host:10002`. *Analogía:* el navegador usa un túnel autorizado en vez de la carretera directa.
- **Concurrencia (`synchronized`)**: Un monitor único serializa el acceso al inventario. *Analogía:* solo una persona a la vez entra a la taquilla con el cuaderno maestro.
- **Polling**: El frontend consulta el estado cada 1.5 s (`setInterval(refresh, 1500)`) y actualiza el reloj cada 500 ms. *Analogía:* revisar el tablero de vuelos o el buzón periódicamente.
- **Build**: `npm run build` produce `dist/bundle.[contenthash].js` + `index.html`. *Analogía:* empaquetar todo en un solo camión optimizado.
- **Content Hash**: El nombre del bundle cambia si cambia el contenido, forzando la actualización del caché. *Analogía:* código de barras que cambia cuando cambia la receta.
- **Webpack**: Resuelve el grafo de módulos, aplica loaders CSS, adapta `ice` al navegador y minifica. *Analogía:* empresa de mudanza que organiza y comprime todas las cajas.
- **Doble transporte**: Java usa TCP `10000`; los navegadores usan WebSocket `10002`; ambos llegan al mismo servant. *Analogía:* puerta principal para camiones Java y túnel para carros web, con la misma taquilla al final.
- **Duración del lock**: 90 segundos; luego el bloqueo se libera automáticamente por expiración perezosa. *Analogía:* tiquete de parqueadero que vence solo al comparar la hora de entrada con la actual.
- **Aislamiento de sesión**: `clientId` en `sessionStorage` (`WEB-XXXXXXX`) por pestaña. *Analogía:* cada pestaña recibe su propia manilla de comprador para simular varios clientes en un mismo PC.

### 14.14 Precisiones Verificadas Frente a la Lista Original

1. **Endpoints**: se declaran en `BookingServerApp.java`, no en `BookingServiceImpl.java`. `BookingServiceImpl` solo implementa el servant; no abre sockets.
2. **Cadena real del endpoint**: `default -p 10000:ws -h 0.0.0.0 -p 10002` (un solo adaptador con dos transportes). No son dos adaptadores separados ni dos strings independientes.
3. **Cadena real del proxy JS**: `BookingService:ws -h <host> -p 10002`. La forma `"WS:tcp -h localhost -p 10002/BookingService"` no corresponde al código actual.
4. **Archivos Java generados**: son **18**, no 17; el adicional es `LockResultListHelper.java`. Los 17 nombres de la lista original están todos presentes.
5. **“11 métodos”**: son **10 métodos públicos + el constructor** = 11 secciones críticas. El constructor también usa `synchronized(lock)`.
6. **Bug sin `synchronized`**: no se bloquean 10 sillas distintas; hasta 10 hilos creen ganar el bloqueo de la **misma** silla `A-1`. Con la corrección: 1 ganador y 9 rechazos.
7. **Limitación del navegador**: no es CORS; es la ausencia de una API de sockets TCP crudos en JavaScript. WebSocket es el transporte permitido.
8. **`contenthash`**: es un hash determinista del contenido; el algoritmo es interno de Webpack y no necesariamente SHA. Los hashes `sha512` sí se usan en `package-lock.json` para los tarballs de npm.
9. **`Thread.sleep(25)`**: está **dentro** del bloque `synchronized` de `lockSeat` y es una simulación didáctica de latencia de E/S; no es una llamada de red real y no debe eliminarse.
10. **Node.js**: el parche `postinstall` apunta a Node.js 18; en Node.js 22 es inofensivo (no encuentra el patrón y no modifica nada). La verificación de esta revisión se hizo con Node.js 22.23.5.
11. **Bundle de producción**: con el código sin cambios, el hash observado se mantiene en `520e075bd1dd9eea7c8a` (~443 KiB). En modo desarrollo el hash es distinto (`e113ed73383166d89c00`, ~1.37 MiB) porque el contenido y la minificación cambian.
12. **`dist/` y `build/`**: son artefactos generados; no son código fuente y no deben editarse a mano.

---

## 15. Verificación de Ejecución Realizada

> **Fecha de verificación:** 2026-11-25. **Entorno:** Ubuntu Linux, OpenJDK **17.0.21.1**, Node.js **v22.23.5**, npm **10.9.9**, `slice2java` y `slice2js` en `/usr/bin` (Ice del sistema; `ICE_HOME` vacío, detectado automáticamente por Gradle y por `scripts/dev.js`). No se realizaron commits ni se movió código; esta revisión solo modificó esta guía y ejecutó los comandos de verificación.

### 15.1 Pruebas JUnit

Comando ejecutado en `codigo_base/`:

```bash
./gradlew test --rerun-tasks --console=plain
```

Resultado real: **10 pruebas PASSED, 0 fallos, 0 saltadas**, `BUILD SUCCESSFUL`:

- `readingSeatsWhileResettingDoesNotThrowConcurrentModification` — PASSED
- `onlyOneThreadLocksTheSameSeat` — PASSED
- `confirmBookingRejectsAnAvailableSeat` — PASSED
- `confirmBookingRejectsDuplicateSeatIds` — PASSED
- `getAllSeatsReturnsDefensiveCopies` — PASSED
- `confirmBookingRejectsAnInvalidEmail` — PASSED
- `getEventInfoReturnsADefensiveCopy` — PASSED
- `onlyTheLockOwnerCanConfirmTheBooking` — PASSED
- `bookingCodeUsesSixCharactersAndIsUnique` — PASSED
- `getMyBookingsReturnsDefensiveCopies` — PASSED

### 15.2 Build de Producción del Frontend

Comando ejecutado en `client-js/`:

```bash
npm run build
```

Resultado real: `webpack 5.112.2 compiled successfully` en ~32 s. Se generaron:

- `dist/bundle.520e075bd1dd9eea7c8a.js` (~443 KiB, cacheado sin cambios)
- `dist/bundle.520e075bd1dd9eea7c8a.js.map` (source map)
- `dist/index.html` (~3.62 KiB)

Salida relevante: 112 módulos de `node_modules/ice/src/Ice/*.js`, 8 de `IceGrid`, 5 de `Glacier2`, 2 de `IceStorm`, 10 módulos propios de `./src/`, y `fs (ignored) 15 bytes` + `net (ignored) 15 bytes` por el `fallback` de Webpack.

### 15.3 Servidor ZeroC Ice y Prueba de Estrés Concurrente

Se levantó el servidor con `./gradlew runServer` y se ejecutó el cliente con:

```bash
./gradlew runClient --args="--test-concurrency"
```

Salida real del servidor:

```text
[OK] Servidor ZeroC Ice activo en endpoints: default -p 10000:ws -h 0.0.0.0 -p 10002
[OK] Canal TCP (Clientes Java/Escritorio)   : localhost:10000
[OK] Canal WebSocket (Navegadores Web / JS) : ws://localhost:10002
[OK] Proxy Identity                         : BookingService
[INFO] Catálogo inicializado: Concierto Icesi Live Arena (90 asientos).
```

Salida real del cliente (10 hilos compitiendo por `A-1`):

```text
--- RESULTADOS DE LA PRUEBA CONCURRENTE ---
Peticiones que creyeron ganar el bloqueo : 1
Peticiones correctamente rechazadas     : 9
 [SIN CONDICIÓN DE CARRERA]: Solo 1 hilo obtuvo el bloqueo. Servidor seguro.
```

Conclusión: el monitor `synchronized(lock)` funciona; no se produjo *double-booking*. Los procesos se detuvieron al final y los puertos `10000`/`10002` quedaron liberados.

### 15.4 Lanzador Integral `scripts/dev.js`

Comando ejecutado desde la raíz (con `timeout` para cerrar limpiamente):

```bash
timeout -s INT 75 node scripts/dev.js
```

Resultado real:

- Detectó ZeroC Ice en `/usr`.
- Levantó el servidor Java y esperó el puerto `10002`.
- Levantó `npm start` y Webpack compiló correctamente en el puerto `3000`.
- Imprimió `Local: http://localhost:3000`, `Red: http://192.168.1.15:3000` y `Ice WS: ws://192.168.1.15:10002`.
- En modo desarrollo generó `bundle.e113ed73383166d89c00.js` (~1.37 MiB), distinto del bundle de producción por la ausencia de minificación y por el contenido del modo desarrollo.
- Al recibir `SIGINT`, cerró los procesos hijos y liberó los puertos `10000`, `10002` y `3000`.

### 15.5 Conclusión de la Verificación

Todas las afirmaciones técnicas de esta guía quedaron verificadas contra el código y la ejecución real: 90 sillas en 3 zonas, doble transporte TCP/WS, 18 archivos Java generados, 429 líneas del stub JS, 10/10 pruebas JUnit, build de producción exitoso, prueba de concurrencia con 1 ganador y 9 rechazos, y lanzador integral funcional. **No se hicieron commits ni se movió código fuente**; los artefactos generados por Gradle/npm quedaron en carpetas de build/dist.

---

## 16. Anexo B: Comunicación Cliente-Servidor y ZeroC Ice en Profundidad

### Ficha de Identificación

- **¿Dónde está?**:
  - **Contrato compartido**: [BookingService.ice](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/codigo_base/common/src/main/slice/BookingService.ice) (127 líneas; interfaz `BookingService` en líneas 98–125).
  - **Servidor**: [BookingServerApp.java](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/codigo_base/server/src/main/java/co/icesi/booking/server/BookingServerApp.java#L41-L75) (inicialización de Ice, `ObjectAdapter`, registro del servant y `waitForShutdown`) y [BookingServiceImpl.java](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/codigo_base/server/src/main/java/co/icesi/booking/server/BookingServiceImpl.java) (implementación de las 10 operaciones).
  - **Cliente web**: [iceClient.js](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/client-js/src/iceClient.js#L19-L29) (creación del `Communicator`, proxy y `checkedCast`), [generated/BookingService.js](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/client-js/src/generated/BookingService.js) (stub JS) y [controller.js](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/client-js/src/controller.js#L113-L147) (llamadas RPC y polling).
  - **Cliente Java de consola**: [BookingClientApp.java](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/codigo_base/client/src/main/java/co/icesi/booking/client/BookingClientApp.java#L45-L49) (proxy TCP `BookingService:default -h localhost -p 10000`).
  - **Generación de stubs**: [codigo_base/build.gradle](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/codigo_base/build.gradle#L24-L29) (dependencia `com.zeroc:ice:3.7.10`), [common/build.gradle](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/codigo_base/common/build.gradle#L46-L64) (plugin `com.zeroc.gradle.ice-builder.slice`) y [scripts/gen-slice.js](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/client-js/scripts/gen-slice.js) (`slice2js`).
  - **Adaptación al navegador**: [webpack.config.js](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/client-js/webpack.config.js#L25-L31) (`target: "web"`, `fallback: { net: false, fs: false }`).
- **¿Qué es / Para qué sirve?**: **ZeroC Ice** (*Internet Communications Engine*) es un *middleware* de RPC orientado a objetos. Permite que un cliente invoque operaciones de un objeto remoto como si estuvieran en su propio proceso, pero con un contrato común escrito en **Slice** (*Specification Language for Ice*). En este proyecto es el **canal de comunicación** entre el navegador (JavaScript) o el cliente de consola (Java) y el servidor Java: transporta las 10 operaciones del servicio, las estructuras (`Seat`, `EventInfo`, `BookingRecord`, `LockResult`, `BookingResult`), las enumeraciones (`SeatZone`, `SeatState`) y las excepciones tipadas (`SeatNotAvailableException`, `LockExpiredException`, `InvalidBookingException`, etc.) mediante un protocolo **binario**, sobre **TCP** (`10000`) o **WebSocket** (`10002`).
- **¿De dónde viene?**: Es una decisión de arquitectura del proyecto, alineada con el requisito de **interoperabilidad RPC multi-protocolo** del curso y con el requisito `RNF-4`: el cliente web debe hablar con el backend por WebSocket usando la librería oficial de ZeroC Ice para JavaScript, mientras que el canal TCP nativo se reserva para clientes Java y pruebas automatizadas. La versión usada es **Ice 3.7.10 en Java** (`com.zeroc:ice`) y **Ice 3.7.100 en JavaScript** (`dependencies.ice` de `package.json`).
- **¿Cómo se implementa / genera?**:
  1. Se escribe una sola vez el contrato `BookingService.ice` con módulos, enums, structs, secuencias, excepciones e interfaz.
  2. `slice2java` (vía Gradle) genera las clases Java (`BookingService`, `BookingServicePrx`, `_BookingServicePrxI`, structs, enums, excepciones y helpers) en `codigo_base/common/build/generated-src/BookingApp/`.
  3. `slice2js` (vía `npm run slice`) genera el stub JavaScript `client-js/src/generated/BookingService.js`.
  4. El servidor inicializa un `Communicator`, crea un `ObjectAdapter` con el endpoint dual `default -p 10000:ws -h 0.0.0.0 -p 10002`, registra el servant `BookingServiceImpl` con identidad `"BookingService"` y lo activa.
  5. El cliente inicializa su `Communicator`, crea un proxy con `stringToProxy("BookingService:ws -h <host> -p 10002")` (web) o `"BookingService:default -h localhost -p 10000"` (Java), valida el tipo con `checkedCast` y comienza a invocar operaciones.
  6. Cada invocación se serializa (marshaling), viaja por el transporte, se deserializa (unmarshaling) en el servidor, se despacha a un hilo del `ThreadPool`, entra a `synchronized(lock)` cuando corresponde y retorna un valor o una excepción tipada.

### ¿Qué Es ZeroC Ice y Qué Papel Cumple Aquí?

Ice no es un servidor HTTP, no es un navegador y no es una base de datos: es una **capa de comunicación RPC** que se instala en ambos extremos (Java y JavaScript). Sus piezas principales, aplicadas a este proyecto, son:

| Concepto de Ice | Dónde aparece en el proyecto | Qué hace exactamente |
| :--- | :--- | :--- |
| **Slice** | `codigo_base/common/src/main/slice/BookingService.ice` | Lenguaje de definición de interfaz (IDL). Define una única fuente de verdad para tipos, operaciones y excepciones. |
| **Communicator** | `BookingServerApp.java:49` (`Util.initialize(args, initData)`) y `iceClient.js:22` (`Ice.initialize()`) | Fábrica central de Ice: administra conexiones, hilos, proxies, propiedades y el ciclo de vida del runtime. |
| **ObjectAdapter** | `BookingServerApp.java:54` (`createObjectAdapterWithEndpoints("BookingServerAdapter", endpoint)`) | Escucha en los endpoints, recibe peticiones, deserializa y despacha al servant correcto. |
| **Identity** | `BookingServerApp.java:16,59` (`"BookingService"`) | Nombre lógico con el que se registra y se busca el objeto remoto. No es una URL ni un nombre de clase. |
| **Servant** | `BookingServiceImpl.java` (implementa `BookingService`) | Objeto Java real que contiene la lógica de negocio y el estado de las 90 sillas. |
| **Proxy** | `BookingServicePrx` en Java y `BookingApp.BookingServicePrx` en JS | Representante local del objeto remoto. El cliente llama métodos sobre él como si fueran locales. |
| **Stub / dispatcher generado** | `BookingService.java`, `BookingServicePrx.java`, `_BookingServicePrxI.java` y `generated/BookingService.js` | Código generado que sabe leer/escribir el formato binario y enrutar la operación. |
| **ThreadPool** | `BookingServerApp.java:45-46` (`Ice.ThreadPool.Server.Size=10`, `SizeMax=100`) | Conjunto de hilos del servidor que atienden peticiones concurrentes. |
| **Transporte** | `default` (TCP `10000`) y `ws` (WebSocket `10002`) | Canales físicos por donde viajan los mensajes binarios de Ice. |
| **Excepción Slice** | `BookingException` y sus 4 subclases en `BookingService.ice:87-95` | Error tipado que viaja por la red y puede capturarse en Java o JavaScript con su campo `reason`. |

> **Idea clave:** Ice no reemplaza la lógica de negocio ni el `synchronized(lock)`; solo **transporta** las llamadas hasta `BookingServiceImpl`. La seguridad del inventario sigue estando en el monitor de Java; Ice se encarga de que la llamada llegue y la respuesta vuelva con el tipo correcto.

### Las 10 Operaciones RPC del Contrato

| # | Operación Slice | Argumentos | Retorno | Excepciones declaradas | Para qué sirve | ¿La usa el frontend web? |
|---|---|---|---|---|---|---|
| 1 | `getEventInfo()` | — | `EventInfo` | — | Nombre, fecha, lugar, precios y contadores del evento. | Sí (`iceClient.getEventInfo`) |
| 2 | `getAllSeats()` | — | `SeatList` (`Seat[]`) | — | Inventario completo de las 90 sillas, ordenado por fila y número. | Sí (`iceClient.getAllSeats`) |
| 3 | `getSeatsByZone(zone)` | `SeatZone zone` | `SeatList` | — | Sillas filtradas por zona (`ZONEVIP`, `ZONEPLATEA`, `ZONEGENERAL`). | No (existe en el contrato; el frontend usa `getAllSeats`) |
| 4 | `getSeat(seatId)` | `string seatId` | `Seat` | `SeatNotFoundException` | Consulta una silla puntual por su ID (`"A-1"`). | No (el frontend usa `getAllSeats`) |
| 5 | `lockSeat(seatId, clientId)` | `string`, `string` | `LockResult` | `SeatNotFoundException`, `SeatNotAvailableException` | Bloquea una silla durante 90 s para el cliente; renueva si ya era suya. | Sí (`iceClient.lockSeat`) |
| 6 | `releaseSeat(seatId, clientId)` | `string`, `string` | `bool` | `SeatNotFoundException` | Libera manualmente un bloqueo del mismo cliente. | Sí (`iceClient.releaseSeat`) |
| 7 | `confirmBooking(seatIds, clientId, name, email)` | `StringSeq`, `string`, `string`, `string` | `BookingResult` | `InvalidBookingException`, `BookingException` | Confirma atómicamente la compra de una o varias sillas retenidas. | Sí (`iceClient.confirmBooking`) |
| 8 | `getMyLockedSeats(clientId)` | `string clientId` | `SeatList` | — | Sillas que ese cliente tiene bloqueadas y vigentes. | Sí (`iceClient.getMyLockedSeats`) |
| 9 | `getMyBookings(clientId)` | `string clientId` | `BookingList` (`BookingRecord[]`) | — | Historial de compras confirmadas de ese cliente. | Sí (`iceClient.getMyBookings`) |
| 10 | `resetSeats()` | — | `void` | — | Reinicia inventario y borra reservas (utilidad de laboratorio/pruebas). | No (no está expuesta en `iceClient.js`; sí existe en el contrato y en el servidor) |

> **Precisión:** el frontend web usa **7 operaciones** (`getEventInfo`, `getAllSeats`, `lockSeat`, `releaseSeat`, `confirmBooking`, `getMyLockedSeats`, `getMyBookings`). `getSeatsByZone` y `getSeat` existen en el contrato y pueden invocarse desde cualquier cliente Ice; `resetSeats` lo usa el cliente Java de consola para reiniciar el catálogo en pruebas. Ninguna de las tres se envolvió en `iceClient.js`.

### Recorrido Completo de una Llamada RPC (Paso a Paso)

El siguiente recorrido usa como ejemplo `lockSeat("A-1", "WEB-ABC123")`, que es la operación más crítica del sistema:

```text
Navegador (JavaScript)
  controller.js: await api.lockSeat("A-1", state.clientId)
        │
        ▼
  iceClient.js: getService() → proxy BookingServicePrx
        │  (si es la primera llamada: Ice.initialize() + stringToProxy + checkedCast)
        ▼
  Proxy generado (BookingServicePrx)
        │  marshaling: convierte "A-1" y "WEB-ABC123" a bytes Ice
        ▼
  WebSocket ws://<host>:10002  (o TCP <host>:10000 en el cliente Java)
        │  frames binarios del protocolo Ice; el handshake inicial es HTTP Upgrade
        ▼
  BookingServerApp: ObjectAdapter "BookingServerAdapter"
        │  unmarshaling: reconstruye los argumentos Java
        ▼
  ThreadPool de Ice (10–100 hilos)
        │  toma un hilo libre y despacha la operación
        ▼
  BookingServiceImpl.lockSeat("A-1", "WEB-ABC123", current)
        │  synchronized(lock) → releaseExpiredLocks() → validar → Thread.sleep(25) → mutar
        ▼
  Respuesta LockResult(success=true, seatId="A-1", expiresAt=...)  o  excepción tipada
        │  marshaling de la respuesta en el servidor
        ▼
  WebSocket / TCP de vuelta al cliente
        │
        ▼
  Proxy del cliente: resuelve la Promise / lanza el error tipado
        │
        ▼
  controller.js: actualiza state y ejecuta renderAll(); o muestra toast de error
```

**Paso 1 — Carga inicial de la página (HTTP, puerto 3000).** El navegador entra a `http://localhost:3000`, servido por `webpack-dev-server`. Descarga `index.html` y el bundle JavaScript que contiene la aplicación, la librería `ice`, el stub generado y los CSS. Esto **no** es la comunicación RPC: es solo la entrega de archivos estáticos del frontend.

**Paso 2 — Inicialización del runtime Ice (JavaScript).** Cuando `controller.start()` ejecuta el primer `refresh()`, `iceClient.getService()` hace:
```javascript
communicator = Ice.initialize();
const proxy = communicator.stringToProxy(`BookingService:ws -h ${host} -p ${WS_PORT}`);
service = await BookingApp.BookingServicePrx.checkedCast(proxy);
```
`Ice.initialize()` crea el `Communicator`. `stringToProxy` interpreta la cadena `identidad:transporte -h host -p puerto`: identidad `BookingService`, transporte `ws`, host y puerto `10002`. `checkedCast` no solo convierte el proxy: pregunta al servidor si el objeto remoto implementa la interfaz esperada (operación `ice_isA`); si no, retorna `null`/falla.

**Paso 3 — Invocación y *marshaling*.** Al llamar `service.lockSeat("A-1", clientId)`, el proxy generado serializa los argumentos en el formato binario de Ice. En JavaScript, los `long` de Slice llegan como objetos `Ice.Long` y por eso `iceClient.js` define `toNum()` con `v.toNumber()`; los enums llegan como objetos con `.name` y por eso define `toStr()`. Esto es una consecuencia directa del mapeo de tipos Slice, no un capricho del código.

**Paso 4 — Transporte.** En el navegador, el transporte es `ws`: el handshake inicial viaja como una petición HTTP `Upgrade: websocket` al puerto `10002`; una vez aceptado (`101 Switching Protocols`), los mensajes van en **frames WebSocket binarios** que contienen el protocolo Ice. En el cliente Java de consola, el transporte es `default` (TCP crudo) al puerto `10000`. Ambos llegan al **mismo** `ObjectAdapter` y al **mismo** servant.

**Paso 5 — Recepción y *unmarshaling* en el servidor.** El `ObjectAdapter` `"BookingServerAdapter"` recibe la petición, identifica la identidad `"BookingService"`, deserializa los argumentos y busca el servant registrado. El parámetro `Current` que aparece en cada método Java (`Current current`) **no lo envía el cliente**: lo inyecta Ice con información del contexto de la invocación.

**Paso 6 — Despacho concurrente.** Ice toma un hilo del `ThreadPool` del servidor (10 hilos iniciales, hasta 100) y ejecuta `BookingServiceImpl.lockSeat(...)`. Varias peticiones pueden estar en vuelo al mismo tiempo; por eso el método entra a `synchronized (lock)` antes de tocar `seatsMap`, `Seat` o los contadores. El `ThreadPool` es la razón por la que la concurrencia es real y no teórica.

**Paso 7 — Respuesta o excepción tipada.** Si la silla está libre, el método retorna un `LockResult`; Ice lo serializa y lo envía de vuelta. Si está ocupada, lanza `SeatNotAvailableException`; Ice serializa también la excepción con su tipo y su campo `reason`, y el proxy del cliente la reconstruye como un error. En `controller.js`, el `catch` lee `err.reason` para mostrar el mensaje exacto al usuario. Si la silla no existe, viaja `SeatNotFoundException`; si la reserva es inválida, `InvalidBookingException`; si el bloqueo venció, `LockExpiredException`.

**Paso 8 — Actualización de la UI.** El resultado se guarda en `state` y `controller.js` llama `renderAll()`. En el caso del polling, `refresh()` lanza **cuatro RPC en paralelo** con `Promise.all([getEventInfo(), getAllSeats(), getMyLockedSeats(), getMyBookings()])`; Ice multiplexa las cuatro invocaciones sobre la misma conexión y correlaciona cada respuesta con su *request ID*.

### ¿Cómo Se Comunican Realmente el Navegador y el Servidor? (Puertos y Responsabilidades)

| Puerto | Protocolo | Quién lo usa | Qué transporta | Dónde se configura |
|---|---|---|---|---|
| **3000** | HTTP (servidor de desarrollo) | Navegador | `index.html`, bundle JS, CSS, recarga en caliente (HMR) | `webpack.config.js` → `devServer.port` |
| **10002** | WebSocket + protocolo Ice | Navegador (JavaScript) | RPC binario: `lockSeat`, `getAllSeats`, etc. | `BookingServerApp.java:52` (`ws -h 0.0.0.0 -p 10002`) y `iceClient.js:25` |
| **10000** | TCP + protocolo Ice | Cliente Java de consola y pruebas | RPC binario por socket nativo | `BookingServerApp.java:52` (`default -p 10000`) y `BookingClientApp.java:37` |

```text
┌──────────────────────────────┐
│ Navegador (Chrome/Firefox)   │
│ 1. GET http://host:3000 ─────┼──► Webpack dev server (HTML + bundle.js + CSS)
│ 2. WebSocket ws://host:10002 ┼──► ObjectAdapter Ice ──► BookingServiceImpl
└──────────────────────────────┘
┌──────────────────────────────┐
│ Cliente Java (consola)       │
│ TCP host:10000 ──────────────┼──► El mismo ObjectAdapter ──► El mismo servant
└──────────────────────────────┘
```

> **No hay que confundir los planos:** el puerto `3000` entrega la **aplicación web** (archivos estáticos); el puerto `10002` es el **canal de datos RPC** de Ice. El navegador primero descarga el bundle por HTTP y, ya ejecutándose, abre el WebSocket contra `10002`. El puerto `10000` es el canal TCP para clientes Java. Los tres pueden convivir en la misma máquina porque son procesos/adaptadores distintos.

### ¿Qué Ventajas Aporta Ice Frente a Otras Formas de Comunicación?

| Tecnología | Cómo se haría en este proyecto | Ventajas | Limitaciones / por qué no se usó |
| :--- | :--- | :--- | :--- |
| **ZeroC Ice (usado)** | Contrato `.ice`, stubs Java/JS, proxy, `ObjectAdapter`, transporte TCP/WS. | Tipado fuerte extremo a extremo; serialización binaria; excepciones tipadas; un solo contrato para dos lenguajes; doble transporte; `ThreadPool` integrado; sin servidor HTTP intermedio. | Requiere instalar Ice y `slice2java`/`slice2js`; menos ubicuo que REST; versiones Java/JS deben alinearse; el paquete JS es pesado; `ws://` sin TLS por defecto. |
| **REST/HTTP + JSON** | Endpoints como `POST /api/lock`, DTOs JSON, códigos HTTP, validación manual. | Muy conocido; fácil de consumir; herramientas en todos los lenguajes; funciona con cualquier navegador. | Más *boilerplate* (controladores, DTOs, parseo, validación, códigos de error); sin generación de stubs tipados; mayor sobrecarga de texto; habría que montar un servidor HTTP (Spring, Express, etc.); no cumple el requisito RPC con Ice. |
| **gRPC** | Protobuf + HTTP/2; cliente generado. | Muy eficiente; tipado; *streaming*; gran ecosistema. | El navegador no habla gRPC nativo: requiere gRPC-Web y un proxy (Envoy) para traducir; infraestructura extra; el curso exige Ice. |
| **Java RMI** | `UnicastRemoteObject` y `Registry`; solo Java. | Sencillo en Java; tipado. | No funciona en navegadores; no hay cliente JavaScript; no cumple interoperabilidad web. |
| **WebSocket puro + JSON** | Abrir `new WebSocket(...)`, inventar un sobre `{id, method, params}` y manejar respuestas/errores a mano. | El navegador lo soporta nativamente; bidireccional; sin dependencia de Ice. | Habría que reinventar el RPC: correlación de peticiones, enrutamiento, serialización, excepciones, reconexión; más código propio y más posibilidades de error. |
| **GraphQL** | Esquema y consultas sobre HTTP. | Flexible para consultas variables; buen tooling. | Pensado para grafos de datos y consultas; excesivo para 10 operaciones fijas; sigue siendo HTTP/JSON; no aporta el canal binario ni el doble transporte. |
| **SOAP/XML** | WSDL + XML sobre HTTP. | Estándar empresarial; tipado por esquema. | Muy verboso; complejo; herramientas pesadas; sin ventaja para este proyecto. |
| **CORBA** | IDL y ORB. | Ancestro conceptual de Ice; tipado. | Tecnología pesada/legacy; soporte de navegador inexistente o muy limitado. |
| **ZeroMQ / AMQP** | Colas o sockets de mensajería. | Desacoplamiento y alto rendimiento. | Son sistemas de mensajería, no RPC de objetos con IDL; no hay stubs Java/JS ni excepciones tipadas; no encajan con el modelo del curso. |
| **Thrift** | IDL + generación de código. | Similar a Ice; eficiente; varios lenguajes. | El curso exige Ice; el soporte de navegador requeriría transporte adicional; no se justifica cambiar. |

**En una frase:** Ice se eligió porque da **contrato único, stubs generados, binario eficiente, excepciones tipadas y doble transporte TCP/WebSocket** sin tener que construir un servidor HTTP ni un protocolo RPC casero; es exactamente el modelo que pide el proyecto.

### Mapeo de Tipos Slice ↔ Java ↔ JavaScript

| Tipo Slice | Java | JavaScript | Ejemplo en el proyecto |
| :--- | :--- | :--- | :--- |
| `string` | `String` | `string` | `seatId`, `clientId`, `customerName` |
| `int` | `int` | `number` | `Seat.number` |
| `long` | `long` | `Ice.Long` (se convierte con `.toNumber()`) | `lockTimestamp`, `expiresAt`, `timestamp` |
| `double` | `double` | `number` | `price`, `totalAmount` |
| `bool` | `boolean` | `boolean` | `LockResult.success` |
| `enum` | `enum` generado | objeto con `.name` | `SeatZone`, `SeatState` |
| `struct` | clase generada con campos públicos | objeto JS | `Seat`, `EventInfo`, `BookingRecord` |
| `sequence<T>` | `T[]` | `array` | `SeatList`, `StringSeq`, `BookingList` |
| `exception` | clase que extiende `BookingException` | error con `reason` | `SeatNotAvailableException` |
| `interface` | `BookingService` / `BookingServicePrx` | `BookingServicePrx` | `BookingService` |

> **Por eso `iceClient.js` normaliza:** `toNum()` convierte `Ice.Long` a `number` y `toStr()` extrae el `.name` de los enums. Sin esa normalización, la UI recibiría objetos de Ice en lugar de valores simples y los cálculos de precios, fechas o estados fallarían.

### Manejo de Errores, Reconexión e Idempotencia

- **Errores tipados**: el servidor lanza excepciones Slice; el cliente recibe un error con `reason`. `controller.js` muestra `err.reason || err.message` en un *toast*. No se depende de códigos HTTP ni de strings sueltos.
- **Reconexión**: si cualquiera de las RPC del polling falla, `refresh()` marca `state.connection = "offline"`, llama `api.resetConnection()` (destruye el `Communicator` y limpia el proxy) y muestra el panel de reintento. El botón “Reintentar” vuelve a `"connecting"` y ejecuta `refresh()`; la siguiente llamada recrea el `Communicator` y el proxy.
- **Idempotencia parcial**: `lockSeat` del mismo `clientId` sobre una silla ya bloqueada por él **renueva** el bloqueo en lugar de fallar; `releaseSeat` solo libera si el `clientId` coincide. `confirmBooking` **no** es idempotente: si la respuesta se pierde después de que el servidor confirmó, un reintento recibirá una excepción porque las sillas ya están `BOOKED`; el cliente debe refrescar y consultar `getMyBookings` para ver el comprobante. El frontend no reintenta automáticamente una confirmación.
- **Guardias del cliente**: `state.isBusy` evita dobles clics mientras una acción está en vuelo; `isRefreshing` evita solapar dos polling si la red está lenta. Son defensas de UX, no reemplazan la atomicidad del servidor.
- **Timeouts**: no se configuró un *timeout* explícito de RPC; el comportamiento depende de Ice/WebSocket y del ciclo de polling. Para producción se ajustarían propiedades de conexión y se añadiría un timeout de aplicación.

### Límites, Seguridad y Mejoras Razonables

- **Sin cifrado**: el canal es `ws://` (no `wss://`). En una red local académica es aceptable; en producción se debe usar TLS (`wss://`) y certificados válidos.
- **Sin autenticación**: el `clientId` (`WEB-...` o `CLI-...`) lo genera el propio cliente y viaja como un argumento más. El servidor **no verifica identidad**; cualquiera que conozca un `clientId` podría intentar liberar o consultar sus bloqueos. Para producción: autenticación, sesiones firmadas por el servidor, tokens y autorización por operación.
- **`resetSeats` es una operación pública del contrato**: aunque `iceClient.js` no la expone, un cliente Ice malicioso podría invocarla y borrar el inventario. En producción debe eliminarse o protegerse con autenticación/rol de administrador.
- **Límite de mensaje**: `Ice.MessageSizeMax = 4096` (KB, es decir, 4 MB) en `BookingServerApp.java:44`. Es suficiente para las respuestas de 90 sillas, pero no para cargas masivas.
- **Sin *rate limiting***: un cliente podría saturar el `ThreadPool` con llamadas. Para producción: límites por IP/cliente, *backpressure* y métricas.
- **Estado en memoria**: si el servidor se reinicia, se pierden bloqueos y reservas. La persistencia requeriría base de datos o un *event log*.
- **Mejora natural**: mover la simulación `Thread.sleep(25)` fuera del lock (o reemplazarla por una transacción real), usar `wss://`, autenticar, y separar la purga de expirados del camino de lectura para permitir lecturas concurrentes.

### Explicación Técnica

La comunicación es **RPC binario tipado**, no REST. El contrato Slice se compila en dos lenguajes y actúa como una única fuente de verdad. En el cliente, el proxy `BookingServicePrx` es un objeto local que implementa la misma interfaz que el servant remoto: al invocar un método, serializa los argumentos con el *encoding* de Ice, abre o reutiliza la conexión y envía una petición con un identificador. En el servidor, el `ObjectAdapter` escucha en los endpoints `default` (TCP) y `ws` (WebSocket), deserializa, localiza la identidad `"BookingService"` y despacha al `BookingServiceImpl` en un hilo del `ThreadPool`. El servant ejecuta la lógica bajo `synchronized(lock)`, genera copias defensivas y retorna; Ice serializa la respuesta o la excepción tipada y la envía por el mismo canal. El cliente resuelve la `Promise` (JavaScript) o recibe el valor (Java). La conexión WebSocket se mantiene viva y multiplexa varias RPC concurrentes; el polling cada 1.5 s reutiliza el mismo `Communicator` y proxy. El servidor no guarda una “sesión” por conexión: la identidad funcional del comprador es el `clientId` que viaja en cada llamada.

### Explicación Sencilla (Analogía de la Vida Real)

> Piensa en un **restaurante con cocina central y dos accesos**:
> - El **menú oficial** es `BookingService.ice`: dice exactamente qué platos se pueden pedir, qué ingredientes llevan y qué quejas existen.
> - El **mesero** es el proxy (`BookingServicePrx`): tú le hablas en tu idioma (“apártame la silla A-1”); él traduce tu pedido a un código binario estándar (marshaling), lo lleva por el pasillo y te trae la respuesta traducida de vuelta.
> - El **túnel de los navegadores** es WebSocket (`10002`); la **puerta de los clientes Java** es TCP (`10000`). Los navegadores tienen prohibido entrar por la puerta de TCP crudo, así que Ice empaca el pedido en una caja WebSocket.
> - La **cocina** es el `ObjectAdapter` + `ThreadPool` + `BookingServiceImpl`: recibe el pedido, lo desempaca, lo cocina bajo el candado `synchronized(lock)` y devuelve el plato o una queja tipada (“esa silla ya está ocupada”).
> - El **mostrador de la entrada** (puerto `3000`) no cocina: solo te entrega el menú y el local (HTML, JS, CSS). Una vez sentado, el mesero usa el túnel `10002` para llevar tus pedidos a la cocina.
> - Tu **número de mesa** es el `clientId`: viaja en cada pedido, porque el mesero no te recuerda entre pedidos; el servidor filtra “tus” sillas con ese número. No es una credencial de seguridad, solo una etiqueta de sesión.

---

## 17. Anexo C: Empaquetado (Bundling): Qué Es, Cómo Se Hizo y Para Qué Sirve

### Ficha de Identificación

- **¿Dónde está?**:
  - **Configuración**: [client-js/webpack.config.js](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/client-js/webpack.config.js) (43 líneas).
  - **Manifiesto y scripts**: [client-js/package.json](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/client-js/package.json) (23 líneas; scripts `start`, `build`, `slice`, `postinstall`; `devDependencies` de Webpack).
  - **Punto de entrada**: [client-js/src/index.js](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/client-js/src/index.js) (9 líneas: importa CSS global y llama `start()`).
  - **Plantilla HTML**: [client-js/src/index.html](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/client-js/src/index.html) (116 líneas).
  - **Salida generada**: `client-js/dist/` (`bundle.520e075bd1dd9eea7c8a.js`, `.map` e `index.html`; carpeta ignorada por `client-js/.gitignore`).
  - **Stub previo**: [client-js/scripts/gen-slice.js](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/client-js/scripts/gen-slice.js) (`npm run slice`).
  - **Orquestación**: [scripts/dev.js](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/scripts/dev.js) (levanta backend y frontend).
- **¿Qué es / Para qué sirve?**: **Empaquetar** (*bundling*) es el proceso de tomar un punto de entrada (`src/index.js`), seguir recursivamente todas sus dependencias (`import`/`require`), resolver módulos propios, de terceros (`ice`) y recursos (CSS), transformarlos cuando hace falta y emitir uno o pocos archivos estáticos optimizados que el navegador pueda descargar y ejecutar. En este proyecto lo hace **Webpack 5.112.2** y produce el *bundle* de producción en `dist/`.
- **¿De dónde viene?**: Es el requisito `RNF-3` del proyecto (**Tooling y Empaquetado Profesional con Webpack**). Se instaló como `devDependency` junto con `webpack-cli 7.3.1`, `webpack-dev-server 6.1.0`, `html-webpack-plugin 5.6.8`, `css-loader 7.1.5` y `style-loader 4.0.0`.
- **¿Cómo se hizo / genera?**:
  1. `npm install` instala las herramientas y dependencias y ejecuta `postinstall` (parche de compatibilidad con Node.js 18 en `webpack-dev-server`).
  2. `npm run slice` compila `BookingService.ice` a `src/generated/BookingService.js` con `slice2js` (esto ocurre **antes** de Webpack; no es un loader).
  3. `npm start` ejecuta `webpack serve --mode development`: compila en memoria, sirve en `0.0.0.0:3000` y habilita HMR.
  4. `npm run build` ejecuta `webpack --mode production`: resuelve el grafo, minifica, calcula el `[contenthash]` y escribe `dist/bundle.<hash>.js`, `dist/bundle.<hash>.js.map` y `dist/index.html`.
  5. `node scripts/dev.js` orquesta el servidor Java y `npm start` para el flujo completo de desarrollo.

### ¿Qué Significa Exactamente “Empaquetar”?

Empaquetar **no** es simplemente “pegar archivos”. Es construir un **grafo de módulos** y emitir un artefacto que el navegador pueda ejecutar:

1. **Entrada**: Webpack empieza en `./src/index.js`.
2. **Resolución**: para cada `import`, busca el archivo real (propio, `node_modules/ice`, `generated/BookingService.js`, CSS).
3. **Transformación**: aplica *loaders* (por ejemplo, `css-loader` y `style-loader` para CSS).
4. **Optimización**: en producción minifica, elimina código muerto cuando es posible y calcula el hash.
5. **Emisión**: escribe el bundle y el HTML final en `dist/`.

**No es lo mismo que...**

| Término | Qué es | En este proyecto |
| :--- | :--- | :--- |
| **Compilar** | Traducir un lenguaje fuente a otro (Java → bytecode; `.ice` → Java/JS). | `javac`/Gradle compilan Java; `slice2java`/`slice2js` compilan el contrato; Webpack **no** compila TypeScript ni Babel porque no se usan. |
| **Empaquetar** | Resolver el grafo de módulos y emitir uno o pocos archivos para el navegador. | Webpack genera `bundle.[contenthash].js` + `index.html`. |
| **Minificar** | Acortar nombres, quitar espacios/comentarios. | Ocurre dentro de `npm run build` (`--mode production`, Terser). |
| **Desplegar** | Publicar los artefactos en un servidor. | Copiar `dist/` a un servidor estático (Nginx, Apache, etc.) y ejecutar el backend Java. |
| **Ejecutar** | El navegador descarga y corre el bundle. | El usuario abre `http://localhost:3000`; el bundle se ejecuta y abre el WebSocket `10002`. |

> **Ojo con el backend:** Gradle también “empaqueta” el backend (compila clases, genera stubs y puede producir JARs en `codigo_base/*/build/`), pero es un proceso distinto: el bundle del frontend es para el navegador; el *build* de Gradle es para la JVM. No se mezclan.

### ¿Cómo Se Empaquetó en Este Proyecto? (Paso a Paso)

**1. Punto de entrada.** `src/index.js` es deliberadamente pequeño:
```javascript
import "./styles/main.css";
import "./styles/seat-map.css";
import { start } from "./controller.js";
start();
```
Webpack sigue esos imports: los dos CSS globales y `controller.js`, que a su vez importa `iceClient.js`, `state.js`, los 7 componentes, `seatMap.js`, `utils.js` y sus CSS.

**2. Grafo real de dependencias.** El grafo incluye:
- **Módulos propios**: `index.js`, `controller.js`, `state.js`, `iceClient.js`, `seatMap.js`, `utils.js`, `components/*.js` (7 archivos) y 8 hojas CSS.
- **Stub generado**: `src/generated/BookingService.js` (429 líneas), importado por `iceClient.js`.
- **Librería de terceros**: `node_modules/ice` (112 módulos de `Ice`, 8 de `IceGrid`, 5 de `Glacier2`, 2 de `IceStorm` según la salida real del build).
- **Recursos CSS**: cada componente importa su propia hoja (`cart.css`, `checkout-modal.css`, `timer.css`, etc.).

**3. Configuración de Webpack.** Los bloques que hacen posible el empaquetado son:
```javascript
target: "web",
entry: "./src/index.js",
output: {
    path: path.resolve(__dirname, "dist"),
    filename: "bundle.[contenthash].js",
    publicPath: "/",
    clean: true
},
module: { rules: [{ test: /\.css$/i, use: ["style-loader", "css-loader"] }] },
plugins: [new HtmlWebpackPlugin({ template: "./src/index.html" })],
resolve: { fallback: { net: false, fs: false } },
devServer: { port: 3000, host: "0.0.0.0", hot: true, open: false, allowedHosts: "all" },
devtool: "source-map",
performance: { hints: false }
```
La explicación línea a línea está en la **sección 11**; aquí interesa el efecto: Webpack sabe dónde empieza, cómo transformar CSS, cómo adaptar `ice` al navegador, cómo inyectar el `<script>` en el HTML y dónde escribir la salida.

**4. Adaptación de `ice` al navegador.** La librería `ice` es isomórfica: tiene ramas para Node.js que importan `net` y `fs`. El navegador no tiene esos módulos. `target: "web"` + `fallback: { net: false, fs: false }` le dicen a Webpack: “si alguien pide `net` o `fs`, ignóralo y usa la rama WebSocket”. En la salida real del build aparecen `fs (ignored) 15 bytes` y `net (ignored) 15 bytes`.

**5. CSS.** Webpack evalúa los loaders de derecha a izquierda: primero `css-loader` interpreta `@import`/`url()`, luego `style-loader` genera código JavaScript que inyecta etiquetas `<style>` en el `<head>` cuando el bundle se ejecuta. Por eso **no hay un archivo CSS separado en `dist/`**: el CSS viaja dentro del bundle y se inyecta en runtime. Si se quisiera un `.css` separado, se usaría `MiniCssExtractPlugin`.

**6. HTML.** `HtmlWebpackPlugin` toma `src/index.html` como plantilla y genera `dist/index.html`, insertando automáticamente:
```html
<script defer src="/bundle.520e075bd1dd9eea7c8a.js"></script>
```
Así nadie tiene que actualizar a mano la ruta del bundle cuando cambia el hash.

**7. Salida y limpieza.** `output.clean: true` vacía `dist/` antes de emitir, para no acumular bundles viejos. `publicPath: "/"` hace que los recursos se sirvan desde la raíz del sitio.

**8. Desarrollo vs. producción.**
- `npm start` → `webpack serve --mode development`: compila en memoria, no escribe `dist/`, sirve en `http://localhost:3000`, habilita HMR y usa un hash de desarrollo (`bundle.e113ed73383166d89c00.js`, ~1.37 MiB observado).
- `npm run build` → `webpack --mode production`: escribe `dist/`, minifica, aplica optimizaciones y usa el `[contenthash]` de producción (`bundle.520e075bd1dd9eea7c8a.js`, ~443 KiB observado).

**9. Stub de Slice antes de Webpack.** `npm run slice` no lo ejecuta Webpack: es un paso previo de `scripts/gen-slice.js` que copia el `.ice` a un temporal, antepone `[["js:cjs-module"]]` y ejecuta `slice2js --output-dir src/generated`. El resultado, `src/generated/BookingService.js`, se importa como un módulo JS normal. Si se cambia el contrato y no se regenera el stub, el bundle compilará con la versión vieja del contrato.

**10. Verificación.** En la ejecución real, `npm run build` terminó con `webpack 5.112.2 compiled successfully` en ~32 s y generó:
- `dist/bundle.520e075bd1dd9eea7c8a.js` (~443 KiB)
- `dist/bundle.520e075bd1dd9eea7c8a.js.map` (*source map*)
- `dist/index.html` (~3.62 KiB)

### ¿Qué Entra y Qué No Entra en el Bundle?

| Entra al bundle | No entra al bundle | Por qué |
| :--- | :--- | :--- |
| `src/index.js`, `controller.js`, `state.js`, `iceClient.js`, `seatMap.js`, `utils.js`, `components/*.js` | `BookingService.ice` (archivo fuente) | El `.ice` se compila **antes** con `slice2js`; lo que entra es el stub JS generado. |
| `src/generated/BookingService.js` | `node_modules/` como archivos separados | Webpack resuelve e incluye en el bundle solo los módulos de `ice` que se usan; no se copia la carpeta completa al navegador. |
| `node_modules/ice` (módulos necesarios) | Backend Java (`codigo_base/`) | El servidor Java no se ejecuta en el navegador; se comunica por RPC. |
| Los 8 archivos CSS | `package.json` y `package-lock.json` | Son metadatos de npm, no código de la aplicación. |
| El *runtime* de módulos que Webpack genera para reemplazar `import`/`require` | Los *loaders* y *plugins* | Los *loaders*/*plugins* se ejecutan en tiempo de build; el *runtime* sí queda dentro del bundle. |
| — | `fs` y `net` | Se marcan como `false` en `resolve.fallback`; son APIs de Node.js que el navegador no tiene. |
| — | `src/index.html` como archivo copiado tal cual | Se usa como plantilla; `HtmlWebpackPlugin` emite `dist/index.html` **aparte** del bundle JS, con el `<script>` inyectado. |
| — | `dist/` y `node_modules/` en Git | Están ignorados por `client-js/.gitignore`; son artefactos generados. |
| — | `bundle.<hash>.js.map` dentro del bundle | El *source map* es un archivo aparte para DevTools; no se ejecuta en producción normal. |

### ¿Para Qué Sirve Empaquetar? (Ventajas Concretas)

1. **Menos peticiones HTTP**: sin bundler, el navegador tendría que pedir más de 120 módulos JS de `ice`, los módulos propios y 8 CSS por separado. Con Webpack todo el código JS/CSS viaja en **un solo archivo**.
2. **Resolución de módulos**: mezcla ES Modules (`import`/`export`) con CommonJS (`exports.BookingApp` del stub y el paquete `ice`) y resuelve rutas relativas, extensiones y `node_modules`.
3. **Compatibilidad con el navegador**: elimina las ramas de Node.js (`net`, `fs`) y deja activa la rama WebSocket de Ice.
4. **Procesamiento de CSS**: convierte los `.css` en código JS que inyecta estilos; no hay que enlazar manualmente 8 hojas en el HTML.
5. **Inyección automática del HTML**: `HtmlWebpackPlugin` genera `dist/index.html` con el script correcto.
6. **Minificación y optimización**: en producción reduce tamaño y elimina código innecesario cuando es posible.
7. **Cache-busting**: el `[contenthash]` cambia si cambia el contenido; el navegador descarga la versión nueva sin `Ctrl+F5` (ver sección 10).
8. **Source maps**: permiten depurar el bundle minificado viendo los archivos originales en DevTools.
9. **Servidor de desarrollo y HMR**: `webpack-dev-server` sirve la app en `3000` y recarga cambios sin reiniciar todo.
10. **Build reproducible**: `npm ci` + `npm run build` produce el mismo artefacto a partir del mismo código y lockfile.

**Costos y límites**: el bundle de producción pesa ~443 KiB porque incluye el runtime de Ice; el *source map* es grande (~1.5 MB); el build tarda ~32 s; no hay *code splitting* (todo va en un solo bundle); el CSS se inyecta en runtime (no se cachea como archivo separado); y si se cambia el contrato `.ice` hay que regenerar el stub antes de empaquetar.

### ¿Qué Herramientas de Empaquetado Existen y Por Qué Se Eligió Webpack?

| Herramienta | Cómo funciona | Ventajas | Por qué no se usó aquí |
| :--- | :--- | :--- | :--- |
| **Webpack 5 (usado)** | Grafo de módulos, *loaders*, *plugins*, dev server, producción con Terser y `[contenthash]`. | Maduro; ecosistema enorme; cubre JS, CSS, HTML, HMR, source maps y *cache busting*; cumple `RNF-3`. | — (es la elección del proyecto). |
| **Vite** | Dev server nativo ESM + Rollup en producción. | Arranque muy rápido; configuración mínima; HMR veloz. | El curso exige Webpack; además habría que adaptar la configuración de `ice` (ramas Node) y el flujo de plugins; no aporta una ventaja decisiva para 10 módulos propios. |
| **Rollup** | Empaquetador orientado a librerías, con *tree-shaking* muy bueno. | Ideal para librerías; salida limpia. | Para una app completa exige más plugins (CSS, HTML, dev server); no trae HMR/dev server integrado como Webpack; el curso pide Webpack. |
| **Parcel** | Empaquetador “zero-config”. | Muy fácil de empezar; detecta automáticamente muchos tipos. | Menos control explícito del grafo y del *fallback* de `ice`; el objetivo académico es aprender/configurar Webpack; menos predecible para este caso. |
| **esbuild** | Empaquetador/transformador extremadamente rápido (Go). | Velocidad; binario único. | El ecosistema de plugins para HTML/CSS/HMR es menos maduro; no es el requisito del curso; la velocidad no es el cuello de botella aquí. |
| **Browserify** | Resuelve `require` de CommonJS y concatena. | Simple para CJS. | Antiguo; no maneja ES Modules modernos con la misma naturalidad; sin CSS/HMR integrados; no es la herramienta del curso. |
| **Gulp / Grunt** | Automatizadores de tareas, no empaquetadores de módulos. | Flexibles para tareas arbitrarias. | Habría que combinar múltiples plugins para resolver módulos, CSS y HTML; más configuración y menos cohesión que Webpack. |
| **ES Modules nativos + *import maps*** | El navegador carga cada módulo por separado. | Sin build; estándar. | Muchas peticiones; el paquete `ice` tiene ramas CommonJS/Node; no hay minificación, hash ni inyección de HTML; no es “empaquetado profesional”. |
| **RequireJS (AMD)** | Carga asíncrona de módulos AMD. | Funciona en navegadores antiguos. | Tecnología antigua; no es el estándar actual; no encaja con ES Modules ni con el ecosistema npm moderno. |
| **Create React App / Next.js** | Frameworks con bundler y configuración oculta. | Productividad si se usa React. | `RNF-2` prohíbe frameworks (React, Vue, Angular); además ocultan Webpack, que es justamente lo que se quiere demostrar. |
| **Turbopack** | Bundler incremental de nueva generación. | Muy rápido en desarrollo. | No era estable/maduro para este proyecto; el curso exige Webpack; no se justifica el riesgo. |

**¿Por qué Webpack y no otro?** Porque el requisito `RNF-3` lo pide explícitamente, porque su ecosistema cubre todo lo que el proyecto necesita (JS, CSS, HTML, dev server, HMR, source maps, `contenthash`) y porque permite resolver con una sola configuración la mezcla de ES Modules, CommonJS, la librería `ice` y los recursos CSS. **No se usó Babel** porque los navegadores modernos soportan ES6+; **no se usó TypeScript** porque `RNF-2` exige JavaScript vanilla; **no se usó React/Vue** por la misma razón.

### Comandos y Artefactos del Empaquetado

| Propósito | Directorio | Comando | Resultado |
| :--- | :--- | :--- | :--- |
| Instalar dependencias | `client-js/` | `npm install` | `node_modules/`, actualización de `package-lock.json`, ejecución de `postinstall`. |
| Regenerar stub Slice | `client-js/` | `npm run slice` | `src/generated/BookingService.js`. |
| Desarrollo con HMR | `client-js/` | `npm start` | Bundle en memoria + servidor `http://localhost:3000`. |
| Build de producción | `client-js/` | `npm run build` | `dist/bundle.<hash>.js`, `.map` e `index.html`. |
| Levantar todo | raíz | `node scripts/dev.js` | Backend Java + frontend Webpack. |
| Build del backend (aparte) | `codigo_base/` | `./gradlew build` | Clases/stubs/JAR en `build/` (no es el bundle web). |

**Artefactos observados en la verificación real:**

| Artefacto | Tamaño aproximado | ¿Qué es? |
| :--- | :--- | :--- |
| `dist/bundle.520e075bd1dd9eea7c8a.js` | ~443 KiB | Bundle de producción minificado con JS propio + `ice` + CSS inyectable. |
| `dist/bundle.520e075bd1dd9eea7c8a.js.map` | ~1.5 MB | *Source map* para depuración. |
| `dist/index.html` | ~3.62 KiB | HTML generado con el `<script>` del bundle inyectado. |
| `client-js/node_modules/` | Cientos de MB | Dependencias instaladas; **no** se despliega al navegador. |
| `codigo_base/*/build/` | Variable | Clases Java, stubs y artefactos de Gradle; **no** forman parte del bundle web. |

### Explicación Técnica

Webpack modela la aplicación como un grafo dirigido de módulos. Cada `import` es una arista; el punto de entrada es la raíz. Los *loaders* transforman archivos antes de incorporarlos al grafo (CSS → módulo JS con `style-loader`), y los *plugins* se enganchan al ciclo de vida del build (por ejemplo, `HtmlWebpackPlugin` genera el HTML y `clean` limpia la salida). En producción, Webpack activa optimizaciones (minificación con Terser, *tree-shaking* cuando los módulos son ESM, *scope hoisting* cuando aplica) y calcula un hash del contenido final para el nombre del archivo. El bundle resultante contiene un pequeño runtime de módulos que reemplaza `import`/`require` por llamadas internas, de modo que el navegador ejecuta un solo archivo sin necesitar un cargador de módulos externo. El CSS se convierte en código JS que crea etiquetas `<style>`; el HTML se genera a partir de la plantilla. El *source map* es un archivo auxiliar que asocia posiciones del bundle minificado con los archivos originales. Todo esto ocurre **en tiempo de build**; en tiempo de ejecución, el navegador solo descarga y ejecuta el bundle, y luego usa Ice por WebSocket para hablar con el backend.

### Explicación Sencilla (Analogía de la Vida Real)

> Imagina que te mudas de casa y tienes **más de 130 cajas sueltas**: la ropa (módulos propios), los muebles de la librería `ice`, los platos (CSS) y el manual del contrato `.ice`. Si las llevas una por una en 130 viajes, tardas muchísimo y es fácil perder una.
> - **Empaquetar con Webpack** es contratar una empresa de mudanza: entra por la puerta principal (`src/index.js`), sigue el inventario de qué caja depende de cuál (`import`), deja fuera lo que no sirve en el destino (`net`, `fs`), envuelve los platos con cuidado (`css-loader` + `style-loader`), comprime todo (`minificación`) y lo entrega en **un solo camión** (`bundle.[contenthash].js`) con una **etiqueta única** (el hash) y un **mapa** (`index.html` + `.map`) para saber dónde quedó cada cosa.
> - **El contrato `.ice`** es el manual de la cocina: no se mete en la caja del navegador; se traduce antes (`slice2js`) y lo que viaja es la versión que el navegador entiende.
> - **El servidor Java** no se mete en la mudanza: se queda en su casa y atiende por teléfono (WebSocket/TCP). La mudanza solo lleva la parte que el navegador necesita para hablar con él.

---

## 18. Anexo D: Alternativas de Concurrencia y Justificación del Diseño

### Ficha de Identificación

- **¿Dónde está?**:
  - **Monitor y estado**: [BookingServiceImpl.java](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/codigo_base/server/src/main/java/co/icesi/booking/server/BookingServiceImpl.java#L29-L57) (constante `DEFAULT_LOCK_DURATION_SECONDS = 90` en línea 32; `private final Object lock = new Object()` en línea 35; constructor en 44–57).
  - **Secciones críticas**: los **10 métodos públicos** de la interfaz y el constructor, distribuidos entre las líneas 223 y 485 (ver tabla completa en la sección 7).
  - **Purga de expirados**: `releaseExpiredLocks()` en líneas 121–130; `isLockExpired()` en 109–117.
  - **Copias defensivas**: `copySeat()` 160–162, `copyEventInfo()` 165–179, `copyBookingRecord()` 182–195.
  - **Compra atómica**: `confirmBooking()` 351–441 (validación completa antes de mutar).
  - **Concurrencia real**: [BookingServerApp.java](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/codigo_base/server/src/main/java/co/icesi/booking/server/BookingServerApp.java#L44-L46) (`Ice.ThreadPool.Server.Size=10`, `SizeMax=100`).
  - **Pruebas**: [BookingServiceImplConcurrencyTest.java](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/codigo_base/server/src/test/java/co/icesi/booking/server/BookingServiceImplConcurrencyTest.java) (10 pruebas) y [BookingClientApp.java](file:///home/mejia/Documentos/Boletas_parcial_3_A00410557/codigo_base/client/src/main/java/co/icesi/booking/client/BookingClientApp.java) (`--test-concurrency`, 10 hilos).
  - **Historial**: código inicial vulnerable `53e81b5`; corrección `b6b429e` (`fix(server): protect seat state with a single monitor`) y ajustes posteriores `1c14fb0`.
- **¿Qué es / Para qué sirve?**: El **control de concurrencia** es el conjunto de mecanismos que garantizan que varias peticiones simultáneas (hilos del `ThreadPool` de Ice) no corrompan el inventario. En este proyecto debe asegurar **exclusión mutua**, **atomicidad** de las operaciones compuestas, **visibilidad** de los cambios entre hilos y **consistencia** de las 90 sillas, los contadores y el historial de reservas. Sin esto aparecen condiciones de carrera, doble bloqueo (*double-booking*), sobreventa y excepciones de modificación concurrente.
- **¿De dónde viene?**: El código base del curso (`53e81b5`) dejó una vulnerabilidad intencional de *check-then-act* con un `Thread.sleep(25)` para simular latencia de E/S. La corrección formal se hizo en `b6b429e` con un monitor único; luego se reforzaron validaciones, expiración exacta en milisegundos, copias defensivas y pruebas.
- **¿Cómo se implementó?**:
  1. Se identificó el estado compartido: `seatsMap` (`HashMap`), `bookingsList` (`ArrayList`), `eventInfo` y los campos mutables de cada `Seat` (`state`, `lockedByClientId`, `lockTimestamp`, `lockDurationSeconds`).
  2. Se creó un **monitor único privado**: `private final Object lock = new Object();`.
  3. Se sincronizaron el constructor y el cuerpo de los **10 métodos públicos** que leen o escriben ese estado (11 secciones críticas; en `confirmBooking`, la validación de formato previa no toca el inventario).
  4. Se añadió `releaseExpiredLocks()` al inicio de las operaciones de inventario para purgar bloqueos vencidos de forma perezosa.
  5. Se hizo `confirmBooking` **todo-o-nada**: valida todas las sillas antes de mutar ninguna.
  6. Se devuelven **copias defensivas** antes de liberar el monitor.
  7. Se corrigió la expiración para comparar en milisegundos exactos (`now - lockTimestamp >= lockDurationSeconds * 1000L`).
  8. Se agregaron 10 pruebas JUnit y una prueba de estrés con 10 hilos sobre `A-1`.

### ¿Cómo Se Resolvió la Concurrencia? (Resumen Ejecutivo)

La solución es **un monitor intrínseco único** (`synchronized (lock)`) que serializa todas las operaciones sobre el inventario. Cada método que toca `seatsMap`, `bookingsList`, `eventInfo` o los campos de un `Seat` adquiere el mismo candado; mientras un hilo está dentro, los demás esperan. El monitor se libera automáticamente al salir del bloque, incluso si se lanza una excepción. Esto garantiza:

- **Exclusión mutua**: dos hilos no ejecutan a la vez la secuencia “leer estado → validar → escribir estado”.
- **Atomicidad**: `lockSeat` y `confirmBooking` se comportan como operaciones indivisibles; en `confirmBooking`, o se compran todas las sillas o no se compra ninguna.
- **Visibilidad**: al liberar el monitor, las escrituras son visibles para el siguiente hilo que lo adquiere (*happens-before* del Java Memory Model).
- **Ausencia de *deadlocks* por orden de cerrojos**: hay un solo candado, así que no existe el clásico interbloqueo de dos hilos que adquieren `A-1` y `A-2` en orden inverso.
- **Protección de estructuras no concurrentes**: `HashMap` y `ArrayList` no son thread-safe, pero todo acceso ocurre bajo el mismo lock.
- **Copias defensivas**: Ice serializa la respuesta después de que el método retorna; devolver clones evita que otro hilo mute el objeto mientras se serializa.

**Resultado verificado:** en la prueba de estrés con 10 hilos sobre `A-1`, **1 hilo gana** y **9 son rechazados** con `SeatNotAvailableException`; la suite JUnit pasa **10/10**. El código inicial sin `synchronized` permitía que hasta los 10 hilos creyeran ganar el mismo bloqueo.

### El Problema: Estado Compartido y Condiciones de Carrera

El servidor atiende peticiones en un `ThreadPool` de 10 a 100 hilos. Todos comparten las mismas estructuras en memoria. Los peligros concretos son:

1. **Check-then-act en `lockSeat`**: dos hilos leen `seat.state == AVAILABLE`, ambos pasan la validación, el `Thread.sleep(25)` amplía la ventana y ambos escriben `LOCKED`. El último sobrescribe `lockedByClientId`; varios clientes creen tener la misma silla.
2. **Compra de sillas no bloqueadas o duplicadas**: sin validar `AVAILABLE`, IDs repetidos o dueño del bloqueo, se puede cobrar dos veces la misma silla o vender una silla sin retención.
3. **Lecturas sucias**: un hilo lee `getAllSeats()` mientras otro ejecuta `resetSeats()` o `lockSeat()`; puede ver inventario a medio modificar o lanzar `ConcurrentModificationException`.
4. **Pérdida de actualizaciones**: dos hilos actualizan contadores (`availableSeats`, `lockedSeats`, `bookedSeats`) y una escritura pisa a la otra.
5. **Expiración imprecisa**: usar división entera (`/ 1000`) y `>` en lugar de `>=` hacía que 90 s duraran ~91 s.
6. **Serialización concurrente**: Ice serializa la respuesta **después** de que el método retorna; si se devuelve la referencia original, otro hilo puede mutarla durante la serialización.

### La Solución Implementada: Monitor Único + Secciones Críticas

| Elemento | Implementación | Efecto |
| :--- | :--- | :--- |
| **Monitor** | `private final Object lock = new Object();` | Un solo candado para todo el estado; encapsulado (no es `this`). |
| **Secciones críticas** | Constructor + 10 métodos públicos (cuerpo principal) dentro de `synchronized (lock)` | Toda lectura/escritura del inventario es mutuamente excluyente. |
| **Purga perezosa** | `releaseExpiredLocks()` al inicio de las operaciones de inventario | Libera sillas vencidas sin hilos ni `Timer` extra. |
| **Expiración exacta** | `now - lockTimestamp >= lockDurationSeconds * 1000L` | 90 s exactos, en milisegundos. |
| **Compra atómica** | `confirmBooking`: validar todo → mutar todo → registrar | Todo-o-nada; no hay compras a medias. |
| **Copias defensivas** | `copySeat`, `copyEventInfo`, `copyBookingRecord` | La serialización de Ice no compite con mutaciones. |
| **Pruebas** | 10 JUnit + estrés de 10 hilos | Evidencia empírica de 1 ganador y 9 rechazos. |

### ¿Qué Otras Formas Había de Resolverlo? (Tabla Comparativa)

| Alternativa | Idea básica | Ventajas | Costos / riesgos | ¿Por qué no se usó aquí? |
| :--- | :--- | :--- | :--- | :--- |
| **Sin sincronización** (código inicial `53e81b5`) | Cada hilo lee y escribe sin coordinación. | Cero código extra; máxima “velocidad” aparente. | Condiciones de carrera, doble bloqueo, sobreventa, datos corruptos. | Es el bug que había que corregir; inviable. |
| **`synchronized(this)` o métodos `synchronized`** | Bloquear la instancia del servant. | Sencillo; misma exclusión que un monitor. | Expone el monitor a código externo; `synchronized(this)` puede ser bloqueado por terceros; no encapsula. | Se prefirió un objeto privado (`lock`) para que nadie fuera del servant pueda adquirir el mismo monitor. |
| **Monitor único privado** (elegido) | Un `Object` privado + `synchronized(lock)` en todo acceso. | Correcto, simple, reentrante, libera solo, *happens-before*, sin *deadlocks* de orden. | Granularidad gruesa; no es justo; un solo JVM; retiene el lock durante el `Thread.sleep(25)`. | Es la opción adecuada para 90 sillas, una instancia y operaciones cortas. |
| **`ReentrantLock` global** | Un lock explícito para todo el servicio. | `tryLock` con timeout, fairness opcional, interrupción, múltiples condiciones. | Más código (`try/finally` obligatorio); no aporta ventaja si no se necesitan timeouts/fairness. | El monitor intrínseco ya cubre la necesidad; menos código y menos errores. |
| **`ReentrantLock` por silla** | Un lock por cada `seatId` (mapa de locks). | Más paralelismo entre sillas distintas. | *Deadlock* en compras multi-silla si no se adquieren en orden; hay que ordenar IDs; además `bookingsList`/contadores necesitan otro lock → riesgo de interbloqueo; más memoria y complejidad. | Para 90 sillas y compras multi-silla, la complejidad supera el beneficio. |
| **`ReadWriteLock` / `StampedLock`** | Muchos lectores o un escritor; lecturas optimistas. | Buen rendimiento si predominan las lecturas puras. | Aquí `getAllSeats`/`getEventInfo` llaman `releaseExpiredLocks()` y actualizan contadores: **escriben**; un read lock sería incorrecto. `StampedLock` no es reentrante. | Las lecturas no son puras; el lock exclusivo es más honesto y simple. |
| **`Semaphore(1)`** | Un permiso para entrar a la sección crítica. | Mutex configurable; puede ser justo. | No es reentrante; hay que liberar en `finally`; si un método llama a otro que también adquiere, se bloquea; más propenso a errores. | El monitor intrínseco es más seguro y directo. |
| **`AtomicInteger` / CAS por silla** | Cambiar el estado con operaciones atómicas. | Sin bloqueos; bueno para un solo contador o una sola variable. | `Seat` tiene varios campos; una compra toca varias sillas, contadores e historial; CAS por silla no da atomicidad multi-silla; reintentos y ABA. | No cubre la transacción completa de `confirmBooking`. |
| **`ConcurrentHashMap` + `compute`** | Operaciones atómicas por clave. | Acceso estructural seguro; buen rendimiento por clave. | Solo protege una clave; no hace atómica una compra de varias sillas ni la actualización de contadores/historial; iteración débilmente consistente. | No sustituye una transacción; se necesitaría igualmente un lock global. |
| **Estado inmutable + copia atómica** | Reemplazar todo el inventario por una copia inmutable con CAS. | Lecturas sin bloqueo; instantáneas consistentes. | Copiar 90 sillas por operación; contención y reintentos; más GC; complejo para el historial. | Excesivo para el tamaño y los requisitos del proyecto. |
| **`volatile` solamente** | Marcar campos como volátiles. | Visibilidad de la última escritura. | No garantiza atomicidad de `check-then-act`; dos hilos pueden escribir a la vez. | Insuficiente para el problema. |
| **`ThreadLocal`** | Una copia por hilo. | Evita compartir. | El inventario debe ser **compartido**; cada hilo tendría una visión distinta y se perderían reservas. | Modelo equivocado para el dominio. |
| **Base de datos con transacciones** | `SELECT ... FOR UPDATE` (pesimista) o versión (optimista). | ACID, persistencia, multi-instancia, aislamiento probado. | Requiere motor de BD, esquema, pool de conexiones, migraciones, latencia; el proyecto es en memoria. | Añadiría infraestructura innecesaria para el alcance académico; el `Thread.sleep(25)` simula latencia, pero no hay BD real. |
| **Lock distribuido** (Redis/ZooKeeper/etcd) | Un candado compartido entre servidores. | Coordina varias instancias. | Dependencia de red; expiración/renovación; *split brain*; *fencing tokens*; complejidad operativa. | Solo hay un servidor; `synchronized` basta dentro de una JVM. |
| ***Actor model*** (Akka) | Un actor procesa mensajes de inventario en serie. | Evita locks; encapsula estado; buen modelo mental. | Requiere framework y rediseño; *backpressure*; el curso usa Java + Ice directo. | Overkill para 90 sillas; el monitor ya serializa. |
| **Cola single-thread / `ExecutorService` de 1 hilo** | Encolar todas las operaciones en un solo hilo. | Serialización simple; sin locks. | Cuello de botella; hay que gestionar futuros, timeouts y arranque; Ice ya usa un pool. | No aporta frente al monitor y complica el flujo. |
| **STM** (*Software Transactional Memory*) | Transacciones en memoria con reintentos. | Abstracción elegante; composición. | No es estándar en Java; rendimiento y complejidad; ecosistema limitado. | No se justifica para el proyecto. |
| **`synchronized` por zona** | Un lock por `ZONEVIP`, `ZONEPLATEA`, `ZONEGENERAL`. | Más paralelismo entre zonas. | Una compra puede abarcar varias zonas; si no se adquieren en orden, *deadlock*; contadores globales necesitan otro lock. | La compra multi-zona y los contadores hacen que el lock global sea más seguro. |
| **Cola de mensajes / *event sourcing*** | Publicar eventos y procesarlos después. | Desacoplamiento; auditoría; escalabilidad. | Consistencia eventual; no resuelve por sí solo la exclusión mutua inmediata; infraestructura extra. | El proyecto necesita respuesta inmediata y consistente. |

### Análisis de las Alternativas Más Relevantes

**1. `synchronized(this)` o métodos `synchronized`.** Funcionaría igual que el monitor actual, pero el candado sería la instancia del servant. Cualquier código externo que tuviera una referencia al servant podría hacer `synchronized(servant)` y bloquear el servicio sin querer. El `private final Object lock` encapsula el candado y evita esa interferencia.

**2. `ReentrantLock` global.** Ofrece `tryLock(timeout)`, fairness (`new ReentrantLock(true)`) e interrupción. Sería útil si se necesitara evitar esperas indefinidas o garantizar orden de llegada. Aquí las secciones críticas son cortas (salvo el `Thread.sleep(25)` didáctico) y no se requiere fairness; el monitor intrínseco es más simple y libera automáticamente ante excepciones.

**3. Cerrojos por silla.** Es la alternativa “obvia” para escalar: un `ReentrantLock` por `seatId`. El problema es `confirmBooking`, que puede adquirir varias sillas. Si un hilo bloquea `A-1` y espera `A-2`, y otro bloquea `A-2` y espera `A-1`, se produce un **deadlock**. Se podría evitar ordenando los IDs antes de adquirir, pero además hay que proteger `bookingsList`, `eventInfo` y los contadores con otro lock, lo que reintroduce el riesgo de interbloqueo entre locks. Para 90 sillas, el beneficio de paralelismo no compensa la complejidad.

**4. `ReadWriteLock` / `StampedLock`.** La intuición dice “muchas lecturas, pocas escrituras”, pero en este código las lecturas **no son puras**: `getEventInfo`, `getAllSeats`, `getSeatsByZone`, `getSeat` y `getMyLockedSeats` llaman `releaseExpiredLocks()` (mutan sillas vencidas) y/o `updateEventCounters()` (mutan `eventInfo`). Un `readLock` permitiría que dos hilos mutaran a la vez. Se podría refactorizar para separar la purga, pero sería más complejo; un lock exclusivo es correcto y suficiente.

**5. CAS / `AtomicReference` / `ConcurrentHashMap.compute`.** Son excelentes para una sola variable o una sola clave. `lockSeat` podría implementarse con `compute` por silla, pero `confirmBooking` necesita atomicidad sobre **varias** sillas, el historial y los contadores. Para lograrlo con CAS habría que reemplazar todo el inventario por una copia inmutable y hacer un CAS global, con reintentos y copias de 90 sillas por operación. Es más complejo y no aporta una ventaja clara en este tamaño.

**6. Base de datos.** Es la solución natural si el sistema crece: una tabla `seats` con estado y versión, transacciones `SELECT ... FOR UPDATE` o `UPDATE ... WHERE state='AVAILABLE'`, y persistencia real. Pero el proyecto es explícitamente en memoria (`HashMap`, `ArrayList`) y el `Thread.sleep(25)` simula latencia de E/S sin una BD real. Añadir PostgreSQL/MySQL, JDBC/JPA, pool y migraciones sería desproporcionado para el alcance y cambiaría la naturaleza del entregable.

**7. Lock distribuido.** Solo tiene sentido si hay **varias instancias** del servidor. `synchronized` coordina hilos dentro de una JVM, no procesos. Si se ejecutaran dos `BookingServerApp` contra el mismo inventario, haría falta un lock distribuido (Redis, ZooKeeper, etc.) o una BD con transacciones. Aquí hay una sola instancia, así que el monitor es suficiente.

**8. *Actor model* / cola single-thread.** Serializar todas las operaciones en un actor o en un `ExecutorService` de un solo hilo también evita las carreras, pero cambia la arquitectura: hay que definir mensajes, *mailbox*, *backpressure* y manejo de futuros. Ice ya despacha en un `ThreadPool`; añadir otra capa de serialización no simplifica el proyecto.

**9. `volatile` / `ThreadLocal`.** `volatile` solo garantiza visibilidad, no atomicidad: dos hilos pueden leer “disponible” y escribir “bloqueado” a la vez. `ThreadLocal` da una copia por hilo, lo cual es incorrecto porque el inventario debe ser único y compartido.

### ¿Por Qué el Monitor Único Fue la Mejor Opción Aquí?

- **Corrección primero**: elimina por completo la condición de carrera de `lockSeat` y la compra parcial de `confirmBooking`.
- **Sin *deadlocks* de orden**: al haber un solo candado, no existe el interbloqueo de dos cerrojos adquiridos en orden inverso.
- **Liberación automática**: `synchronized` libera el monitor al salir del bloque, incluso si se lanza una excepción; no hay que recordar un `finally` (a diferencia de `ReentrantLock`/`Semaphore`).
- **Visibilidad garantizada**: el Java Memory Model establece *happens-before* entre la liberación y la adquisición del monitor; todos los hilos ven los cambios.
- **Reentrante**: si un método sincronizado llama a otro que también usa el mismo lock, no se autobloquea.
- **Simplicidad y auditabilidad**: una sola variable `lock` y una regla clara (“todo acceso al inventario va dentro”) son fáciles de revisar y explicar.
- **Rendimiento suficiente**: 90 sillas en RAM, operaciones de microsegundos; el cuello de botella real es la red/polling, no el monitor. El `Thread.sleep(25)` es una simulación didáctica, no una carga real.
- **Encapsulamiento**: `private final Object lock` evita que código externo bloquee el servant.
- **Cumple el requisito**: demuestra exclusión mutua estricta y pasa las pruebas de estrés y JUnit.

**Trade-offs asumidos**: granularidad gruesa (un solo lock para todo), falta de fairness (puede haber inanición en teoría), un solo JVM, estado en memoria sin persistencia, y el lock retenido durante el `Thread.sleep(25)`. Para el alcance del proyecto son aceptables; en producción se refinarían.

### ¿Qué Pasa Si el Proyecto Crece? (Cuándo Cambiar de Estrategia)

| Escenario | Estrategia recomendada | Por qué |
| :--- | :--- | :--- |
| **Muchas más sillas y usuarios** | Cerrojos por silla con adquisición ordenada, o transacciones de BD con *row locks*. | Más paralelismo sin *deadlocks*; el lock global se vuelve cuello de botella. |
| **Varias instancias del servidor** | Base de datos con transacciones/versionado o lock distribuido (Redis/ZooKeeper). | `synchronized` no coordina procesos/JVMs distintas. |
| **Persistencia y reinicios** | BD ACID (PostgreSQL/MySQL) con `SELECT ... FOR UPDATE` o versión optimista. | El estado en memoria se pierde al reiniciar; la BD da durabilidad. |
| **Lecturas mucho más frecuentes que escrituras** | Instantáneas inmutables + `ReadWriteLock`/`StampedLock` o cache. | Evita bloquear lectores; requiere separar la purga de expirados. |
| **Justicia / evitar inanición** | `ReentrantLock(true)` o una cola justa. | El monitor intrínseco no garantiza orden de llegada. |
| **I/O lento dentro de la operación** | Sacar el I/O del lock; usar transacciones, *async* o *optimistic locking*. | No se debe retener un lock global mientras se espera red/BD. |
| **Auditoría y trazabilidad** | *Event sourcing* / tabla de eventos. | Permite reconstruir el historial y auditar cada cambio. |
| **Seguridad y abuso** | Autenticación, autorización, TLS (`wss://`), *rate limiting*. | El modelo actual confía en el `clientId` y no cifra. |

### Preguntas Trampa y Respuestas Cortas

1. **¿No es lento un solo lock?** Para 90 sillas y operaciones en memoria, no: cada operación tarda microsegundos; el `Thread.sleep(25)` es una simulación didáctica. En producción se movería el I/O fuera del lock o se usarían cerrojos más finos.
2. **¿Por qué no usar `ConcurrentHashMap`?** Porque solo hace atómicas las operaciones por clave; no protege los campos internos de `Seat`, no hace atómica una compra de varias sillas y no cubre `bookingsList`/contadores.
3. **¿Por qué no un lock por silla?** Porque `confirmBooking` compra varias sillas y dos hilos podrían adquirirlas en orden inverso y quedar en *deadlock*; además habría que proteger el historial y los contadores con otro lock.
4. **¿Qué pasa si dos hilos bloquean la misma silla?** El primero que entra al monitor la marca `LOCKED`; el segundo espera, la ve ocupada y recibe `SeatNotAvailableException`. La prueba real da **1 ganador y 9 rechazos**.
5. **¿Qué pasa si el cliente pierde la conexión después de bloquear?** El bloqueo expira a los 90 s por `releaseExpiredLocks()`; el polling detecta la pérdida y avisa. Si el mismo cliente vuelve antes, `lockSeat` renueva su bloqueo.
6. **¿Qué pasa si se cae el servidor?** Se pierde el estado en memoria (bloqueos, reservas, historial). No hay persistencia; es una limitación académica conocida.
7. **¿Qué pasa con el `Thread.sleep(25)` dentro del lock?** Retiene el monitor durante 25 ms; es intencional para evidenciar la ventana de carrera. En producción no se debe dormir dentro de una sección crítica.
8. **¿Qué pasa si un hilo lanza una excepción dentro del lock?** El monitor se libera automáticamente al salir del bloque `synchronized`; no queda bloqueado.
9. **¿Hay inanición?** El monitor intrínseco no es justo; en teoría un hilo podría esperar mucho bajo contención extrema. Con 90 sillas y secciones cortas no se observó; si se necesitara, se usaría `ReentrantLock(true)`.
10. **¿Cómo se garantiza la visibilidad?** El monitor establece *happens-before*: al liberar, las escrituras son visibles para el siguiente hilo que adquiere el lock.
11. **¿Cómo se evita `ConcurrentModificationException`?** Todo acceso a `seatsMap`/`bookingsList` ocurre bajo el lock y las respuestas son copias defensivas; la prueba de 1.000 iteraciones de lectura (`getAllSeats` + `getEventInfo`) con 100 `resetSeats()` no lanza la excepción.
12. **¿Qué pasa con múltiples servidores?** `synchronized` solo coordina hilos de una JVM. Con varias instancias haría falta una BD transaccional o un lock distribuido.
13. **¿Por qué no `volatile`?** Porque solo da visibilidad; dos hilos podrían leer y escribir el estado a la vez. No hay atomicidad.
14. **¿Por qué no `AtomicInteger`?** Porque sirve para un contador o una variable, no para la transacción multi-silla ni para los múltiples campos de `Seat`.
15. **¿Por qué no una base de datos?** Porque el proyecto es en memoria y el alcance no lo requiere; una BD añadiría infraestructura, latencia y complejidad. Si el sistema creciera, sería el siguiente paso natural.
16. **¿Por qué no un *actor*?** Porque Ice ya despacha en un `ThreadPool` y el monitor resuelve la exclusión con menos piezas; un actor requeriría framework y rediseño.
17. **¿Por qué no `ReadWriteLock`?** Porque las lecturas llaman `releaseExpiredLocks()` y actualizan contadores: escriben. Un read lock permitiría mutaciones concurrentes.
18. **¿Por qué no `Semaphore(1)`?** Porque no es reentrante y exige `try/finally`; el monitor intrínseco es más seguro y simple.
19. **¿Qué pasa si `resetSeats()` se ejecuta durante una compra?** Ambos usan el mismo monitor; se serializan. La compra termina y luego se reinicia, o viceversa; no hay estado a medias.
20. **¿Qué pasa si `confirmBooking` falla en la segunda silla?** No se muta ninguna: primero valida todas y solo después marca `BOOKED`. Es todo-o-nada.

### Explicación Técnica

El Java Memory Model garantiza que la entrada y salida de un monitor `synchronized` establecen una relación *happens-before*: todo lo escrito por un hilo antes de liberar el monitor es visible para el hilo que lo adquiere después. Además, el monitor es reentrante y se libera automáticamente al salir del bloque, incluso por excepción. En este proyecto, el monitor protege un `HashMap` y un `ArrayList` que no son thread-safe, junto con los campos mutables de cada `Seat` y los contadores de `EventInfo`. La expiración es perezosa: no hay un hilo dedicado a recorrer sillas; cada operación de inventario llama `releaseExpiredLocks()` y compara `now - lockTimestamp >= lockDurationSeconds * 1000L`. `confirmBooking` valida la existencia, el estado `LOCKED`, la vigencia, el dueño y los duplicados de **todas** las sillas antes de mutar; si algo falla, lanza una excepción y no deja cambios parciales. Las copias defensivas son necesarias porque Ice serializa la respuesta **después** de que el método retorna y libera el monitor: si se devolviera la referencia original, otro hilo podría modificarla durante la serialización. La granularidad gruesa limita el paralelismo, pero para 90 sillas y una sola JVM es un intercambio consciente entre rendimiento y corrección/simplicidad. La prueba de estrés y las 10 pruebas JUnit verifican empíricamente el comportamiento.

### Explicación Sencilla (Analogía de la Vida Real)

> Imagina la taquilla de un teatro con **un solo cuaderno maestro** y **una sola puerta con cerrojo**:
> - **La solución usada (`synchronized(lock)`)**: aunque lleguen 10 compradores corriendo, solo uno entra, abre el cuaderno, anota su silla y sale. El siguiente entra y ve la silla ya ocupada. Nadie puede escribir dos veces la misma fila al mismo tiempo. Si alguien se tropieza y sale corriendo (excepción), la puerta se cierra sola y el siguiente puede entrar: no queda trabada.
> - **Un candado por silla**: sería como tener una cuchara distinta para cada asiento. Juan agarra la cuchara de `A-1` y espera la de `A-2`; María agarra la de `A-2` y espera la de `A-1`. Ambos se quedan esperando para siempre: **deadlock**. Se podría evitar si todos agarran las cucharas en el mismo orden, pero es más complicado.
> - **`ReadWriteLock`**: sería dejar que varios lean el cuaderno a la vez, pero en este proyecto el que “lee” también borra las hojas vencidas y actualiza los contadores; es decir, escribe. Dejar leer a varios mientras escriben sería un desastre.
> - **CAS / atómicos**: sería tener un letrero que cambia de “libre” a “ocupado” de un solo golpe. Funciona para **una** silla, pero no para comprar dos sillas juntas de forma atómica.
> - **Base de datos**: sería contratar a un notario con una caja fuerte y libros contables. Muy seguro y persistente, pero caro y lento para una taquilla de 90 sillas.
> - **Lock distribuido**: sería coordinar varias taquillas en varias ciudades con un candado central por teléfono. Solo hace falta si hay varias taquillas (varios servidores); aquí hay una.
> - **Actor / un solo cajero**: sería poner a un único empleado a atender todas las órdenes en fila. Funciona, pero hace fila para todo y cambia toda la organización.
> - **`volatile`**: sería poner un aviso luminoso con el último estado; todos lo ven, pero dos personas pueden escribir en el cuaderno al mismo tiempo. No basta.
> - **`ThreadLocal`**: sería darle a cada comprador su propio cuaderno; cada uno vería un teatro distinto y se venderían sillas duplicadas. No sirve para un inventario compartido.
>
> Para **90 sillas y un solo teatro**, un cuaderno con un solo cerrojo es la opción más segura y sencilla. Si el teatro creciera a 90.000 sillas y varios edificios, habría que cambiar a cerrojos por fila, base de datos o un candado distribuido.
