# 04. Diagramas de Flujo y Secuencia de Casos Críticos

Este documento presenta los diagramas de secuencia temporal para las tres operaciones más críticas del sistema: la resolución de carreras concurrentes entre dos clientes, el ciclo de vida del bloqueo de 90 segundos con expiración automática, y la confirmación transaccional de compra en el checkout.

---

## 1. Secuencia 1: Carrera Concurrente por una Misma Silla (Race Condition Resolution)

Demuestra cómo el backend garantiza que si dos navegadores web intentan bloquear la silla `A-1` de forma simultánea, **exactamente uno gana el bloqueo** y el otro es rechazado inmediatamente con `SeatNotAvailableException`.

```mermaid
sequenceDiagram
    autonumber
    actor Alice as Navegador Alice (CLI-A)
    actor Bob as Navegador Bob (CLI-B)
    participant IceWS as Canal WebSocket (10002)
    participant Server as BookingServiceImpl (Monitor)
    participant State as Inventario en Memoria (Seat A-1)

    Note over Alice,Bob: Ambos observan la silla A-1 como AVAILABLE
    Alice->>IceWS: lockSeat("A-1", "CLI-A")
    Bob->>IceWS: lockSeat("A-1", "CLI-B")

    Note over Server: Ice despacha cada solicitud en hilos concurrentes
    IceWS->>Server: Hilo Alice entra a synchronized(lock)
    Note over Server: Hilo Bob queda en espera bloqueado por el monitor

    Server->>State: Consultar estado de A-1 (AVAILABLE)
    Server->>State: Mutar A-1: state = LOCKED, lockedBy = CLI-A, lockTimestamp = now
    Server-->>IceWS: Retorna LockResult(success=true, expiresAt=now+90s)
    IceWS-->>Alice: 200 OK: Silla A-1 retenida por 90s
    Note over Alice: Silla A-1 se marca amarilla en su plano y entra a su carrito

    Note over Server: Hilo Alice libera el monitor. Hilo Bob ingresa a synchronized(lock)
    Server->>State: Consultar estado de A-1 (LOCKED por CLI-A)
    Note over Server: A-1 ya no está AVAILABLE y Bob no es el dueño
    Server-->>IceWS: Lanza SeatNotAvailableException("Silla A-1 no disponible")
    IceWS-->>Bob: RPC Error: SeatNotAvailableException
    Note over Bob: Notificación Toast de error: "La silla A-1 ya no está disponible"

    Note over Alice,Bob: Siguiente ciclo de polling (1.5s): Bob ve A-1 como Bloqueada (Gris/Rojo)
```

---

## 2. Secuencia 2: Ciclo de Vida del Bloqueo Temporal (90 Segundos)

Muestra el flujo desde que el usuario bloquea una silla, la cuenta regresiva local del temporizador, la liberación pasiva en el backend si expira el tiempo y la notificación reactiva en el cliente web.

```mermaid
sequenceDiagram
    autonumber
    actor User as Usuario Web
    participant UI as Componentes (seatMap, timer, cart)
    participant Ctrl as controller.js
    participant Ice as iceClient.js
    participant Java as BookingServiceImpl

    User->>UI: Clic en Silla disponible (ej: "B-5")
    UI->>Ctrl: onSelectSeat("B-5")
    Ctrl->>Ice: lockSeat("B-5", clientId)
    Ice->>Java: RPC lockSeat vía WebSocket
    Java-->>Ice: LockResult(success=true, expiresAt=T + 90s)
    Ice-->>Ctrl: OK
    Ctrl->>Ctrl: refresh() inmediato

    Note over UI: El temporizador reactivo (timer.js) inicia cuenta regresiva cada 500 ms (01:30... 01:29... 00:01)

    alt Caso A: El usuario confirma antes de 90s
        User->>UI: Clic en "Confirmar Reserva"
        Note over UI: Continúa al flujo de Checkout (Secuencia 3)
    else Caso B: Pasan los 90s sin confirmar (Timeout)
        Note over Java: Transcurren 90 segundos. El timestamp vence.
        Note over Ctrl: Intervalo de polling periódico (1.5s) se activa
        Ctrl->>Ice: getMyLockedSeats(clientId)
        Ice->>Java: RPC getMyLockedSeats
        Note over Java: releaseExpiredLocks() se ejecuta: B-5 vuelve a AVAILABLE
        Java-->>Ice: Retorna lista vacía [] (B-5 ya no está retenida)
        Ice-->>Ctrl: []
        Ctrl->>Ctrl: Detecta diferencia: B-5 estaba en state.locked pero ya no
        Ctrl->>UI: notify("El bloqueo de la silla B-5 expiró", "warning")
        Ctrl->>UI: renderAll(): B-5 desaparece del carrito y vuelve a verde en el plano
    end
```

---

## 3. Secuencia 3: Checkout y Transacción Atómica de Compra

Ilustra la confirmación final de la reserva a través del modal de checkout, la validación estricta de todo-o-nada en el backend y el despliegue del comprobante de venta.

```mermaid
sequenceDiagram
    autonumber
    actor Customer as Comprador
    participant Modal as Modal Checkout (checkout.js)
    participant Ctrl as controller.js
    participant API as iceClient.js
    participant Backend as BookingServiceImpl
    participant Store as Memoria (seatsMap & bookingsList)

    Customer->>Modal: Ingresa Nombre ("Ana Pérez") y Correo ("ana@icesi.edu.co")
    Customer->>Modal: Clic en "Confirmar Compra"
    Modal->>Modal: Validar formato de formulario localmente
    Modal->>API: confirmBooking(seatIds=["A-1", "A-2"], clientId, "Ana Pérez", "ana@icesi.edu.co")

    API->>Backend: RPC confirmBooking vía WebSocket
    Note over Backend: Entra a synchronized(lock)

    rect rgb(240, 248, 255)
        Note over Backend: Fase 1: Validación Atómica (Todo-o-Nada)
        Backend->>Store: Verificar existencia de cada silla
        Backend->>Store: Verificar que ninguna esté BOOKED
        Backend->>Store: Verificar que todas sigan LOCKED por este clientId
        Backend->>Store: Verificar que ningún bloqueo haya expirado
    end

    rect rgb(240, 255, 240)
        Note over Backend: Fase 2: Aplicación Irreversible de la Compra
        Backend->>Store: Cambiar estado de "A-1" y "A-2" a BOOKED
        Backend->>Backend: Generar código de reserva único (ej: "RES-8F2B1C")
        Backend->>Store: Agregar BookingRecord al historial bookingsList
    end

    Backend-->>API: Retorna BookingResult(success=true, bookingCode="RES-8F2B1C", total=240000)
    Note over Backend: Sale de synchronized(lock)

    API-->>Modal: BookingResult recibido
    Modal->>Ctrl: Invoca callback refresh()
    Ctrl->>Store: Trae inventario actualizado (A-1 y A-2 ahora rojas/vendidas)
    Modal->>Modal: Cambia vista de formulario a Comprobante de Compra
    Note over Modal: Muestra código RES-8F2B1C, total pagado, sillas y botón Imprimir Comprobante
    Customer->>Modal: Clic en "Cerrar" o "Imprimir"
```
