package co.icesi.booking.server;

import com.zeroc.Ice.Communicator;
import com.zeroc.Ice.InitializationData;
import com.zeroc.Ice.ObjectAdapter;
import com.zeroc.Ice.Util;

import java.net.InetAddress;
import java.net.NetworkInterface;
import java.util.Enumeration;

// clase principal del servidor: arranca ZeroC Ice y publica el servicio de reservas
public class BookingServerApp {

    public static final int DEFAULT_PORT = 10000; // puerto tcp
    public static final String SERVICE_IDENTITY = "BookingService"; // nombre con el que el ciente busca el objeto

    // metodo principal: se ejecuta cuando se arranca el servidor
    public static void main(String[] args) {

        // puerto tcp que se va a usar (empieza con el valor por defecto)
        int port = DEFAULT_PORT;
        // recorre las palabras en args
        for (int i = 0; i < args.length; i++) {
            //verifica que la palabra --port este en args y que exista otra palabra despues de esta
            if (args[i].equals("--port") && i + 1 < args.length) {
                try {
                    // coge la siguiente palabra despues de args, la transforma en un numero, y la reemplaza com puertp
                    port = Integer.parseInt(args[i + 1]);
                    // si no se le paso nada a la hora de ejecutar no hay con que reempazar se deja el puert default
                } catch (NumberFormatException ignored) {
                }
            }
        }

        System.out.println("==========================================================================");
        System.out.println(" SERVIDOR ZEROC ICE - SISTEMA DE RESERVA DE BOLETAS (COMPU 1)           ");
        System.out.println("==========================================================================");

        // objeto donde se guardan las propiedades de configuracion de Ice
        InitializationData initData = new InitializationData();
        initData.properties = Util.createProperties();
        // Parámetros de rendimiento y soporte para clientes WebSocket
        initData.properties.setProperty("Ice.MessageSizeMax", "4096"); // tamaño maximo del mensaje 4mb
        initData.properties.setProperty("Ice.ThreadPool.Server.Size", "10"); // cantidad de hilos simultaneos
        initData.properties.setProperty("Ice.ThreadPool.Server.SizeMax", "100"); // cantidad maxima de hilos simultaneos

        // inicializa el comunicador de Ice (se cierra solo al terminar el try)
        try (Communicator communicator = Util.initialize(args, initData)) {
            int wsPort = port + 2; // Puerto 10002 para WebSocket de navegadores
            // Endpoint dual: TCP para clientes nativos (puerto 10000) y WebSocket para clientes Web (puerto 10002)
            String endpoint = String.format("default -p %d:ws -h 0.0.0.0 -p %d", port, wsPort);
            // adaptador que queda escuchando las conexiones en los endpoints indicados
            ObjectAdapter adapter = communicator.createObjectAdapterWithEndpoints("BookingServerAdapter", endpoint);

            // crea el objeto real que implementa la interfaz del servicio
            BookingServiceImpl servant = new BookingServiceImpl();
            // registra el objeto con el nombre que buscaran los clientes
            adapter.add(servant, Util.stringToIdentity(SERVICE_IDENTITY));
            // activa el adaptador para que empiece a recibir peticiones
            adapter.activate();

            System.out.printf("[OK] Servidor ZeroC Ice activo en endpoints: %s%n", endpoint);
            System.out.printf("[OK] Canal TCP (Clientes Java/Escritorio)   : localhost:%d%n", port);
            System.out.printf("[OK] Canal WebSocket (Navegadores Web / JS) : ws://localhost:%d%n", wsPort);
            System.out.printf("[OK] Proxy Identity                         : %s%n", SERVICE_IDENTITY);
            printNetworkInterfaces(port, wsPort);
            System.out.println("--------------------------------------------------------------------------");
            System.out.println("[INFO] Catálogo inicializado: Concierto Icesi Live Arena (90 asientos).");
            System.out.println("[INFO] Estado protegido por un monitor único: servidor thread-safe.");
            System.out.println("[INFO] Presione Ctrl+C para detener el servidor.");
            System.out.println("==========================================================================");

            // deja el hilo principal esperando hasta que el servidor se apague
            communicator.waitForShutdown();
        } catch (Exception e) {
            // muestra el error si algo falla al iniciar el servidor
            System.err.println("[ERROR] Error crítico al iniciar servidor ZeroC Ice: " + e.getMessage());
            e.printStackTrace();
        }
    }

    // recorre las interfaces de red y muestra las direcciones para conectarse desde otro equipo
    private static void printNetworkInterfaces(int tcpPort, int wsPort) {
        try {
            System.out.println("\n[INFO] Direcciones de red para conexión de clientes remotos:");
            // obtiene todas las interfaces de red del computador
            Enumeration<NetworkInterface> interfaces = NetworkInterface.getNetworkInterfaces();
            while (interfaces.hasMoreElements()) {
                NetworkInterface iface = interfaces.nextElement();
                // ignora la interfaz local (loopback) y las que estan apagadas
                if (iface.isLoopback() || !iface.isUp()) continue;
                // recorre las direcciones IP de cada interfaz
                Enumeration<InetAddress> addresses = iface.getInetAddresses();
                while (addresses.hasMoreElements()) {
                    InetAddress addr = addresses.nextElement();
                    // solo muestra las direcciones IPv4
                    if (addr instanceof java.net.Inet4Address) {
                        System.out.printf("   • %s (%s):%n", iface.getDisplayName(), addr.getHostAddress());
                        System.out.printf("       -> TCP: %s -h %s -p %d%n", SERVICE_IDENTITY, addr.getHostAddress(), tcpPort);
                        System.out.printf("       -> WS : ws://%s:%d%n", addr.getHostAddress(), wsPort);
                    }
                }
            }
        } catch (Exception ignored) {
        }
    }
}
