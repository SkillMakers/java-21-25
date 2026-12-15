import java.time.Duration;
import java.util.concurrent.Executors;

public class Commandes {

    // Chaque commande a son propre verrou : aucune ne bloque les autres.
    static class Commande {
        synchronized void enregistrer() throws InterruptedException {
            Thread.sleep(Duration.ofMillis(100)); // simule un appel a la base
        }
    }

    public static void main(String[] args) throws Exception {
        long debut = System.nanoTime();
        try (var executor = Executors.newVirtualThreadPerTaskExecutor()) {
            for (int i = 0; i < 1_000; i++) {
                var commande = new Commande();
                executor.submit(() -> { commande.enregistrer(); return null; });
            }
        }
        long ms = (System.nanoTime() - debut) / 1_000_000;
        System.out.println("1000 commandes en " + ms + " ms");
    }
}
