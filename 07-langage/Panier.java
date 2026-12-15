import module java.base;

record Article(String nom, int prix) {}

class Commande {
    final int total;

    Commande(List<Article> articles) {
        int somme = articles.stream().mapToInt(Article::prix).sum();
        if (somme <= 0) {
            throw new IllegalArgumentException("Panier vide");
        }
        this(somme);
    }

    Commande(int total) {
        this.total = total;
    }
}

void main() {
    var articles = List.of(new Article("Clavier", 40), new Article("Souris", 20),
                           new Article("Ecran", 150), new Article("Cable", 5));

    // Par paquets de 2 (Stream Gatherers)
    articles.stream()
            .gather(Gatherers.windowFixed(2))
            .forEach(paquet -> IO.println("Colis : " + paquet.stream().map(Article::nom).toList()));

    // Variable inutile : _
    try {
        new Commande(List.of());
    } catch (IllegalArgumentException _) {
        IO.println("Commande refusee : panier vide");
    }

    IO.println("Total : " + new Commande(articles).total + " euros");
}
