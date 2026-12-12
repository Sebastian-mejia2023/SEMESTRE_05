package co.icesi.booking.server;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;

import com.zeroc.Ice.Current;

import BookingApp.BookingException;
import BookingApp.BookingRecord;
import BookingApp.BookingResult;
import BookingApp.BookingService;
import BookingApp.EventInfo;
import BookingApp.InvalidBookingException;
import BookingApp.LockExpiredException;
import BookingApp.LockResult;
import BookingApp.Seat;
import BookingApp.SeatNotAvailableException;
import BookingApp.SeatNotFoundException;
import BookingApp.SeatState;
import BookingApp.SeatZone;

// implementacion real del servicio: guarda las sillas y las reservas en memoria
public class BookingServiceImpl implements BookingService {

    // tiempo que dura un bloqueo de silla (90 segundos)
    public static final long DEFAULT_LOCK_DURATION_SECONDS = 90;

    // Monitor único que protege todos los campos mutables del servicio.
    private final Object lock = new Object();
    // informacion general del evento (nombre, fecha, precios, contadores)
    private final EventInfo eventInfo;
    // mapa de sillas: la llave es el id (ej. "A-1") y el valor es la silla
    private final Map<String, Seat> seatsMap = new HashMap<>();
    // lista con todas las reservas confirmadas
    private final List<BookingRecord> bookingsList = new ArrayList<>();

    // constructor: crea la informacion del evento y llena el inventario de sillas
    public BookingServiceImpl() {
        this.eventInfo = new EventInfo(
                "EVT-2026-LIVE",
                "Concierto Icesi Live Rock & Pop 2026",
                "2026-11-28 20:00",
                "Auditorio Manuelita - Universidad Icesi",
                90, 90, 0, 0,
                120000.0, 75000.0, 45000.0
        );
        // se toma el candado para que nadie use las sillas mientras se crean
        synchronized (lock) {
            initSeats();
        }
    }

    // Debe invocarse con el monitor tomado.
    // borra todo y vuelve a crear las sillas y las reservas desde cero
    private void initSeats() {
        seatsMap.clear();
        bookingsList.clear();

        // filas A y B: zona VIP
        createSeatsForZone("A", 1, 10, SeatZone.ZONEVIP, 120000.0);
        createSeatsForZone("B", 1, 10, SeatZone.ZONEVIP, 120000.0);

        // filas C, D y E: zona Platea
        createSeatsForZone("C", 1, 10, SeatZone.ZONEPLATEA, 75000.0);
        createSeatsForZone("D", 1, 10, SeatZone.ZONEPLATEA, 75000.0);
        createSeatsForZone("E", 1, 10, SeatZone.ZONEPLATEA, 75000.0);

        // filas F, G, H e I: zona General
        createSeatsForZone("F", 1, 10, SeatZone.ZONEGENERAL, 45000.0);
        createSeatsForZone("G", 1, 10, SeatZone.ZONEGENERAL, 45000.0);
        createSeatsForZone("H", 1, 10, SeatZone.ZONEGENERAL, 45000.0);
        createSeatsForZone("I", 1, 10, SeatZone.ZONEGENERAL, 45000.0);

        // recalcula cuantas sillas hay disponibles, bloqueadas y vendidas
        updateEventCounters();
        System.out.printf("[INFO] Inventario inicializado con %d sillas en 3 zonas (VIP, Platea, General).%n", seatsMap.size());
    }

    // crea las sillas de una fila y una zona con su precio
    private void createSeatsForZone(String row, int startNum, int endNum, SeatZone zone, double price) {
        for (int num = startNum; num <= endNum; num++) {
            // arma el id de la silla, por ejemplo "A-1"
            String seatId = String.format("%s-%d", row, num);
            // crea la silla libre, sin dueño y sin bloqueo
            Seat seat = new Seat(
                    seatId,
                    zone,
                    row,
                    num,
                    price,
                    SeatState.AVAILABLE,
                    "",
                    0L,
                    DEFAULT_LOCK_DURATION_SECONDS
            );
            // guarda la silla en el mapa para encontrarla despues por su id
            seatsMap.put(seatId, seat);
        }
    }

    // Compara en milisegundos para que el bloqueo dure exactamente lo configurado.
    // dice si el bloqueo de una silla ya vencio
    private boolean isLockExpired(Seat seat, long now) {
        if (seat.state != SeatState.LOCKED) return false;
        return now - seat.lockTimestamp >= seat.lockDurationSeconds * 1000L;
    }

    // version corta que usa la hora actual del sistema
    private boolean isLockExpired(Seat seat) {
        return isLockExpired(seat, System.currentTimeMillis());
    }

    // Debe invocarse con el monitor tomado.
    // recorre las sillas y libera las que ya cumplieron su tiempo de bloqueo
    private void releaseExpiredLocks() {
        long now = System.currentTimeMillis();
        for (Seat seat : seatsMap.values()) {
            if (seat.state == SeatState.LOCKED && isLockExpired(seat, now)) {
                seat.state = SeatState.AVAILABLE;
                seat.lockedByClientId = "";
                seat.lockTimestamp = 0L;
            }
        }
    }

    // Debe invocarse con el monitor tomado.
    // cuenta las sillas por estado y actualiza los contadores del evento
    private void updateEventCounters() {
        int avail = 0;
        int locked = 0;
        int booked = 0;
        long now = System.currentTimeMillis();
        for (Seat s : seatsMap.values()) {
            // si esta vendida se cuenta como ocupada
            if (s.state == SeatState.BOOKED) {
                booked++;
            } else if (s.state == SeatState.LOCKED && !isLockExpired(s, now)) {
                // bloqueada y todavia vigente
                locked++;
            } else {
                // libre o con un bloqueo ya vencido
                avail++;
            }
        }
        // guarda los resultados en la informacion del evento
        eventInfo.totalSeats = seatsMap.size();
        eventInfo.availableSeats = avail;
        eventInfo.lockedSeats = locked;
        eventInfo.bookedSeats = booked;
    }

    // Copias defensivas: Ice serializa la respuesta después de liberar el monitor.
    // copia de una silla para no entregar el objeto real que esta guardado
    private Seat copySeat(Seat seat) {
        return seat.clone();
    }

    // copia de la informacion del evento
    private EventInfo copyEventInfo() {
        return new EventInfo(
                eventInfo.id,
                eventInfo.name,
                eventInfo.date,
                eventInfo.venue,
                eventInfo.totalSeats,
                eventInfo.availableSeats,
                eventInfo.lockedSeats,
                eventInfo.bookedSeats,
                eventInfo.vipPrice,
                eventInfo.plateaPrice,
                eventInfo.generalPrice
        );
    }

    // copia de una reserva confirmada
    private BookingRecord copyBookingRecord(BookingRecord record) {
        // copia tambien el arreglo de sillas para que no se pueda modificar por fuera
        String[] seatIds = record.seatIds == null ? new String[0] : record.seatIds.clone();
        return new BookingRecord(
                record.bookingCode,
                record.eventId,
                record.clientId,
                record.customerName,
                record.customerEmail,
                seatIds,
                record.totalAmount,
                record.timestamp
        );
    }

    // revisa que el correo tenga el formato basico (texto@texto.dominio)
    private boolean isValidEmail(String email) {
        return email != null && email.trim().matches("^[^\\s@]+@[^\\s@]+\\.[^\\s@]+$");
    }

    // genera un codigo unico de reserva con el formato RES-XXXXXX
    private String generateBookingCode() {
        String code;
        boolean duplicate;
        do {
            // toma 6 caracteres aleatorios y los pone en mayuscula
            code = "RES-" + UUID.randomUUID().toString().replace("-", "").substring(0, 6).toUpperCase();
            duplicate = false;
            // revisa que el codigo no exista ya en las reservas
            for (BookingRecord booking : bookingsList) {
                if (booking.bookingCode.equals(code)) {
                    duplicate = true;
                    break;
                }
            }
        } while (duplicate);
        return code;
    }

    // devuelve la informacion del evento con los contadores actualizados
    @Override
    public EventInfo getEventInfo(Current current) {
        synchronized (lock) {
            // primero libera bloqueos vencidos y recalcula los contadores
            releaseExpiredLocks();
            updateEventCounters();
            return copyEventInfo();
        }
    }

    // devuelve todas las sillas ordenadas por fila y numero
    @Override
    public Seat[] getAllSeats(Current current) {
        synchronized (lock) {
            releaseExpiredLocks();
            List<Seat> list = new ArrayList<>(seatsMap.size());
            for (Seat s : seatsMap.values()) {
                list.add(copySeat(s));
            }
            // ordena primero por fila y despues por numero de silla
            list.sort(Comparator.comparing((Seat s) -> s.row).thenComparingInt(s -> s.number));
            return list.toArray(new Seat[0]);
        }
    }

    // devuelve solo las sillas de una zona (VIP, Platea o General)
    @Override
    public Seat[] getSeatsByZone(SeatZone zone, Current current) {
        synchronized (lock) {
            releaseExpiredLocks();
            List<Seat> list = new ArrayList<>();
            for (Seat s : seatsMap.values()) {
                if (s.zone == zone) {
                    list.add(copySeat(s));
                }
            }
            list.sort(Comparator.comparing((Seat s) -> s.row).thenComparingInt(s -> s.number));
            return list.toArray(new Seat[0]);
        }
    }

    // busca una silla por su id y la devuelve
    @Override
    public Seat getSeat(String seatId, Current current) throws SeatNotFoundException {
        synchronized (lock) {
            releaseExpiredLocks();
            Seat seat = seatsMap.get(seatId);
            // si no existe lanza una excepcion que el cliente recibe
            if (seat == null) {
                throw new SeatNotFoundException("Silla no encontrada en inventario: " + seatId);
            }
            return copySeat(seat);
        }
    }

    // bloquea una silla durante 90 segundos para que el cliente pueda comprarla
    @Override
    public LockResult lockSeat(String seatId, String clientId, Current current)
            throws SeatNotFoundException, SeatNotAvailableException {

        // todo el bloqueo va sincronizado para que dos clientes no ganen la misma silla
        synchronized (lock) {
            releaseExpiredLocks();

            Seat seat = seatsMap.get(seatId);
            if (seat == null) {
                throw new SeatNotFoundException("Silla no encontrada: " + seatId);
            }

            if (seat.state == SeatState.LOCKED && clientId.equals(seat.lockedByClientId)) {
                // El mismo cliente renueva el bloqueo.
                seat.lockTimestamp = System.currentTimeMillis();
                seat.lockDurationSeconds = DEFAULT_LOCK_DURATION_SECONDS;
                long expiresAt = seat.lockTimestamp + (DEFAULT_LOCK_DURATION_SECONDS * 1000L);
                return new LockResult(true, seatId, "Bloqueo renovado con éxito.", expiresAt);
            }

            // si no esta libre no se puede bloquear
            if (seat.state != SeatState.AVAILABLE) {
                throw new SeatNotAvailableException(String.format(
                        "La silla %s ya no se encuentra disponible (Estado: %s).", seatId, seat.state));
            }

            // Simulación de latencia de red / I/O en base de datos (No remover).
            try {
                Thread.sleep(25);
            } catch (InterruptedException ignored) {
            }

            // marca la silla como bloqueada y guarda quien la tiene y desde cuando
            seat.state = SeatState.LOCKED;
            seat.lockedByClientId = clientId;
            seat.lockTimestamp = System.currentTimeMillis();
            seat.lockDurationSeconds = DEFAULT_LOCK_DURATION_SECONDS;

            // calcula la hora exacta en la que vence el bloqueo
            long expiresAt = seat.lockTimestamp + (DEFAULT_LOCK_DURATION_SECONDS * 1000L);
            System.out.printf("[LOCK-OK] Silla %s bloqueada exitosamente para cliente: %s (expira en %ds)%n",
                    seatId, clientId, DEFAULT_LOCK_DURATION_SECONDS);

            return new LockResult(true, seatId, "Silla bloqueada exitosamente.", expiresAt);
        }
    }

    // libera manualmente una silla que el mismo cliente tenia bloqueada
    @Override
    public boolean releaseSeat(String seatId, String clientId, Current current) throws SeatNotFoundException {
        synchronized (lock) {
            releaseExpiredLocks();

            Seat seat = seatsMap.get(seatId);
            if (seat == null) {
                throw new SeatNotFoundException("Silla no encontrada: " + seatId);
            }

            // solo el dueño del bloqueo puede liberarla
            if (seat.state == SeatState.LOCKED && clientId.equals(seat.lockedByClientId)) {
                seat.state = SeatState.AVAILABLE;
                seat.lockedByClientId = "";
                seat.lockTimestamp = 0L;
                System.out.printf("[RELEASE-OK] Silla %s liberada por cliente: %s%n", seatId, clientId);
                return true;
            }
            return false;
        }
    }

    // confirma la compra de las sillas que el cliente tiene bloqueadas
    @Override
    public BookingResult confirmBooking(String[] seatIds, String clientId, String customerName, String customerEmail, Current current)
            throws InvalidBookingException, BookingException {

        // valida los datos basicos antes de tocar el inventario
        if (seatIds == null || seatIds.length == 0) {
            throw new InvalidBookingException("Debe seleccionar al menos una silla para completar la reserva.");
        }
        if (customerName == null || customerName.trim().isEmpty()) {
            throw new InvalidBookingException("El nombre del comprador es obligatorio.");
        }
        if (!isValidEmail(customerEmail)) {
            throw new InvalidBookingException("El correo electrónico del comprador es inválido.");
        }

        synchronized (lock) {
            double totalAmount = 0.0;
            List<Seat> validatedSeats = new ArrayList<>();
            Set<String> uniqueSeatIds = new HashSet<>();

            // Validación completa antes de mutar: todo-o-nada.
            // si una sola silla falla, no se confirma ninguna
            for (String seatId : seatIds) {
                // evita ids vacios o repetidos en la misma compra
                if (seatId == null || !uniqueSeatIds.add(seatId)) {
                    throw new InvalidBookingException("No se permiten sillas duplicadas o vacías en la misma reserva: " + seatId);
                }

                Seat seat = seatsMap.get(seatId);
                if (seat == null) {
                    throw new SeatNotFoundException("Silla no existe: " + seatId);
                }
                // no se puede comprar una silla ya vendida
                if (seat.state == SeatState.BOOKED) {
                    throw new BookingException("La silla " + seatId + " ya fue vendida definitivamente.");
                }
                // debe estar bloqueada por este cliente
                if (seat.state != SeatState.LOCKED) {
                    throw new InvalidBookingException("La silla " + seatId + " no tiene un bloqueo vigente para este cliente.");
                }
                // el bloqueo no puede estar vencido
                if (isLockExpired(seat)) {
                    throw new LockExpiredException("El bloqueo temporal de la silla " + seatId + " ha expirado.");
                }
                // el bloqueo debe pertenecer al mismo cliente
                if (!clientId.equals(seat.lockedByClientId)) {
                    throw new BookingException("La silla " + seatId + " se encuentra bloqueada por otro comprador.");
                }

                // suma el precio al total de la reserva
                totalAmount += seat.price;
                validatedSeats.add(seat);
            }

            long now = System.currentTimeMillis();
            // marca todas las sillas como vendidas definitivamente
            for (Seat s : validatedSeats) {
                s.state = SeatState.BOOKED;
                s.lockedByClientId = clientId;
                s.lockTimestamp = 0L;
            }

            // crea el codigo unico de la reserva
            String bookingCode = generateBookingCode();

            // arma el registro que queda guardado en el historial
            BookingRecord record = new BookingRecord(
                    bookingCode,
                    eventInfo.id,
                    clientId,
                    customerName.trim(),
                    customerEmail.trim(),
                    seatIds.clone(),
                    totalAmount,
                    now
            );
            // guarda la reserva en la lista de reservas del servidor
            bookingsList.add(record);

            System.out.printf("[BOOKING-CONFIRMED] Código: %s | Cliente: %s (%s) | %d sillas | Total: $%,.0f COP%n",
                    bookingCode, customerName, clientId, seatIds.length, totalAmount);

            return new BookingResult(
                    true,
                    bookingCode,
                    "Reserva confirmada con éxito. Disfrute del evento.",
                    seatIds.clone(),
                    totalAmount,
                    now
            );
        }
    }

    // devuelve las sillas que tiene bloqueadas un cliente en este momento
    @Override
    public Seat[] getMyLockedSeats(String clientId, Current current) {
        synchronized (lock) {
            releaseExpiredLocks();
            List<Seat> list = new ArrayList<>();
            if (clientId != null && !clientId.isEmpty()) {
                for (Seat s : seatsMap.values()) {
                    // solo agrega las que estan bloqueadas por ese cliente
                    if (s.state == SeatState.LOCKED && clientId.equals(s.lockedByClientId)) {
                        list.add(copySeat(s));
                    }
                }
            }
            return list.toArray(new Seat[0]);
        }
    }

    // devuelve el historial de reservas confirmadas de un cliente
    @Override
    public BookingRecord[] getMyBookings(String clientId, Current current) {
        synchronized (lock) {
            List<BookingRecord> list = new ArrayList<>();
            if (clientId != null && !clientId.isEmpty()) {
                for (BookingRecord b : bookingsList) {
                    // solo agrega las reservas que pertenecen a ese cliente
                    if (clientId.equals(b.clientId)) {
                        list.add(copyBookingRecord(b));
                    }
                }
            }
            return list.toArray(new BookingRecord[0]);
        }
    }

    // reinicia todo el inventario y borra las reservas (se usa en las pruebas)
    @Override
    public void resetSeats(Current current) {
        synchronized (lock) {
            initSeats();
            System.out.println("[RESET] Inventario y reservas reiniciadas a estado de fábrica.");
        }
    }
}
