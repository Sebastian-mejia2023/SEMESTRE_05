// Estado global compartido de la aplicación.
// Es un objeto mutable único (singleton por módulo): el controller lo actualiza
// y cada componente lo lee al renderizar. Sin store ni event bus.

// Genera (una sola vez por sesión) el identificador de este navegador.
// Se persiste en sessionStorage para que las consultas RPC usen siempre el mismo clientId.
export function getClientId() {
    let id = sessionStorage.getItem("arena-client-id");
    if (!id) {
        id = "WEB-" + Math.random().toString(36).substring(2, 9).toUpperCase();
        sessionStorage.setItem("arena-client-id", id);
    }
    return id;
}

// Estado de la sesión actual. Solo el controller muta estos campos.
export const state = {
    clientId: getClientId(),
    connection: "connecting", // "connecting" | "online" | "offline"
    event: null,              // EventInfo del backend (null hasta el primer refresh)
    seats: [],                // inventario completo de sillas
    locked: [],               // sillas retenidas por este cliente
    bookings: [],             // reservas confirmadas de este cliente
    isBusy: false             // bloquea acciones mientras una RPC está en vuelo
};
