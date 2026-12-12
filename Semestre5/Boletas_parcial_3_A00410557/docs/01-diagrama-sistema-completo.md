# 01. Diagramas del Sistema Completo (End-to-End)

Este documento presenta la arquitectura integral del sistema **Icesi Live Arena**, abarcando desde los clientes web y de consola hasta el servidor de lógica en Java y el contrato RPC de ZeroC Ice.

---

## 1. Diagrama de Arquitectura de Contenedores y Protocolos (C4 - Nivel 2)

El siguiente diagrama ilustra cómo interactúan los subsistemas, puertos de red y protocolos de comunicación en el entorno distribuido. Para mantener la claridad visual y evitar cruces de líneas, la comunicación sigue una jerarquía estricta de arriba hacia abajo.

```mermaid
flowchart TD
    subgraph Clients ["Capa de Clientes"]
        direction LR
        Browser["Navegador Web<br>(SPA Vanilla JS / Webpack)<br><i>http://localhost:3000</i>"]
        JavaCLI["Cliente Nativo Java<br>(BookingClientApp)<br><i>Consola CLI / Stress Test</i>"]
    end

    subgraph Channels ["Canales de Transporte de Red"]
        direction LR
        WS["Canal WebSocket RPC<br><b>ws://0.0.0.0:10002</b><br>Protocolo Ice sobre WS"]
        TCP["Canal TCP RPC Nativo<br><b>tcp -p 10000</b><br>Protocolo Binario Ice"]
    end

    subgraph BackendApp ["Servidor Java ZeroC Ice (BookingServerApp)"]
        direction TB
        Adapter["ObjectAdapter: 'BookingServerAdapter'<br>Endpoints: default -p 10000 : ws -p 10002"]
        Servant["Servant RPC: BookingServiceImpl<br>Identity: 'BookingService'"]
        Monitor["Monitor Intrínseco de Sincronización<br>synchronized (lock)"]
        MemoryStore[("Estado en Memoria<br>• seatsMap: 90 Sillas<br>• bookingsList: Reservas<br>• eventInfo: Contadores")]
    end

    Browser -->|Llamadas RPC JSON/Slice| WS
    JavaCLI -->|Llamadas RPC Binarias| TCP

    WS --> Adapter
    TCP --> Adapter

    Adapter --> Servant
    Servant --> Monitor
    Monitor --> MemoryStore
```

---

## 2. Diagrama Estructural Global del Proyecto

Este diagrama expone las dependencias lógicas y los tipos compartidos que vinculan el frontend, el contrato Slice y el backend Java.

```mermaid
flowchart TB
    subgraph FrontendLayer ["Frontend (client-js)"]
        direction TB
        IndexJS["index.js / index.html<br>(Punto de Entrada)"]
        Controller["controller.js<br>(Orquestador de Estado y UI)"]
        Components["Componentes Modulares UI<br>(seatMap, cart, timer, checkout, etc.)"]
        StateJS["state.js<br>(Singleton de Estado Local)"]
        IceClientJS["iceClient.js<br>(Cliente Ice JavaScript)"]
    end

    subgraph ContractLayer ["Capa de Contrato Compartido (common / Slice)"]
        direction TB
        SliceContract["BookingService.ice<br>• Interface BookingService<br>• Structs: Seat, EventInfo, BookingRecord<br>• Enums: SeatZone, SeatState<br>• Exceptions: SeatNotFound, etc."]
    end

    subgraph BackendLayer ["Backend Java (codigo_base)"]
        direction TB
        ServerApp["BookingServerApp<br>(Bootstrap & Adaptador)"]
        ServiceImpl["BookingServiceImpl<br>(Lógica de Negocio & Thread-Safety)"]
        ClientApp["BookingClientApp<br>(Cliente de Pruebas & Concurrencia)"]
    end

    IndexJS --> Controller
    Controller --> Components
    Controller --> StateJS
    Controller --> IceClientJS

    IceClientJS -.->|Consume Stubs JS| SliceContract
    ServerApp -.->|Implementa Contrato Java| SliceContract
    ClientApp -.->|Consume Proxy Java| SliceContract

    ServerApp --> ServiceImpl
    ClientApp -.->|Conexión TCP| ServerApp
```

---

## 3. Flujograma General del Proceso de Reserva (End-to-End)

Muestra la experiencia y las transiciones de estado completas desde que el usuario ingresa al sistema hasta la obtención del ticket confirmado.

```mermaid
flowchart TD
    Start([Usuario abre la aplicación web]) --> InitConn[Inicializar Communicator Ice y conectar a WS:10002]
    InitConn --> InitialLoad[Cargar EventInfo y Plano de 90 Sillas]
    InitialLoad --> PollingLoop[Iniciar Polling cada 1.5s y Timer cada 500ms]

    PollingLoop --> UserAction{Acción del Usuario}

    UserAction -->|Clic en silla AVAILABLE| RequestLock[Solicitar lockSeat al Backend]
    UserAction -->|Clic en silla propia o vaciar carrito| RequestRelease[Solicitar releaseSeat al Backend]
    UserAction -->|Clic en Confirmar Reserva| OpenModal[Abrir Modal de Checkout]

    RequestLock --> LockDecision{¿Silla libre?}
    LockDecision -->|Sí| SeatLocked[Silla pasa a LOCKED por 90s<br>Se agrega a state.locked]
    LockDecision -->|No| LockRejected[Notificación Toast: Silla ya ocupada]

    SeatLocked --> TimerCheck{¿Pasan los 90s sin pagar?}
    TimerCheck -->|Sí: Timeout| AutoRelease[Backend libera silla a AVAILABLE<br>Frontend notifica expiración]
    TimerCheck -->|No: Continúa compra| OpenModal

    RequestRelease --> SeatFreed[Backend libera silla a AVAILABLE<br>Se remueve del carrito local]

    OpenModal --> FillForm[Ingresar Nombre y Correo Electrónico]
    FillForm --> SubmitCheckout[Llamar RPC confirmBooking]

    SubmitCheckout --> ValidateTx{¿Bloqueos vigentes y válidos?}
    ValidateTx -->|No: Expiró o inválido| TxError[Notificar error de compra]
    ValidateTx -->|Sí: Todo correcto| TxSuccess[Sillas pasan a BOOKED irreversible<br>Generar código RES-XXXXXX<br>Mostrar comprobante con botón imprimir]

    SeatFreed --> PollingLoop
    LockRejected --> PollingLoop
    AutoRelease --> PollingLoop
    TxError --> PollingLoop
    TxSuccess --> End([Compra completada exitosamente])
```
