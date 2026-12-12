// Componente de estado de conexión: indicador del encabezado y panel de error.
import { state } from "../state.js";
import { getEndpoint } from "../iceClient.js";

// Dibuja el indicador de conexión (Online/Offline/Conectando) y muestra u
// oculta el panel de error con el endpoint WebSocket que intenta alcanzar.
export function render() {
    const statusEl = document.getElementById("connection-status");
    const errorPanel = document.getElementById("error-panel");
    const errorMessage = document.getElementById("error-message");

    const texts = {
        connecting: "Conectando...",
        online: "Online",
        offline: "Offline · reintentando"
    };
    statusEl.className = `status status--${state.connection}`;
    statusEl.textContent = texts[state.connection] || state.connection;

    const isOffline = state.connection === "offline";
    errorPanel.hidden = !isOffline;
    if (isOffline) {
        errorMessage.textContent = `No se pudo conectar con el servidor Ice en ${getEndpoint()}. Verifica que el servidor esté activo.`;
    }
}

// Registra el botón "Reintentar conexión" una sola vez.
// La acción concreta del reintento la inyecta el controller vía onRetry.
export function init({ onRetry }) {
    document.getElementById("retry-button").onclick = () => onRetry();
}
