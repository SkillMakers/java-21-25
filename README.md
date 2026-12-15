# Java 21 ou Java 25 : faut-il migrer ?

Le code de la vidéo **[Java 21 vs Java 25 : faut-il migrer ? Testé sur un vrai projet](https://youtu.be/VvHsio7wrC0)** (ItSkillsMaker).

Le même projet, lancé avec Java 21 puis avec Java 25, dans Docker : ce qui casse, ce qui va plus vite, et comment migrer.

## Tout rejouer

Il faut seulement Docker (Linux, macOS, ou Git Bash sous Windows) :

```bash
bash tout.sh
```

Le script télécharge les images `eclipse-temurin:21-jdk`, `eclipse-temurin:25-jdk` et `maven:3.9-eclipse-temurin-21/25`, rejoue chaque scène, et écrit les sorties dans `preuves/`. Les sorties de la vidéo y sont déjà (Temurin 21.0.13 et 25.0.5, 8 cœurs).

## Les scènes

| Dossier | Ce qu'on montre | Java 21 | Java 25 |
|---|---|---|---|
| `01-lombok` | `@Data` de Lombok, compilé avec `javac` | compile (avec une note) | `cannot find symbol` ; compile avec `-proc:full` |
| `02-maven` | Lombok en simple dépendance, `release` 21 | compile | `cannot find symbol` |
| `03-maven-corrige` | la correction : `annotationProcessorPaths` | compile | compile (avertissement `sun.misc.Unsafe`) |
| `04-threads` | 1 000 tâches `synchronized` en threads virtuels | 12,6 à 14,7 s | 0,15 à 0,19 s |
| `05-memoire` | 5 millions de petits objets | 145 Mo | 144 Mo, 104 Mo avec `-XX:+UseCompactObjectHeaders` |
| `06-demarrage` | Spring Boot 4.2, 6 démarrages par image | ~4,3 s | ~4,6 s ; ~2,5 s avec le cache AOT |
| `07-langage` | `void main`, `IO.println`, `import module`, `_`, Gatherers, code avant `this(...)` | refusé | marche |
| `08-securite` | `System.setSecurityManager` | marche (avertissements) | la JVM refuse de démarrer |

Les temps varient d'un essai à l'autre (le fichier `preuves/` garde le dernier) : mesure toujours sur ta machine.

## Le piège du cache AOT

`Dockerfile.25-aot` crée le cache pendant la construction de l'image (`-XX:AOTCacheOutput`), puis le lance avec `-XX:AOTCache`. Les options de lancement doivent être **les mêmes** que celles de l'entraînement : un cache créé sans `-XX:+UseCompactObjectHeaders` et lancé avec cette option affiche `Unable to use AOT cache` et démarre sans le cache (`preuves/06-cache-options-differentes.txt`). `Dockerfile.25-aot-compact` met l'option aux deux étapes.

## Ton exercice

Lance `04-threads` avec Java 21 puis Java 25 :

```bash
docker run --rm -v "$PWD/04-threads":/w -w /w eclipse-temurin:21-jdk java Commandes.java
docker run --rm -v "$PWD/04-threads":/w -w /w eclipse-temurin:25-jdk java Commandes.java
```

Et donne tes deux temps et le nombre de cœurs de ton ordinateur en commentaire de la vidéo.

`lib/lombok.jar` est Lombok 1.18.48 (licence MIT, projectlombok.org).
