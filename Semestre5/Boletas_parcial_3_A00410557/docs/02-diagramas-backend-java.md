# 02. Diagramas del Backend Java y Contrato Slice

Este documento describe la estructura orientada a objetos, el modelo de datos Slice y las garantías de concurrencia y thread-safety implementadas en el módulo `codigo_base/`.

---

## 1. Diagrama de Clases UML del Backend

El diagrama de clases presenta la jerarquía generada por el compilador `slice2java` a partir de `BookingService.ice`, así como su implementación concreta en Java dentro de `co.icesi.booking.server`.

```mermaid
classDiagram
    direction TB

    class BookingService {
        <<interface>>
        +getEventInfo(Current current) EventInfo
        +getAllSeats(Current current) Seat[]
        +getSeatsByZone(SeatZone zone, Current current) Seat[]
        +getSeat(String seatId, Current current) Seat
        +lockSeat(String seatId, String clientId, Current current) LockResult
        +releaseSeat(String seatId, String clientId, Current current) boolean
        +confirmBooking(String[] seatIds, String clientId, String name, String email, Current current) BookingResult
        +getMyLockedSeats(String clientId, Current current) Seat[]
        +getMyBookings(String clientId, Current current) BookingRecord[]
        +resetSeats(Current current) void
    }

    class BookingServiceImpl {
        -long DEFAULT_LOCK_DURATION_SECONDS$
        -Object lock
        -EventInfo eventInfo
        -Map~String, Seat~ seatsMap
        -List~BookingRecord~ bookingsList
        +BookingServiceImpl()
        -initSeats() void
        -createSeatsForZone(String row, int startNum, int endNum, SeatZone zone, double price) void
        -isLockExpired(Seat seat, long now) boolean
        -releaseExpiredLocks() void
        -updateEventCounters() void
        -copySeat(Seat seat) Seat
        -copyEventInfo() EventInfo
        -copyBookingRecord(BookingRecord record) BookingRecord
        -isValidEmail(String email) boolean
        -generateBookingCode() String
        +getEventInfo(Current current) EventInfo
        +getAllSeats(Current current) Seat[]
        +getSeatsByZone(SeatZone zone, Current current) Seat[]
        +getSeat(String seatId, Current current) Seat
        +lockSeat(String seatId, String clientId, Current current) LockResult
        +releaseSeat(String seatId, String clientId, Current current) boolean
        +confirmBooking(String[] seatIds, String clientId, String name, String email, Current current) BookingResult
        +getMyLockedSeats(String clientId, Current current) Seat[]
        +getMyBookings(String clientId, Current current) BookingRecord[]
        +resetSeats(Current current) void
    }

    class BookingServerApp {
        +int DEFAULT_PORT$
        +String SERVICE_IDENTITY$
        +main(String[] args)$ void
        -printNetworkInterfaces(int tcpPort, int wsPort)$ void
    }

    class BookingClientApp {
        +String DEFAULT_HOST$
        +int DEFAULT_PORT$
        +String SERVICE_IDENTITY$
        +main(String[] args)$ void
        +runConcurrencyTest(BookingServicePrx service, String seatId)$ void
    }

    class Seat {
        +String id
        +SeatZone zone
        +String row
        +int number
        +double price
        +SeatState state
        +String lockedByClientId
        +long lockTimestamp
        +long lockDurationSeconds
        +clone() Seat
    }

    class EventInfo {
        +String id
        +String name
        +String date
        +String venue
        +int totalSeats
        +int availableSeats
        +int lockedSeats
        +int bookedSeats
        +double vipPrice
        +double plateaPrice
        +double generalPrice
    }

    class BookingRecord {
        +String bookingCode
        +String eventId
        +String clientId
        +String customerName
        +String customerEmail
        +String[] seatIds
        +double totalAmount
        +long timestamp
    }

    class LockResult {
        +boolean success
        +String seatId
        +String message
        +long expiresAt
    }

    class BookingResult {
        +boolean success
        +String bookingCode
        +String message
        +String[] seatIds
        +double totalAmount
        +long timestamp
    }

    BookingService <|.. BookingServiceImpl : implements
    BookingServerApp ..> BookingServiceImpl : creates and registers
    BookingClientApp ..> BookingService : invokes via Proxy
    BookingServiceImpl *-- Seat : contains 90
    BookingServiceImpl *-- BookingRecord : contains history
    BookingServiceImpl *-- EventInfo : maintains metadata
    BookingServiceImpl ..> LockResult : returns
    BookingServiceImpl ..> BookingResult : returns
```

---

## 2. Modelo de Concurrencia y Thread-Safety

ZeroC Ice despacha cada solicitud RPC entrante en un hilo independiente extraído de su **ThreadPool** (configurado entre 10 y 100 hilos en `BookingServerApp`). Para garantizar exclusión mutua estricta sin condiciones de carrera:

1. **Monitor Único Privado (`lock`):** Todas las operaciones que leen o mutan el inventario (`seatsMap`, `bookingsList`, `eventInfo`) están encapsuladas en un bloque `synchronized (lock)`.
2. **Copias Defensivas (`copySeat`, `copyBookingRecord`):** Ice serializa los resultados fuera del bloque sincronizado. Se realizan clones defensivos antes de liberar el cerrojo para evitar carreras durante la serialización en red.
3. **Liberación Pasiva de Bloqueos (`releaseExpiredLocks`):** Al inicio de cada operación sincronizada, el servidor evalúa timestamps y devuelve al estado `AVAILABLE` cualquier asiento cuyo bloqueo de 90 segundos haya expirado.

```mermaid
flowchart TD
    subgraph IceThreadPool ["ZeroC Ice ThreadPool (10 - 100 Workers)"]
        T1["Hilo Solicitud #1"]
        T2["Hilo Solicitud #2"]
        TN["Hilo Solicitud #N"]
    end

    subgraph CriticalSection ["Sección Crítica: synchronized (lock)"]
        direction TB
        Step1["1. releaseExpiredLocks()<br>Libera pasivamente bloqueos vencidos"]
        Step2["2. Operación de Negocio<br>(lockSeat / confirmBooking / etc.)"]
        Step3["3. Copia Defensiva<br>Clonar objetos antes de salir del monitor"]
    end

    subgraph StateStorage ["Memoria Principal Protegida"]
        Seats[("seatsMap<br>90 Sillas")]
        Bookings[("bookingsList<br>Historial")]
        Counters[("eventInfo<br>Contadores")]
    end

    T1 -->|Intenta entrar| CriticalSection
    T2 -.->|Espera en cola del monitor| CriticalSection
    TN -.->|Espera en cola del monitor| CriticalSection

    Step1 --> Step2
    Step2 <--> StateStorage
    Step2 --> Step3
    Step3 -->|Retorna copia defensiva| T1
```

---

## 3. Flujogramas de Métodos Críticos del Backend

### 3.1 Flujo de `lockSeat(seatId, clientId)`

```mermaid
flowchart TD
    StartLock([Entrada a lockSeat]) --> EnterSync[Adquirir monitor: synchronized lock]
    EnterSync --> CleanExpired[releaseExpiredLocks: purgar bloqueos expirados]
    CleanExpired --> FindSeat{¿Existe seatId en seatsMap?}

    FindSeat -->|No| ErrNotFound[Lanzar SeatNotFoundException]
    FindSeat -->|Sí| CheckOwner{¿Está LOCKED por el MISMO clientId?}

    CheckOwner -->|Sí| RenewLock[Renovar timestamp a System.currentTimeMillis<br>Restablecer duración a 90s]
    CheckOwner -->|No| CheckAvail{¿Estado == AVAILABLE?}

    CheckAvail -->|No| ErrNotAvail[Lanzar SeatNotAvailableException<br>Silla ya bloqueada o vendida]
    CheckAvail -->|Sí| ApplyLock[Simular latencia de E/S 25ms<br>seat.state = LOCKED<br>seat.lockedByClientId = clientId<br>seat.lockTimestamp = now]

    RenewLock --> CalcExpires[expiresAt = lockTimestamp + 90000ms]
    ApplyLock --> CalcExpires

    CalcExpires --> RetSuccess[Retornar LockResult success=true]
    RetSuccess --> ExitSync[Liberar monitor]
    ErrNotFound --> ExitSync
    ErrNotAvail --> ExitSync
```

### 3.2 Flujo Atómico de `confirmBooking(seatIds, clientId, name, email)`

Implementa la política transaccional de **todo-o-nada**: si una sola de las sillas falla las validaciones, ninguna es vendida y el inventario permanece intacto.

```mermaid
flowchart TD
    StartTx([Entrada a confirmBooking]) --> ValidateInputs{¿Datos básicos válidos?<br>seatIds no vacío, name y email válidos}
    ValidateInputs -->|No| ErrInvalid[Lanzar InvalidBookingException]

    ValidateInputs -->|Sí| EnterSync[Adquirir monitor: synchronized lock]
    EnterSync --> LoopSeats[Iterar cada seatId en seatIds]

    LoopSeats --> CheckExists{¿Silla existe?}
    CheckExists -->|No| ThrowRollback[Lanzar SeatNotFoundException]

    CheckExists -->|Sí| CheckSold{¿Está BOOKED?}
    CheckSold -->|Sí| ThrowRollback2[Lanzar BookingException: ya vendida]

    CheckSold -->|No| CheckLocked{¿Está LOCKED por este clientId?}
    CheckLocked -->|No| ThrowRollback3[Lanzar BookingException: no es el dueño]

    CheckLocked -->|Sí| CheckExpired{¿Bloqueo expiró?}
    CheckExpired -->|Sí| ThrowRollback4[Lanzar LockExpiredException]

    CheckExpired -->|No| Accumulate[Sumar precio al total y acumular silla en lista validada]
    Accumulate --> MoreSeats{¿Faltan sillas por validar?}
    MoreSeats -->|Sí| LoopSeats

    MoreSeats -->|No| ApplyTx[<b>Mutación Atómica:</b><br>Para cada silla validada:<br>state = BOOKED<br>Generar bookingCode RES-XXXXXX<br>Crear BookingRecord en bookingsList]

    ApplyTx --> RetResult[Retornar BookingResult success=true con código y total]
    RetResult --> ExitSync[Liberar monitor]

    ThrowRollback --> ExitSync
    ThrowRollback2 --> ExitSync
    ThrowRollback3 --> ExitSync
    ThrowRollback4 --> ExitSync
    ErrInvalid --> EndTx([Fin])
    ExitSync --> EndTx
```
