// Punto de entrada de la aplicación.
// Solo carga los estilos globales y arranca el controller; la lógica
// está repartida en components/ (UI) y controller.js (datos y acciones).
import "./styles/main.css";
import "./styles/seat-map.css";

import { start } from "./controller.js";

start();
