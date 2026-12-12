package co.icesi.booking.server;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertNull;
import static org.junit.Assert.assertTrue;
import static org.junit.Assert.fail;

import java.util.concurrent.CountDownLatch;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicInteger;
import java.util.concurrent.atomic.AtomicReference;

import org.junit.Test;

import BookingApp.BookingException;
import BookingApp.BookingRecord;
import BookingApp.BookingResult;
import BookingApp.EventInfo;
import BookingApp.InvalidBookingException;
import BookingApp.Seat;
import BookingApp.SeatNotAvailableException;
import BookingApp.SeatState;

// pruebas de concurrencia: revisan que el servidor sea seguro con varios hilos
public class BookingServiceImplConcurrencyTest {

    private static final int THREADS = 10; // cantidad de hilos que se usan en las pruebas

    // prueba que solo un hilo pueda bloquear la misma silla
    @Test
    public void onlyOneThreadLocksTheSameSeat() throws Exception {
        final BookingServiceImpl service = new BookingServiceImpl();
        final ExecutorService pool = Executors.newFixedThreadPool(THREADS);
        // candado para que todos los hilos arranquen juntos
        final CountDownLatch start = new CountDownLatch(1);
        // candado para esperar a que todos terminen
        final CountDownLatch done = new CountDownLatch(THREADS);
        // contadores de exitos y rechazos
        final AtomicInteger successes = new AtomicInteger();
        final AtomicInteger rejections = new AtomicInteger();
        // guarda la primera excepcion inesperada que ocurra
        final AtomicReference<Throwable> unexpected = new AtomicReference<>();

        for (int i = 0; i < THREADS; i++) {
            final String clientId = "THREAD-" + i;
            pool.submit(() -> {
                try {
                    start.await();
                    // todos intentan bloquear la silla A-1 al mismo tiempo
                    service.lockSeat("A-1", clientId, null);
                    successes.incrementAndGet();
                } catch (SeatNotAvailableException expected) {
                    // los que pierden deben recibir esta excepcion
                    rejections.incrementAndGet();
                } catch (Throwable t) {
                    unexpected.compareAndSet(null, t);
                } finally {
                    done.countDown();
                }
            });
        }

        start.countDown();
        assertTrue("Los hilos no terminaron a tiempo", done.await(10, TimeUnit.SECONDS));
        pool.shutdownNow();

        // al final debe haber exactamente 1 exito y 9 rechazos
        assertNull("Excepción inesperada: " + unexpected.get(), unexpected.get());
        assertEquals("Solo un hilo debe ganar el bloqueo", 1, successes.get());
        assertEquals("Los otros nueve deben ser rechazados", 9, rejections.get());
    }

    // prueba que solo el dueño del bloqueo pueda confirmar la compra
    @Test
    public void onlyTheLockOwnerCanConfirmTheBooking() throws Exception {
        final BookingServiceImpl service = new BookingServiceImpl();
        // el cliente OWNER bloquea la silla B-1
        service.lockSeat("B-1", "OWNER", null);

        final ExecutorService pool = Executors.newFixedThreadPool(2);
        final CountDownLatch start = new CountDownLatch(1);
        final CountDownLatch done = new CountDownLatch(2);
        final AtomicInteger successes = new AtomicInteger();
        final AtomicInteger rejections = new AtomicInteger();
        final AtomicReference<Throwable> unexpected = new AtomicReference<>();

        // hilo del dueño: intenta confirmar la compra
        Runnable confirmOwner = () -> {
            try {
                start.await();
                BookingResult result = service.confirmBooking(
                        new String[]{"B-1"}, "OWNER", "Ana Perez", "ana@icesi.edu.co", null);
                if (result.success) {
                    successes.incrementAndGet();
                }
            } catch (Throwable t) {
                unexpected.compareAndSet(null, t);
            } finally {
                done.countDown();
            }
        };

        // hilo intruso: intenta comprar la silla de otro cliente
        Runnable confirmIntruder = () -> {
            try {
                start.await();
                service.confirmBooking(
                        new String[]{"B-1"}, "INTRUDER", "Luis Gomez", "luis@icesi.edu.co", null);
                successes.incrementAndGet();
            } catch (BookingException expected) {
                // el servidor debe rechazar al intruso
                rejections.incrementAndGet();
            } catch (Throwable t) {
                unexpected.compareAndSet(null, t);
            } finally {
                done.countDown();
            }
        };

        pool.submit(confirmOwner);
        pool.submit(confirmIntruder);
        start.countDown();
        assertTrue("Las confirmaciones no terminaron a tiempo", done.await(10, TimeUnit.SECONDS));
        pool.shutdownNow();

        // solo el dueño compra y el intruso queda rechazado
        assertNull("Excepción inesperada: " + unexpected.get(), unexpected.get());
        assertEquals("Solo el dueño del bloqueo debe comprar", 1, successes.get());
        assertEquals("El intruso debe ser rechazado", 1, rejections.get());
    }

    // una silla libre (sin bloqueo) no se puede confirmar
    @Test
    public void confirmBookingRejectsAnAvailableSeat() throws Exception {
        BookingServiceImpl service = new BookingServiceImpl();
        try {
            service.confirmBooking(
                    new String[]{"C-1"}, "CLIENT-1", "Ana Perez", "ana@icesi.edu.co", null);
            fail("Se esperaba InvalidBookingException para una silla sin bloqueo");
        } catch (InvalidBookingException expected) {
            // revisa que el mensaje hable del bloqueo
            assertTrue(expected.reason.contains("bloqueo vigente"));
        }
    }

    // no se permiten ids repetidos en la misma compra
    @Test
    public void confirmBookingRejectsDuplicateSeatIds() throws Exception {
        BookingServiceImpl service = new BookingServiceImpl();
        service.lockSeat("A-2", "CLIENT-1", null);

        try {
            service.confirmBooking(
                    new String[]{"A-2", "A-2"}, "CLIENT-1", "Ana Perez", "ana@icesi.edu.co", null);
            fail("Se esperaba InvalidBookingException por sillas duplicadas");
        } catch (InvalidBookingException expected) {
            assertTrue(expected.reason.contains("duplicadas"));
        }

        // la silla debe seguir bloqueada porque la compra no se hizo
        Seat seat = service.getSeat("A-2", null);
        assertEquals("La silla no debe mutar si la validación falla", SeatState.LOCKED, seat.state);
    }

    // un correo mal escrito no deja confirmar la reserva
    @Test
    public void confirmBookingRejectsAnInvalidEmail() throws Exception {
        BookingServiceImpl service = new BookingServiceImpl();
        service.lockSeat("A-4", "CLIENT-1", null);

        try {
            service.confirmBooking(
                    new String[]{"A-4"}, "CLIENT-1", "Ana Perez", "ana@icesi", null);
            fail("Se esperaba InvalidBookingException para un correo sin dominio válido");
        } catch (InvalidBookingException expected) {
            assertTrue(expected.reason.contains("correo"));
        }
    }

    // el codigo de reserva debe tener 6 caracteres y no repetirse
    @Test
    public void bookingCodeUsesSixCharactersAndIsUnique() throws Exception {
        BookingServiceImpl service = new BookingServiceImpl();
        // primera reserva
        service.lockSeat("A-5", "CLIENT-1", null);
        BookingResult first = service.confirmBooking(
                new String[]{"A-5"}, "CLIENT-1", "Ana Perez", "ana@icesi.edu.co", null);

        // segunda reserva con otro cliente
        service.lockSeat("A-6", "CLIENT-2", null);
        BookingResult second = service.confirmBooking(
                new String[]{"A-6"}, "CLIENT-2", "Luis Gomez", "luis@icesi.edu.co", null);

        // los dos codigos deben cumplir el formato RES-XXXXXX
        assertTrue("Código inválido: " + first.bookingCode, first.bookingCode.matches("^RES-[A-Z0-9]{6}$"));
        assertTrue("Código inválido: " + second.bookingCode, second.bookingCode.matches("^RES-[A-Z0-9]{6}$"));
        assertTrue("Los códigos deben ser únicos", !first.bookingCode.equals(second.bookingCode));
    }

    // leer las sillas mientras se reinicia el inventario no debe fallar
    @Test
    public void readingSeatsWhileResettingDoesNotThrowConcurrentModification() throws Exception {
        final BookingServiceImpl service = new BookingServiceImpl();
        final ExecutorService pool = Executors.newFixedThreadPool(2);
        final CountDownLatch start = new CountDownLatch(1);
        final AtomicReference<Throwable> failure = new AtomicReference<>();

        // hilo que solo lee sillas e informacion del evento
        Future<?> reader = pool.submit(() -> {
            try {
                start.await();
                for (int i = 0; i < 1000; i++) {
                    service.getAllSeats(null);
                    service.getEventInfo(null);
                }
            } catch (Throwable t) {
                failure.compareAndSet(null, t);
            }
        });

        // hilo que reinicia el inventario varias veces al mismo tiempo
        Future<?> resetter = pool.submit(() -> {
            try {
                start.await();
                for (int i = 0; i < 100; i++) {
                    service.resetSeats(null);
                }
            } catch (Throwable t) {
                failure.compareAndSet(null, t);
            }
        });

        start.countDown();
        reader.get(20, TimeUnit.SECONDS);
        resetter.get(20, TimeUnit.SECONDS);
        pool.shutdownNow();

        assertNull("Lectura concurrente falló: " + failure.get(), failure.get());
    }

    // cambiar una silla devuelta no debe cambiar la silla guardada en el servidor
    @Test
    public void getAllSeatsReturnsDefensiveCopies() throws Exception {
        BookingServiceImpl service = new BookingServiceImpl();

        Seat[] firstRead = service.getAllSeats(null);
        // modifica la copia que recibio el cliente
        firstRead[0].state = SeatState.BOOKED;
        firstRead[0].lockedByClientId = "MUTATED-OUTSIDE";

        // la silla real debe seguir igual
        Seat fresh = service.getSeat(firstRead[0].id, null);
        assertEquals(SeatState.AVAILABLE, fresh.state);
        assertEquals("", fresh.lockedByClientId);
    }

    // cambiar los contadores devueltos no debe afectar al servidor
    @Test
    public void getEventInfoReturnsADefensiveCopy() throws Exception {
        BookingServiceImpl service = new BookingServiceImpl();
        EventInfo firstRead = service.getEventInfo(null);
        int available = firstRead.availableSeats;

        firstRead.availableSeats = -999;
        assertEquals(available, service.getEventInfo(null).availableSeats);
    }

    // cambiar una reserva devuelta no debe afectar el historial real
    @Test
    public void getMyBookingsReturnsDefensiveCopies() throws Exception {
        BookingServiceImpl service = new BookingServiceImpl();
        service.lockSeat("A-3", "CLIENT-1", null);
        service.confirmBooking(
                new String[]{"A-3"}, "CLIENT-1", "Ana Perez", "ana@icesi.edu.co", null);

        BookingRecord[] firstRead = service.getMyBookings("CLIENT-1", null);
        assertEquals(1, firstRead.length);
        firstRead[0].seatIds[0] = "MUTATED";

        // el servidor sigue teniendo la silla original
        assertEquals("A-3", service.getMyBookings("CLIENT-1", null)[0].seatIds[0]);
    }
}
