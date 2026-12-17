package gymfit;

/**
 * Clase con el método main del JAR ejecutable.
 * No extiende Application a propósito: si la clase principal del JAR extiende
 * Application, la JVM exige JavaFX como módulo y falla con
 * "faltan componentes de JavaFX". Esta clase solo delega en Main.
 */
public class Launcher {
    public static void main(String[] args) {
        Main.main(args);
    }
}
