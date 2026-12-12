// contrato del servicio: aqui se define todo lo que el cliente y el servidor comparten
module BookingApp {

    // zonas del auditorio (cada una tiene su precio)
    enum SeatZone {
        ZONEVIP,
        ZONEPLATEA,
        ZONEGENERAL
    };

    // estados posibles de una silla
    enum SeatState {
        AVAILABLE, // libre
        LOCKED, // bloqueada temporalmente
        BOOKED // vendida
    };

    // datos de una silla
    struct Seat {
        string id;
        SeatZone zone;
        string row;
        int number;
        double price;
        SeatState state;
        string lockedByClientId;
        long lockTimestamp;
        long lockDurationSeconds;
    };

    // listas que se pueden enviar entre cliente y servidor
    sequence<Seat> SeatList;
    sequence<string> StringSeq;

    // informacion general del evento y contadores de sillas
    struct EventInfo {
        string id;
        string name;
        string date;
        string venue;
        int totalSeats;
        int availableSeats;
        int lockedSeats;
        int bookedSeats;
        double vipPrice;
        double plateaPrice;
        double generalPrice;
    };

    // datos de una reserva confirmada (queda en el historial)
    struct BookingRecord {
        string bookingCode;
        string eventId;
        string clientId;
        string customerName;
        string customerEmail;
        StringSeq seatIds;
        double totalAmount;
        long timestamp;
    };

    // lista de reservas
    sequence<BookingRecord> BookingList;

    // respuesta que se devuelve al bloquear una silla
    struct LockResult {
        bool success;
        string seatId;
        string message;
        long expiresAt;
    };

    // lista de resultados de bloqueo
    sequence<LockResult> LockResultList;

    // respuesta que se devuelve al confirmar una compra
    struct BookingResult {
        bool success;
        string bookingCode;
        string message;
        StringSeq seatIds;
        double totalAmount;
        long timestamp;
    };

    // error general del servicio, lleva el motivo en "reason"
    exception BookingException {
        string reason;
    };

    // errores especificos que heredan del error general
    exception SeatNotFoundException extends BookingException {}; // la silla no existe
    exception SeatNotAvailableException extends BookingException {}; // la silla ya esta ocupada
    exception LockExpiredException extends BookingException {}; // el bloqueo vencio
    exception InvalidBookingException extends BookingException {}; // datos de la reserva invalidos

    // metodos que el servidor ofrece al cliente
    interface BookingService {
        // consultar informacion del evento
        EventInfo getEventInfo();
        // consultar todas las sillas o solo las de una zona
        SeatList getAllSeats();
        SeatList getSeatsByZone(SeatZone zone);
        // consultar una silla por su id
        Seat getSeat(string seatId) throws SeatNotFoundException;

        // Bloqueo temporal de una silla para proceso de compra (90 seg)
        LockResult lockSeat(string seatId, string clientId) throws SeatNotFoundException, SeatNotAvailableException;
        
        // Liberación manual de bloqueo
        bool releaseSeat(string seatId, string clientId) throws SeatNotFoundException;

        // Confirmación y compra de las sillas bloqueadas
        BookingResult confirmBooking(StringSeq seatIds, string clientId, string customerName, string customerEmail) throws InvalidBookingException, BookingException;

        // Consultas por cliente
        // sillas que ese cliente tiene bloqueadas
        SeatList getMyLockedSeats(string clientId);
        // reservas confirmadas de ese cliente
        BookingList getMyBookings(string clientId);

        // Utilidad de reinicio para pruebas de laboratorio
        // vuelve a dejar todas las sillas libres y borra las reservas
        void resetSeats();
    };

};
