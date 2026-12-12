# Sistema Distribuido de Reserva de Boletas con ZeroC Ice

Proyecto cliente-servidor desarrollado para el curso **Computación en Internet I (`09810 - TIC`)** de la **Universidad Icesi**.

**Estudiante:** Sebastián Mejía Trujillo (`A00410557`)

---

## 1. Visión general del proyecto

El sistema modela una plataforma de venta y reserva de boletería para eventos masivos (auditorios y arenas). La solución se compone de dos capas:

1. **Backend en Java (ZeroC Ice):**
   - Servicio RPC con dos canales simultáneos:
     - **TCP (`10000`):** clientes de escritorio y pruebas nativas en Java.
     - **WebSocket (`10002`):** clientes web en navegadores mediante la librería oficial `ice`.
   - Administración del aforo del evento (90 sillas distribuidas en zonas VIP, Platea y General).
   - Ciclo de vida de las boletas: `AVAILABLE` (disponible) → `LOCKED` (bloqueo temporal de 90 segundos) → `BOOKED` (venta confirmada).

2. **Frontend en JavaScript con Webpack:**
   - JavaScript vanilla (sin frameworks), empaquetado con Webpack y ES Modules.
   - Arquitectura modular basada en funciones simples y directas (sin clases ni sobreingeniería).
   - UI desacoplada en componentes con responsabilidades únicas (`client-js/src/components/`) orquestados por un único `controller.js` con estado compartido y polling.
   - Conexión por WebSocket al servidor ZeroC Ice, mapa interactivo de sillas, temporizador reactivo de bloqueo y modal de checkout.

---

## 2. Estructura del repositorio

```text
Boletas_parcial_3_A00410557/
├── README.md                 # Este archivo
├── docs/                     # Diagramas de arquitectura y flujos del sistema
│   ├── 01-diagrama-sistema-completo.md   # Arquitectura C4, modelo global y flujo E2E
│   ├── 02-diagramas-backend-java.md      # Clases UML, monitor thread-safe y lógica Java
│   ├── 03-diagramas-frontend-js.md       # Grafo acíclico, componentes y ciclo reactivo
│   └── 04-diagramas-flujo-y-secuencia.md # Secuencia de concurrencia, expiración y checkout
├── codigo_base/              # Backend Java + Gradle
│   ├── build.gradle          # Configuración raíz de compilación Gradle
│   ├── settings.gradle       # Inclusión de submódulos (common, server, client)
│   ├── gradlew / gradlew.bat # Gradle Wrapper ejecutable
│   ├── common/               # Contrato Slice y definiciones de datos
│   │   └── src/main/slice/BookingService.ice
│   ├── server/               # Servidor ZeroC Ice (TCP 10000 + WS 10002)
│   │   └── src/main/java/co/icesi/booking/server/
│   │       ├── BookingServerApp.java
│   │       └── BookingServiceImpl.java
│   └── client/               # Cliente Java de consola para pruebas
│       └── src/main/java/co/icesi/booking/client/BookingClientApp.java
├── client-js/                # Frontend web con Webpack
│   ├── scripts/gen-slice.js  # Generación de stubs JavaScript desde Slice
│   ├── src/
│   │   ├── generated/        # Stubs generados de Slice (BookingService.js)
│   │   ├── styles/           # Estilos modulares CSS separados por elemento
│   │   ├── components/       # Componentes de UI desacoplados (una responsabilidad c/u)
│   │   │   ├── cart.js           # Carrito de sillas retenidas + acciones de los botones
│   │   │   ├── checkout.js       # Modal de compra: formulario y comprobante de éxito
│   │   │   ├── connection.js     # Indicador Online/Offline y panel de reintento
│   │   │   ├── eventInfo.js      # Panel de información del evento y aforo
│   │   │   ├── history.js        # Historial de reservas confirmadas
│   │   │   ├── timer.js          # Cuenta regresiva de 90 s del bloqueo
│   │   │   └── toast.js          # Notificaciones flotantes
│   │   ├── iceClient.js      # Conexión RPC WebSocket y llamadas a ZeroC Ice
│   │   ├── seatMap.js        # Renderizado del mapa interactivo de sillas
│   │   ├── state.js          # Estado global compartido (singleton)
│   │   ├── utils.js          # Utilidades de formato (money, dateTime)
│   │   ├── controller.js     # Acciones RPC, refresh/polling y renderAll()
│   │   ├── index.html        # Estructura semántica, modal y puntos de montaje
│   │   └── index.js          # Punto de entrada: estilos globales + start()
│   ├── package.json
│   └── webpack.config.js
├── scripts/                  # Scripts de ayuda y lanzamiento
│   └── dev.js            # Lanzador portable de backend + frontend
└── commits.txt               # Registro de commits del proyecto
```

### Flujo de datos del frontend

La lógica del cliente está separada en dos capas con dependencias unidireccionales (grafo acíclico):

```text
hojas:      state.js   utils.js   toast.js   iceClient.js
               ↑          ↑          ↑            ↑
componentes:  connection  eventInfo  timer  history  cart  checkout  seatMap
                               ↑
controller.js   ← importa los renders y registra sus init() con callbacks
                               ↑
index.js        ← bootstrap: estilos globales + start()
```

**Reglas de la arquitectura:**

- **`state.js`** es el único estado compartido (objeto singleton). El controller es el único que lo muta; los componentes solo lo leen.
- **Cada componente** exporta `render()` (dibuja su parte del DOM a partir del estado) y, cuando tiene eventos, un `init(deps)` que recibe callbacks simples del controller. Un componente nunca importa al controller.
- **`controller.js`** posee las acciones RPC (`lockSeat`, `releaseSeat`, `confirmBooking` vía checkout), el `refresh()` con polling (1.5 s) y el `renderAll()` que redibuja todos los componentes.
- **`index.js`** solo carga los estilos globales y llama a `start()`.
- Cada componente importa su propio CSS: los estilos quedan junto al componente que los usa.

### 2.1 Descomposición en componentes de UI y cumplimiento de la rúbrica

Siguiendo las directrices del proyecto y los criterios de evaluación de la rúbrica de arquitectura frontend, la interfaz se construyó enteramente en JavaScript vanilla (sin frameworks) estructurada en componentes desacoplados con responsabilidades únicas y estilos aislados:

| Componente | Archivo JS y CSS | Responsabilidad en la UI | Criterio de la Rúbrica Cubierto |
| :--- | :--- | :--- | :--- |
| **Plano interactivo** | `seatMap.js`<br>`seat-map.css` | Renderiza las 90 sillas agrupadas por filas y zonas (VIP, Platea, General), el escenario y la leyenda de estados. Aplica clases dinámicas (`available`, `mine`, `blocked`, `booked`) y atributos de accesibilidad (`aria-label`, estados deshabilitados). | Visualización de aforo en tiempo real (RF-1) y selección interactiva (RF-2). |
| **Carrito reactivo** | `cart.js`<br>`cart.css` | Lista las sillas retenidas por el usuario, calcula el subtotal en COP en vivo y provee botones para liberar sillas individuales, vaciar el carrito completo o proceder al pago. | Gestión de carrito y liberación manual inmediata (RF-4). |
| **Temporizador reactivo** | `timer.js`<br>`timer.css` | Muestra la cuenta regresiva en formato `mm:ss` del bloqueo más próximo a vencer y actualiza la barra de progreso SVG/CSS. Pasa a modo de alerta urgente (rojo pulsante) cuando restan 10 segundos o menos. | Temporizador reactivo y aviso de expiración automática de 90 s (RF-3). |
| **Modal de checkout** | `checkout.js`<br>`checkout-modal.css` | Despliega el formulario accesible para ingresar nombre y correo, valida los campos en cliente y emite la compra vía RPC. Al confirmarse, cambia a la vista de comprobante con código `RES-XXXXXX`, total pagado y botón de impresión. | Checkout, validación transaccional y comprobante de compra (RF-5). |
| **Estado de conexión** | `connection.js`<br>`main.css` | Indicador visual del estado del socket RPC (`conectando`, `en línea`, `desconectado`) con panel de reconexión y botón de reintento manual ante cortes de red. | Manejo resiliente de excepciones y conectividad remota (RF-7). |
| **Información del evento** | `eventInfo.js`<br>`event-info.css` | Panel superior con metadatos del concierto (nombre, fecha, auditorio) y contadores dinámicos sincronizados de sillas disponibles, bloqueadas y vendidas. | Metadata del evento y sincronización de aforo (RF-1). |
| **Historial de compras** | `history.js`<br>`booking-history.css` | Renderiza el listado de reservas confirmadas por el cliente durante su sesión, mostrando códigos de reserva, fecha y montos pagados. | Consulta de historial de reservas del cliente (RF-6). |
| **Notificaciones Toast** | `toast.js`<br>`toast.css` | Sistema de avisos emergentes no invasivos (éxito, advertencia, error e info) para notificar retenciones, liberaciones, expiraciones de tiempo o fallas de red. | Retroalimentación de usuario y UX (Criterio UX y Temporizador). |

#### Aislamiento de estilos modulares
En lugar de una hoja de estilos monolítica, cada elemento visual cuenta con su propio archivo CSS en `src/styles/`. Los componentes importan directamente su CSS asociado (ej. `import "../styles/cart.css"`), permitiendo que Webpack resuelva las dependencias mediante `css-loader` y `style-loader` e inyecte los estilos de forma modular.

### 2.2 Diagramas de Arquitectura y Flujos del Sistema

En la carpeta `docs/` se encuentran los diagramas técnicos detallados en formato Mermaid (renderizables directamente en GitHub y visores de Markdown):

- **[01. Sistema Completo](docs/01-diagrama-sistema-completo.md):** Arquitectura de contenedores C4 Nivel 2 (protocolos TCP 10000 y WebSocket 10002), diagrama estructural global y flujo general de reserva E2E.
- **[02. Backend Java y Slice](docs/02-diagramas-backend-java.md):** Diagrama de clases UML del backend (`co.icesi.booking`), modelo de sincronización/monitor thread-safe y flujogramas lógicos de `lockSeat` y `confirmBooking`.
- **[03. Frontend Vanilla JS](docs/03-diagramas-frontend-js.md):** Grafo acíclico de dependencias modulares, contratos de componentes y loop de polling (1.5 s) y temporizador (500 ms).
- **[04. Flujos y Secuencias Críticas](docs/04-diagramas-flujo-y-secuencia.md):** Diagramas de secuencia temporal para carrera concurrente de bloqueo, ciclo de vida/expiración de 90 s y checkout atómico.

---

## 3. Requisitos

- JDK 17.
- Node.js 18 o superior y npm.
- ZeroC Ice 3.7 con `slice2java` (forma parte del flujo del curso y del build de Gradle).

No es necesario definir una ruta fija de `ICE_HOME`: `scripts/dev.js` detecta la instalación desde la variable de entorno, el `PATH` o instalaciones comunes. Si no la encuentra, defina la ruta manualmente:

```bash
export ICE_HOME=/ruta/a/zeroc-ice/usr
```

---

## 4. Guía de ejecución

### 4.1 Opción rápida: un solo comando

Desde la raíz del repositorio:

```bash
node scripts/dev.js
```

El lanzador verifica Java, npm y ZeroC Ice, instala las dependencias del frontend si hace falta, arranca el servidor Ice y Webpack, espera a que ambos puertos estén disponibles y muestra las URLs local y de red. `Ctrl+C` detiene los dos procesos.

Salida esperada:

- Local: `http://localhost:3000`
- Red: `http://IP-DE-TU-MAQUINA:3000`
- Ice WebSocket: `ws://IP-DE-TU-MAQUINA:10002`

### 4.2 Opción manual: dos terminales

**Terminal 1, backend:**

```bash
cd codigo_base
./gradlew runServer
```

Si Gradle no encuentra `slice2java`, defina la ruta antes de ejecutar:

```bash
export ICE_HOME=/ruta/a/zeroc-ice/usr
```

**Terminal 2, frontend:**

```bash
cd client-js
npm install
npm start
```

Abra `http://localhost:3000`. El servidor Ice queda escuchando en `TCP 10000` y `WS 10002`.

### 4.3 Acceso desde otra máquina o VM

1. Abra los puertos `3000/tcp` y `10002/tcp` en el firewall.
2. Desde el otro equipo ingrese a `http://IP-DEL-SERVIDOR:3000`.
3. El navegador usará automáticamente esa misma IP para el WebSocket.
4. Si el frontend y el backend están en hosts distintos, use `http://IP-FRONTEND:3000/?host=IP-BACKEND`.

El servidor escucha en `0.0.0.0`; no use `localhost` cuando acceda desde otra máquina.

### 4.4 Cliente Java de consola

Con el servidor en ejecución:

```bash
cd codigo_base
./gradlew runClient
```

Permite consultar el aforo, ver el mapa de sillas en consola, bloquear sillas, confirmar compras y reiniciar el inventario.

### 4.5 Prueba de concurrencia

```bash
cd codigo_base
./gradlew runClient --args="--test-concurrency"
```

La prueba dispara 10 hilos concurrentes que intenten bloquear al unísono la silla `A-1`. El servidor corregido debe reportar exactamente **1 ganador** y **9 rechazos**.

### 4.6 Pruebas JUnit

```bash
cd codigo_base
./gradlew test
```

### 4.7 Compilación del frontend

```bash
cd client-js
npm run build
```

### 4.8 Stubs de Slice

El plugin de Ice Builder compila `BookingService.ice` y genera los stubs Java dentro de `build/` durante el build. Si se modifica el contrato, ejecute:

```bash
cd codigo_base
./gradlew :common:compileSlice
```

No es necesario copiar los stubs al código fuente ni versionarlos.

---

## 5. Explicación técnica de la corrección de concurrencia

### El problema: check-then-act

El código original de `lockSeat` hacía:

```java
if (seat.state == SeatState.AVAILABLE) {
    Thread.sleep(25);              // ventana de carrera
    seat.state = SeatState.LOCKED;
}
```

La validación y la escritura no eran atómicas. Diez hilos podían leer `AVAILABLE`, dormir y luego todos escribir `LOCKED`. El `Thread.sleep(25)` se conserva porque simula la latencia de la base de datos y hace visible la ventana; ahora se ejecuta **dentro** de la sección crítica.

### La solución: monitor único

`BookingServiceImpl` tiene un único `private final Object lock`. Todas las operaciones públicas que leen o escriben estado compartido (`seatsMap`, `bookingsList`, `eventInfo` y los campos mutables de cada `Seat`) ejecutan su cuerpo dentro de `synchronized (lock)`.

Se eligió un solo monitor porque:

- El invariante "una silla tiene un solo dueño" abarca varios campos y, en `confirmBooking`, varias sillas.
- Con 90 sillas, serializar las operaciones tiene un costo bajo.
- Un lock por silla complicaría la validación atómica de varias sillas y no aporta beneficios claros para este proyecto.
- Con un solo lock no existe un orden de adquisición que pueda producir deadlock.

`synchronized` también garantiza visibilidad entre hilos (happens-before): al liberar el monitor, las escrituras son visibles para el siguiente hilo que lo adquiere.

### Por qué no basta `ConcurrentHashMap`

`ConcurrentHashMap` protege la estructura interna del mapa, pero la carrera está en los campos mutables de cada `Seat` (`state`, `lockedByClientId`, `lockTimestamp`) y en la validación de varias sillas antes de comprar. No hace atómica una secuencia `leer → validar → escribir`.

### Copias defensivas

Métodos como `getAllSeats`, `getSeat`, `getEventInfo` y `getMyLockedSeats` devuelven copias (`Seat.clone()` o un nuevo `EventInfo`) creadas dentro del lock. ZeroC Ice serializa la respuesta **después** de que el método retorna; sin copias, otro hilo podría mutar el objeto durante la serialización.

### Expiración perezosa en milisegundos

No hay hilo planificador. Las operaciones de consulta, `lockSeat` y `releaseSeat` ejecutan `releaseExpiredLocks()` dentro del lock y normalizan las sillas `LOCKED` cuyo bloqueo expiró a `AVAILABLE`. `confirmBooking` revisa el vencimiento directamente para lanzar `LockExpiredException` y no comprar un bloqueo vencido. La comparación es `now - lockTimestamp >= lockDurationSeconds * 1000L`, en milisegundos, para que el bloqueo dure exactamente 90 s y no aproximadamente 91 s por truncamiento.

### Reglas de `confirmBooking`

- Cada silla debe estar `LOCKED` por el mismo `clientId` y con el bloqueo vigente.
- Una silla `AVAILABLE` no se puede comprar: `InvalidBookingException`; un bloqueo vencido lanza `LockExpiredException`.
- Se rechazan IDs duplicados: evita cobrar dos veces la misma silla.
- Todas las validaciones ocurren antes de mutar: si una silla falla, ninguna cambia (todo-o-nada).
- Se guarda una copia del arreglo `seatIds` en `BookingRecord` y en `BookingResult` para evitar aliasing.

---

## 6. Pruebas del servidor

Archivo: `codigo_base/server/src/test/java/co/icesi/booking/server/BookingServiceImplConcurrencyTest.java`.

Casos cubiertos:

| # | Caso |
|---|------|
| 1 | 10 hilos compitiendo por `A-1`: exactamente 1 éxito y 9 `SeatNotAvailableException`. |
| 2 | Dueño e intruso confirman la misma silla: solo el dueño compra. |
| 3 | `confirmBooking` sobre una silla `AVAILABLE`: `InvalidBookingException`. |
| 4 | `confirmBooking` con IDs duplicados: `InvalidBookingException` y sin mutación. |
| 5 | `confirmBooking` con correo inválido: `InvalidBookingException`. |
| 6 | Código de reserva `RES-XXXXXX` de 6 caracteres y sin colisiones. |
| 7 | `getAllSeats`/`getEventInfo` en bucle mientras otro hilo hace `resetSeats`: sin `ConcurrentModificationException`. |
| 8 | `getAllSeats` devuelve copias defensivas. |
| 9 | `getEventInfo` devuelve una copia defensiva. |
| 10 | `getMyBookings` devuelve copias defensivas. |

---

## 7. Decisiones de diseño y justificación arquitectural

### 7.1 RPC con ZeroC Ice sobre WebSocket frente a REST/HTTP tradicional

- **Tipado estricto extremo a extremo (Slice):** El archivo `BookingService.ice` define el contrato común entre Java y JavaScript. La generación automática de stubs (`slice2java` y `slice2js`) garantiza que ambos extremos compartan las mismas firmas, estructuras de datos (`Seat`, `EventInfo`, `BookingRecord`) y excepciones tipadas (`SeatNotAvailableException`, `LockExpiredException`), eliminando errores comunes de parseo manual de strings o JSON.
- **Protocolo binario eficiente:** Ice utiliza una serialización binaria compacta con menor sobrecarga de cabeceras en comparación con JSON sobre HTTP/REST.
- **Conexión directa navegador-servidor:** Al habilitar el endpoint WebSocket (`ws://0.0.0.0:10002`), el cliente web interactúa directamente con el `ObjectAdapter` de Java. Esto evita la necesidad de capas intermedias (como un servidor Node.js/Express actuando como proxy), simplificando la topología de despliegue a únicamente dos componentes (Backend Java y SPA web estática).

### 7.2 Polling cliente (1.5 s) frente a Server-Push / Eventos

- **Servidor sin estado de conexión (Stateless de suscripciones):** En una plataforma de alta demanda de boletería, implementar Server-Push mediante suscripciones obliga al servidor a rastrear activamente cada socket abierto y gestionar caídas silenciosas o cierres abruptos de pestañas. Con Polling, el servidor atiende peticiones RPC puntuales y no mantiene estado de sesión de red.
- **Autocuración ante fallos e intermitencias de red:** Si un cliente experimenta un microcorte de red en una arquitectura basada en eventos, puede perder un mensaje crítico (como la compra de una silla) y quedar desincronizado indefinidamente. Con Polling cada 1.5 s, el cliente recibe periódicamente la verdad absoluta del inventario; al restablecerse la conexión, la interfaz se recupera de inmediato sin requerir protocolos complejos de reconexión.
- **Detección natural de expiración:** La política de expiración pasiva de 90 segundos en el servidor es detectada limpiamente por el frontend al comparar su estado local con la respuesta fresca del backend, notificando al usuario mediante Toast y liberando la silla visualmente.

### 7.3 Monitor único (`synchronized (lock)`) frente a cerrojos granulares por silla

- **Prevención estricta de bloqueos mutuos (Deadlocks):** En `confirmBooking`, un cliente puede comprar múltiples asientos simultáneamente (por ejemplo, `A-1` y `A-2`). Si se implementara un cerrojo independiente por cada silla, dos transacciones concurrentes adquiriendo los mismos asientos en orden inverso (`A-1 → A-2` vs `A-2 → A-1`) podrían producir un deadlock clásico. Con un único monitor a nivel de servicio, las operaciones compuestas se ejecutan secuencialmente de manera atómica sin posibilidad alguna de interbloqueo.
- **Rendimiento predecible en memoria:** Dado que el inventario completo (90 sillas) reside en memoria RAM y las operaciones consisten en verificaciones de mapas y mutaciones de estado que toman fracciones de microsegundo, la serialización en un monitor único no representa un cuello de botella y proporciona garantías absolutas de consistencia e integridad transaccional.

### 7.4 Copias defensivas antes de liberar la sección crítica

- ZeroC Ice despacha cada solicitud en un hilo de su ThreadPool (10–100 hilos) y realiza la serialización binaria para enviar la respuesta a la red **después** de que el método del servant retorna y libera el monitor.
- Si se retornaran referencias directas a los objetos contenidos en `seatsMap` o `bookingsList`, otro hilo concurrente podría ingresar al monitor y mutar los campos de la silla mientras Ice aún la está serializando, causando corrupción de datos o excepciones de concurrencia. Devolver copias defensivas (`Seat.clone()`, constructores de copia) garantiza el aislamiento total.

### 7.5 Uso de `sessionStorage` para el identificador de cliente

- La función `getClientId()` genera un identificador único con prefijo `WEB-` y lo almacena en `sessionStorage` en lugar de `localStorage`.
- `sessionStorage` está limitado al ciclo de vida de la pestaña del navegador. Esto permite abrir dos o más pestañas en el mismo equipo (o ventanas de incógnito) para simular compradores independientes compitiendo en tiempo real por los mismos asientos, sin que se compartan ni colisionen sus carritos o identificadores.

### 7.6 Arquitectura modular en Vanilla JS sin frameworks

- En cumplimiento con el requerimiento RNF-2, el frontend prescinde de librerías como React, Vue o Angular.
- Se implementó un grafo acíclico de dependencias unidireccionales donde los componentes de UI (`cart.js`, `seatMap.js`, `timer.js`, etc.) están totalmente desacoplados entre sí, interactuando únicamente a través del orquestador central `controller.js` y el objeto singleton de estado `state.js`.
- Esto reduce el tamaño del bundle a un archivo ligero compilado con Webpack, minimiza los tiempos de carga y elimina la sobrecarga de reconciliación del Virtual DOM.
