// Componente del temporizador de retención (cuenta regresiva de 90 s).
import { state } from "../state.js";
import "../styles/timer.css";

// Dibuja el tiempo restante del bloqueo más próximo a expirar.
// Se refresca desde el controller con setInterval (cada 500 ms).
// Pasa a modo "urgente" (rojo) cuando quedan 10 s o menos.
export function render() {
    const timerPanel = document.getElementById("timer");
    const timerLabel = document.getElementById("timer-label");
    const timerClock = document.getElementById("timer-clock");
    const timerFill = document.getElementById("timer-fill");

    if (state.locked.length === 0) {
        timerLabel.textContent = "Sin retenciones activas";
        timerClock.textContent = "—:—";
        timerFill.style.width = "0%";
        timerPanel.classList.remove("timer--urgent");
        return;
    }

    // Busca la silla con expiración más próxima entre las retenidas
    let earliest = null;
    for (const seat of state.locked) {
        const duration = (seat.lockDurationSeconds || 90) * 1000;
        const expireAt = (seat.lockTimestamp || Date.now()) + duration;
        if (!earliest || expireAt < earliest.expireAt) {
            earliest = { seat, expireAt, duration };
        }
    }

    const msLeft = Math.max(0, earliest.expireAt - Date.now());
    const totalSec = Math.ceil(msLeft / 1000);
    const mins = String(Math.floor(totalSec / 60)).padStart(2, "0");
    const secs = String(totalSec % 60).padStart(2, "0");
    const percent = Math.max(0, Math.min(100, (msLeft / earliest.duration) * 100));

    timerLabel.textContent = `Próxima expiración: silla ${earliest.seat.id}${state.locked.length > 1 ? ` · ${state.locked.length} retenidas` : ""}`;
    timerClock.textContent = `${mins}:${secs}`;
    timerFill.style.width = `${percent}%`;
    timerPanel.classList.toggle("timer--urgent", msLeft <= 10000);
}
