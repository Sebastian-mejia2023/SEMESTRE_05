# 03. Diagramas del Frontend Vanilla JS y Webpack

Este documento detalla la arquitectura modular del cliente web (`client-js/`), su empaquetado con Webpack, el flujo unidireccional de datos y los contratos de componentes implementados en JavaScript moderno sin frameworks.

---

## 1. Grafo Acíclico de Dependencias y Módulos

La arquitectura del frontend está organizada en capas con dependencias estrictamente unidireccionales (grafo dirigido acíclico). Los componentes nunca se comunican directamente entre sí ni importan al controlador; el controlador actúa como orquestador central y los componentes solo emiten eventos vía callbacks inyectados en su inicialización.

```mermaid
flowchart TD
    subgraph Bootstrap ["Punto de Entrada & Estilos"]
        IndexJS["index.js<br>(Bootstrap / Global Styles)"]
    end

    subgraph Orchestration ["Capa de Control (Orquestador)"]
        Controller["controller.js<br>• Acciones RPC (lock, release)<br>• Polling (1.5s) y Reloj (500ms)<br>• renderAll()"]
    end

    subgraph UIComponents ["Componentes de Interfaz (Desacoplados)"]
        direction LR
        ConnComp["connection.js"]
        EventComp["eventInfo.js"]
        SeatMapComp["seatMap.js"]
        CartComp["cart.js"]
        TimerComp["timer.js"]
        CheckoutComp["checkout.js"]
        HistoryComp["history.js"]
    end

    subgraph SharedLeaves ["Hojas Compartidas (Sin Dependencias Circulares)"]
        direction LR
        StateMod["state.js<br>(Singleton Mutable)"]
        IceClientMod["iceClient.js<br>(Llamadas RPC Ice)"]
        ToastMod["toast.js<br>(Notificaciones UI)"]
        UtilsMod["utils.js<br>(Formateo COP y Fechas)"]
    end

    IndexJS --> Controller

    Controller -->|Inyecta callbacks y llama render| ConnComp
    Controller -->|Llama render| EventComp
    Controller -->|Pasa evento onSelectSeat| SeatMapComp
    Controller -->|Inyecta callbacks onCheckout/onRelease| CartComp
    Controller -->|Llama render en cada tick| TimerComp
    Controller -->|Inyecta callback refresh| CheckoutComp
    Controller -->|Llama render| HistoryComp

    Controller -->|Muta y lee| StateMod
    Controller -->|Llamadas RPC| IceClientMod
    Controller -->|Emite avisos| ToastMod

    CartComp -.->|Lee estado| StateMod
    CartComp -.->|Formatea moneda| UtilsMod
    TimerComp -.->|Lee state.locked| StateMod
    HistoryComp -.->|Lee state.bookings| StateMod
    HistoryComp -.->|Formatea fechas| UtilsMod
    CheckoutComp -.->|Invoca confirmBooking| IceClientMod
    CheckoutComp -.->|Lee estado| StateMod
    EventComp -.->|Lee state.event| StateMod
    ConnComp -.->|Lee state.connection| StateMod
```

---

## 2. Contratos de Componentes y Estado Compartido (`state.js`)

Cada componente exporta una función `render()` pura que actualiza su fragmento del DOM leyendo el objeto singleton `state`, y opcionalmente una función `init(deps)` que enlaza eventos de usuario mediante callbacks.

### 2.1 Estructura del Singleton `state.js`

```javascript
export const state = {
    clientId: "WEB-XXXXXX",      // Generado y persistido en sessionStorage
    connection: "connecting",   // "connecting" | "online" | "offline"
    event: null,                // Copia del EventInfo retornado por el backend
    seats: [],                  // Inventario de las 90 sillas
    locked: [],                 // Sillas actualmente retenidas por este clientId
    bookings: [],               // Historial de compras confirmadas de este clientId
    isBusy: false               // Bandera de guardia para evitar acciones simultáneas
};
```

### 2.2 Tabla de Responsabilidades e Interfaces de Componentes

| Componente | Archivo | Responsabilidad Principal | Dependencias Inyectadas en `init(deps)` |
| :--- | :--- | :--- | :--- |
| **Connection** | `connection.js` | Muestra estado Online/Offline/Connecting y botón Reintentar. | `{ onRetry }` |
| **EventInfo** | `eventInfo.js` | Renderiza metadatos del concierto, fecha, lugar y aforo. | *(Solo `render()`)* |
| **SeatMap** | `seatMap.js` | Dibuja la cuadrícula de 90 sillas agrupadas por filas y zonas. | Recibe callback `onSelectSeat(seatId)` |
| **Cart** | `cart.js` | Lista sillas retenidas, subtotal acumulado y botones de acción. | `{ onCheckout, onRelease, onReleaseAll }` |
| **Timer** | `timer.js` | Calcula y anima la cuenta regresiva del bloqueo más próximo a vencer. | *(Solo `render()`)* |
| **Checkout** | `checkout.js` | Modal con formulario de compra y comprobante tras confirmación. | `{ refresh }` |
| **History** | `history.js` | Lista las órdenes confirmadas del usuario con sus códigos `RES-XXXXXX`. | *(Solo `render()`)* |
| **Toast** | `toast.js` | Despliega avisos emergentes efímeros (éxito, error, advertencia). | Exporta función `notify(msg, type)` |

---

## 3. Flujograma del Loop de Polling y Temporizador Reactivo

El controlador ejecuta dos bucles independientes basados en `setInterval` para mantener el frontend siempre sincronizado con el backend sin recargar la página.

```mermaid
flowchart TD
    StartBoot([Arranque de la App: start]) --> InitComponents[Registrar callbacks de componentes con init]
    InitComponents --> FirstRender[renderAll inicial con estado en blanco]
    FirstRender --> FirstRefresh[refresh inicial: consulta inmediata al backend]

    FirstRefresh --> SetupIntervals[Configurar Timers Periódicos]
    SetupIntervals --> IntervalPolling["setInterval(refresh, 1500 ms)<br>Sincronización de Datos"]
    SetupIntervals --> IntervalTimer["setInterval(renderTimer, 500 ms)<br>Reloj Reactivo de UI"]

    subgraph PollingProcess ["Proceso de Polling (refresh)"]
        direction TB
        P1{¿isRefreshing == true?} -->|Sí: En vuelo| P_Skip[Omitir ciclo para no solapar]
        P1 -->|No| P2[isRefreshing = true]
        P2 --> P3["Promise.all:<br>• getEventInfo()<br>• getAllSeats()<br>• getMyLockedSeats()<br>• getMyBookings()"]
        P3 --> P4{¿Respuesta exitosa?}
        P4 -->|Sí| P5[Verificar si algún bloqueo local expiró y notificar]
        P5 --> P6[Actualizar state con datos frescos]
        P6 --> P7[state.connection = 'online']
        P7 --> P8[renderAll: redibujar toda la interfaz]
        P4 -->|No: Error de red| P9[state.connection = 'offline'<br>resetConnection()<br>renderConnection()]
        P8 --> P10[isRefreshing = false]
        P9 --> P10
    end

    subgraph TimerProcess ["Proceso del Reloj (renderTimer)"]
        direction TB
        T1{¿state.locked tiene sillas?} -->|No| T_Empty[Ocultar panel del temporizador]
        T1 -->|Sí| T2[Buscar silla con expiración más próxima: minExpiresAt]
        T2 --> T3[remaining = minExpiresAt - Date.now]
        T3 --> T4{¿remaining <= 0?}
        T4 -->|Sí| T5[Mostrar 00:00 y badge de expirado]
        T4 -->|No| T6[Formatear mm:ss y actualizar barra de progreso SVG]
    end

    IntervalPolling --> P1
    IntervalTimer --> T1
```
