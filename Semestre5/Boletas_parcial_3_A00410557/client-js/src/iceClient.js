// Cliente RPC Ice sobre WebSocket
import iceModule from "ice";
import generated from "./generated/BookingService.js";

const { Ice } = iceModule;
const { BookingApp } = generated;
const WS_PORT = 10002;

let communicator = null;
let service = null;

// Obtiene la URL del endpoint WebSocket
export function getEndpoint() {
    const host = new URLSearchParams(window.location.search).get("host") || window.location.hostname || "localhost";
    return `ws://${host}:${WS_PORT}`;
}

// Inicializa la conexión Ice y obtiene el proxy remoto
async function getService() {
    if (service) return service;
    if (!communicator) {
        communicator = Ice.initialize();
    }
    const host = new URLSearchParams(window.location.search).get("host") || window.location.hostname || "localhost";
    const proxy = communicator.stringToProxy(`BookingService:ws -h ${host} -p ${WS_PORT}`);
    service = await BookingApp.BookingServicePrx.checkedCast(proxy);
    if (!service) throw new Error("No se pudo obtener el proxy del servicio");
    return service;
}

// Helpers para normalizar números y enums de Ice
const toNum = (v) => (v && typeof v.toNumber === "function" ? v.toNumber() : Number(v) || 0);
const toStr = (e) => (e && e.name ? e.name : String(e || ""));

// Normaliza un objeto Seat
const mapSeat = (seat) => ({
    id: seat.id,
    zone: toStr(seat.zone),
    row: seat.row,
    number: seat.number,
    price: Number(seat.price),
    state: toStr(seat.state),
    lockedByClientId: seat.lockedByClientId || "",
    lockTimestamp: toNum(seat.lockTimestamp),
    lockDurationSeconds: toNum(seat.lockDurationSeconds)
});

// Consulta al backend la información general del concierto y contadores de ocupación
export async function getEventInfo() {
    const s = await getService();
    const e = await s.getEventInfo();
    return {
        name: e.name, date: e.date, venue: e.venue,
        totalSeats: e.totalSeats, availableSeats: e.availableSeats,
        lockedSeats: e.lockedSeats, bookedSeats: e.bookedSeats,
        vipPrice: Number(e.vipPrice), plateaPrice: Number(e.plateaPrice), generalPrice: Number(e.generalPrice)
    };
}

// Obtiene el inventario completo de las 90 sillas con sus estados normalizados
export async function getAllSeats() {
    const s = await getService();
    const list = await s.getAllSeats();
    return Array.from(list || []).map(mapSeat);
}

// Retorna las sillas retenidas activas asociadas al identificador del cliente
export async function getMyLockedSeats(clientId) {
    const s = await getService();
    const list = await s.getMyLockedSeats(clientId);
    return Array.from(list || []).map(mapSeat);
}

// Consulta el historial de compras confirmadas emitidas por este cliente
export async function getMyBookings(clientId) {
    const s = await getService();
    const list = await s.getMyBookings(clientId);
    return Array.from(list || []).map(b => ({
        bookingCode: b.bookingCode,
        seatIds: Array.from(b.seatIds || []),
        totalAmount: Number(b.totalAmount),
        timestamp: toNum(b.timestamp)
    }));
}

// Solicita el bloqueo temporal de 90 segundos para una silla disponible
export async function lockSeat(seatId, clientId) {
    const s = await getService();
    return await s.lockSeat(seatId, clientId);
}

// Libera voluntariamente el bloqueo temporal de una silla antes de expirar
export async function releaseSeat(seatId, clientId) {
    const s = await getService();
    return Boolean(await s.releaseSeat(seatId, clientId));
}

// Confirma de forma atómica la compra de las sillas retenidas y genera el código RES-XXXXXX
export async function confirmBooking(seatIds, clientId, name, email) {
    const s = await getService();
    const res = await s.confirmBooking(Array.from(seatIds), clientId, name, email);
    return {
        bookingCode: res.bookingCode,
        message: res.message,
        seatIds: Array.from(res.seatIds || []),
        totalAmount: Number(res.totalAmount)
    };
}

// Cierra y reinicia el comunicador si hay error de red
export async function resetConnection() {
    const comm = communicator;
    communicator = null;
    service = null;
    if (comm) {
        try { await comm.destroy(); } catch (_) {}
    }
}
