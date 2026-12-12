// script que arranca todo el sistema: servidor Ice y cliente web juntos
const { spawn, spawnSync } = require("node:child_process");
const fs = require("node:fs");
const net = require("node:net");
const os = require("node:os");
const path = require("node:path");

// rutas principales del proyecto
const root = path.resolve(__dirname, "..");
const backendDir = path.join(root, "codigo_base");
const frontendDir = path.join(root, "client-js");
// detecta si se esta en Windows para usar los comandos correctos
const isWindows = process.platform === "win32";
const npmCommand = isWindows ? "npm.cmd" : "npm";
// guarda los procesos hijos para poder cerrarlos despues
const children = [];
let shuttingDown = false;

// busca la direccion IPv4 local para mostrarla en pantalla
function localAddress() {
    const interfaces = os.networkInterfaces();
    for (const entries of Object.values(interfaces)) {
        for (const entry of entries || []) {
            if (entry.family === "IPv4" && !entry.internal) {
                return entry.address;
            }
        }
    }
    return "localhost";
}

// revisa si un comando existe y responde
function commandExists(command, args, cwd) {
    const result = spawnSync(command, args, {
        cwd,
        stdio: "ignore",
        shell: isWindows
    });
    return result.status === 0;
}

// busca un ejecutable dentro del PATH del sistema
function findOnPath(command) {
    const pathValue = process.env.PATH || "";
    const extensions = isWindows ? (process.env.PATHEXT || ".EXE;.CMD;.BAT").split(";") : [""];
    for (const directory of pathValue.split(path.delimiter)) {
        if (!directory) {
            continue;
        }
        for (const extension of extensions) {
            const candidate = path.join(directory, command + extension);
            if (fs.existsSync(candidate)) {
                return candidate;
            }
        }
    }
    return null;
}

// revisa si una carpeta tiene el compilador slice2java y las definiciones .ice
function hasSliceCompiler(home) {
    if (!home) {
        return false;
    }
    const compiler = path.join(home, "bin", isWindows ? "slice2java.exe" : "slice2java");
    const sliceDir = path.join(home, "slice");
    const shareSliceDir = path.join(home, "share", "ice", "slice");
    return fs.existsSync(compiler) && (fs.existsSync(sliceDir) || fs.existsSync(shareSliceDir));
}

// busca donde esta instalado ZeroC Ice
function findIceHome() {
    const candidates = [];
    // primero usa la variable ICE_HOME si existe
    if (process.env.ICE_HOME) {
        candidates.push(process.env.ICE_HOME);
    }
    // tambien deduce la ruta desde el slice2java del PATH
    const compiler = findOnPath("slice2java");
    if (compiler) {
        let resolvedCompiler = compiler;
        try {
            resolvedCompiler = fs.realpathSync(compiler);
        } catch (ignored) {
        }
        candidates.push(path.dirname(path.dirname(resolvedCompiler)));
    }
    // y prueba rutas comunes de instalacion
    const home = process.env.HOME || process.env.USERPROFILE || "";
    if (home) {
        candidates.push(path.join(home, ".local", "opt", "zeroc-ice", "usr"));
        candidates.push(path.join(home, "zeroc-ice", "usr"));
    }
    candidates.push("/usr", "/usr/local", "/opt/zeroc-ice", "/opt/zeroc-ice/usr");
    // devuelve la primera que tenga todo lo necesario
    for (const candidate of candidates) {
        if (hasSliceCompiler(candidate)) {
            return path.resolve(candidate);
        }
    }
    return null;
}

// prepara las variables de entorno para que Java encuentre Ice
function iceEnvironment(iceHome) {
    const env = { ...process.env, ICE_HOME: iceHome };
    const bin = path.join(iceHome, "bin");
    const lib = path.join(iceHome, "lib");
    // agrega bin al PATH
    env.PATH = bin + path.delimiter + (env.PATH || "");
    if (!isWindows) {
        // en Linux y Mac agrega lib a la ruta de librerias
        const libraryVariable = process.platform === "darwin" ? "DYLD_LIBRARY_PATH" : "LD_LIBRARY_PATH";
        env[libraryVariable] = lib + path.delimiter + (env[libraryVariable] || "");
    }
    return env;
}

// revisa si un puerto esta libre intentando conectarse a el
function checkPortFree(port) {
    return new Promise((resolve) => {
        const socket = net.connect({ host: "127.0.0.1", port });
        // cierra el socket y devuelve si el puerto estaba libre
        const done = (free) => {
            socket.removeAllListeners();
            socket.destroy();
            resolve(free);
        };
        // si logra conectar es porque el puerto esta ocupado
        socket.once("connect", () => done(false));
        // si falla la conexion el puerto esta libre
        socket.once("error", () => done(true));
        socket.setTimeout(800, () => done(true));
    });
}

// espera hasta que un puerto quede abierto o hasta que se acabe el tiempo
function waitForPort(port, child, timeoutMs) {
    return new Promise((resolve, reject) => {
        const started = Date.now();
        let timer = null;
        let settled = false;

        // termina la espera con exito o con error
        const finish = (error) => {
            if (settled) {
                return;
            }
            settled = true;
            if (timer) {
                clearInterval(timer);
            }
            if (child) {
                child.off("exit", onExit);
            }
            if (error) {
                reject(error);
            } else {
                resolve();
            }
        };

        // si el proceso hijo se cae antes de abrir el puerto, falla
        const onExit = (code) => {
            finish(new Error("El proceso terminó con código " + code + " antes de abrir el puerto " + port + "."));
        };

        if (child) {
            child.once("exit", onExit);
        }

        // intenta conectarse al puerto cada 500 ms
        const attempt = () => {
            if (settled) {
                return;
            }
            if (Date.now() - started > timeoutMs) {
                finish(new Error("Tiempo de espera agotado esperando el puerto " + port + "."));
                return;
            }
            const socket = net.connect({ host: "127.0.0.1", port });
            socket.once("connect", () => {
                socket.destroy();
                finish();
            });
            socket.once("error", () => socket.destroy());
            socket.setTimeout(1000, () => socket.destroy());
        };

        timer = setInterval(attempt, 500);
        attempt();
    });
}

// cierra todos los procesos que arranco el script
function shutdown(exitCode) {
    // evita cerrar dos veces
    if (shuttingDown) {
        return;
    }
    shuttingDown = true;

    // recorre los procesos hijos y los termina
    for (const child of children) {
        if (!child || child.exitCode !== null) {
            continue;
        }
        if (isWindows) {
            // en Windows mata todo el arbol de procesos
            spawnSync("taskkill", ["/pid", String(child.pid), "/T", "/F"], { stdio: "ignore" });
        } else {
            // en Linux/Mac manda SIGINT al grupo de procesos
            try {
                process.kill(-child.pid, "SIGINT");
            } catch (ignored) {
                try {
                    child.kill("SIGINT");
                } catch (ignoredAgain) {
                }
            }
        }
    }

    // sale del script despues de un segundo
    setTimeout(() => process.exit(exitCode), 1000);
}

// muestra un error y cierra todo
function fail(message) {
    console.error("[ERROR] " + message);
    shutdown(1);
}

// arranca un proceso hijo y lo deja vigilado
function startProcess(command, args, cwd, env) {
    const child = spawn(command, args, {
        cwd,
        env: env || process.env,
        // muestra la salida del hijo en la misma consola
        stdio: "inherit",
        // en Linux/Mac crea un grupo propio para poder cerrarlo completo
        detached: !isWindows,
        shell: isWindows
    });

    // guarda el hijo en la lista
    children.push(child);
    // si el hijo se cae sin que lo hayamos cerrado, avisa y apaga todo
    child.on("exit", (code) => {
        if (!shuttingDown) {
            console.error("[ERROR] Un proceso del sistema se detuvo inesperadamente.");
            shutdown(code || 1);
        }
    });
    return child;
}

// asegura compatibilidad de webpack-dev-server con Node.js 18
function ensureNodeCompatibility() {
    const serverJs = path.join(frontendDir, "node_modules", "webpack-dev-server", "lib", "Server.js");
    if (!fs.existsSync(serverJs)) {
        return;
    }
    try {
        let content = fs.readFileSync(serverJs, "utf8");
        if (content.includes('import schema from "./options.json" with { type: "json" };')) {
            content = content.replace(
                'import schema from "./options.json" with { type: "json" };',
                '// Compatibilidad Node 18: carga directa de options.json\nconst schema = createRequire(import.meta.url)("./options.json");'
            );
            fs.writeFileSync(serverJs, content, "utf8");
        }
    } catch (ignored) {
    }
}

// funcion principal: revisa requisitos y arranca servidor y frontend
async function main() {
    // revisa que exista el wrapper de Gradle
    if (!fs.existsSync(path.join(backendDir, "gradlew")) && !fs.existsSync(path.join(backendDir, "gradlew.bat"))) {
        fail("No se encontró el wrapper de Gradle en codigo_base.");
        return;
    }
    // revisa que exista el proyecto del frontend
    if (!fs.existsSync(path.join(frontendDir, "package.json"))) {
        fail("No se encontró client-js/package.json.");
        return;
    }
    // revisa que Java este instalado
    if (!commandExists("java", ["-version"], root)) {
        fail("Java no está instalado o no está en el PATH. Instala JDK 17.");
        return;
    }
    // revisa que npm este instalado
    if (!commandExists(npmCommand, ["--version"], root)) {
        fail("npm no está instalado o no está en el PATH. Instala Node.js y npm.");
        return;
    }

    // busca ZeroC Ice
    const iceHome = findIceHome();
    if (!iceHome) {
        fail("No se encontró ZeroC Ice (slice2java). Instala Ice 3.7 o define ICE_HOME.");
        return;
    }

    // revisa que los puertos necesarios esten libres
    for (const port of [10000, 10002, 3000]) {
        if (!(await checkPortFree(port))) {
            fail("El puerto " + port + " ya está ocupado. Detén el proceso anterior e inténtalo de nuevo.");
            return;
        }
    }

    // si faltan las dependencias del frontend las instala
    if (!fs.existsSync(path.join(frontendDir, "node_modules"))) {
        console.log("[INFO] Instalando dependencias del frontend...");
        const result = spawnSync(npmCommand, ["install", "--no-audit", "--no-fund"], {
            cwd: frontendDir,
            stdio: "inherit",
            shell: isWindows
        });
        if (result.status !== 0) {
            fail("No se pudieron instalar las dependencias del frontend.");
            return;
        }
    }

    // asegura compatibilidad con Node.js 18 en webpack-dev-server
    ensureNodeCompatibility();

    // arranca el servidor Ice con Gradle
    console.log("[INFO] ZeroC Ice: " + iceHome);
    console.log("[INFO] Iniciando servidor ZeroC Ice...");
    const backend = startProcess(isWindows ? "gradlew.bat" : "./gradlew", ["runServer"], backendDir, iceEnvironment(iceHome));
    // espera a que el servidor abra el puerto WebSocket
    await waitForPort(10002, backend, 120000);

    // arranca el cliente web con npm
    console.log("[INFO] Servidor Ice listo. Iniciando frontend...");
    const frontend = startProcess(npmCommand, ["start"], frontendDir);
    // espera a que webpack abra el puerto 3000
    await waitForPort(3000, frontend, 60000);

    // muestra las direcciones para abrir la aplicacion
    const address = localAddress();
    console.log("");
    console.log("============================================================");
    console.log(" Sistema listo");
    console.log(" Local : http://localhost:3000");
    console.log(" Red   : http://" + address + ":3000");
    console.log(" Ice WS: ws://" + address + ":10002");
    console.log("============================================================");
    console.log(" Presiona Ctrl+C para detener el servidor y el frontend.");
}

// al presionar Ctrl+C o cerrar la terminal apaga todo
process.on("SIGINT", () => shutdown(0));
process.on("SIGTERM", () => shutdown(0));

// arranca el script y muestra el error si algo falla
main().catch((error) => fail(error.message));
