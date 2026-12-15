#!/bin/bash
# Rejoue toutes les scenes de la video Java 21 contre Java 25, dans Docker, et ecrit les sorties dans preuves/.
# Images : eclipse-temurin:21-jdk et 25-jdk, maven:3.9-eclipse-temurin-21 et -25.
set -u
set -o pipefail
echec() { echo "ECHEC : $*" >&2; exit 1; }
cd "$(dirname "$0")"
export MSYS_NO_PATHCONV=1
ICI="$(pwd)"
command -v cygpath >/dev/null && ICI="$(cygpath -m "$ICI")"
mkdir -p preuves
docker volume create m2 >/dev/null

jdk() { # jdk <version> <dossier> <commande>
  docker run --rm -v "$ICI":/demo -w "/demo/$2" "eclipse-temurin:$1-jdk" sh -c "$3" 2>&1
}
mvn_() { # mvn_ <version> <dossier> <commande>
  docker run --rm -v m2:/root/.m2 -v "$ICI":/demo -w "/demo/$2" "maven:3.9-eclipse-temurin-$1" sh -c "$3" 2>&1 | { grep -v Download || true; }
}

for v in 21 25; do
  { echo "\$ javac -cp lombok.jar Client.java   (JDK $v)"
    jdk $v 01-lombok 'rm -rf out; javac -cp /demo/lib/lombok.jar -d out src/Client.java && java -cp out Client'
  } > preuves/01-lombok-jdk$v.txt
  { echo "\$ mvn compile   (JDK $v, pom sans annotationProcessorPaths)"
    mvn_ $v 02-maven 'mvn -B -q clean compile && echo BUILD SUCCESS'
  } > preuves/02-maven-jdk$v.txt
  { echo "\$ mvn compile   (JDK $v, pom corrige)"
    mvn_ $v 03-maven-corrige 'mvn -B -q clean compile && java -cp target/classes demo.Client'
  } > preuves/03-maven-corrige-jdk$v.txt
  { echo "\$ java Commandes.java   (JDK $v)"
    jdk $v 04-threads 'java Commandes.java'
  } > preuves/04-threads-jdk$v.txt
  { echo "\$ java Bonjour.java / Panier.java   (JDK $v)"
    jdk $v 07-langage 'java Bonjour.java; java Panier.java'
  } > preuves/07-langage-jdk$v.txt
  { echo "\$ java -Djava.security.manager=allow Securite.java   (JDK $v)"
    jdk $v 08-securite 'java -Djava.security.manager=allow Securite.java' | grep -v '^\s*at '
  } > preuves/08-securite-jdk$v.txt
done
jdk 25 01-lombok 'rm -rf out; javac -proc:full -cp /demo/lib/lombok.jar -d out src/Client.java && java -cp out Client' \
  > preuves/01-lombok-jdk25-proc-full.txt

{ echo "\$ java -Xmx1g Memoire.java"
  echo "JDK 21                          : $(jdk 21 05-memoire 'java -Xmx1g Memoire.java')"
  echo "JDK 25                          : $(jdk 25 05-memoire 'java -Xmx1g Memoire.java')"
  echo "JDK 25 -XX:+UseCompactObjectHeaders : $(jdk 25 05-memoire 'java -Xmx1g -XX:+UseCompactObjectHeaders Memoire.java')"
  echo "JDK 21 -XX:+UseCompactObjectHeaders : $(jdk 21 05-memoire 'java -Xmx1g -XX:+UnlockExperimentalVMOptions -XX:+UseCompactObjectHeaders Memoire.java' | head -1)"
} > preuves/05-memoire.txt

# Demarrage : l'appli est copiee dans l'image, comme en production.
rm -rf 06-demarrage/app 06-demarrage/target
mvn_ 21 06-demarrage 'mvn -B -q clean package -DskipTests && java -Djarmode=tools -jar target/boutique-1.0.jar extract --destination app' >/dev/null \
  || echec "construction de l'appli Spring Boot"
[ -f 06-demarrage/app/boutique-1.0.jar ] || echec "jar extrait absent"
for t in 21 25 25-aot 25-aot-compact; do
  docker build -q -f 06-demarrage/Dockerfile.$t -t boutique:$t 06-demarrage >/dev/null || echec "image boutique:$t"
done
mesure() { # mesure <image> [options java en plus] : temps affiche par Spring Boot, 60 s au plus
  docker rm -f "b$1" >/dev/null 2>&1
  if [ $# -gt 1 ]; then
    docker run --rm -d --name "b$1" "boutique:$1" sh -c "java $2 -XX:AOTCache=app.aot -jar boutique-1.0.jar" >/dev/null || echec "lancement $1"
  else
    docker run --rm -d --name "b$1" "boutique:$1" >/dev/null || echec "lancement $1"
  fi
  for _ in $(seq 300); do
    docker logs "b$1" 2>&1 | grep -q 'Started Boutique' && break
    docker inspect "b$1" >/dev/null 2>&1 || echec "le conteneur b$1 s'est arrete"
    sleep 0.2
  done
  docker logs "b$1" 2>&1 | grep -m1 'AOT cache'
  docker logs "b$1" 2>&1 | grep -o 'Started BoutiqueApplication in [0-9.]* seconds' || echec "pas de demarrage pour $1 en 60 s"
  docker rm -f "b$1" >/dev/null
}
{ echo "Spring Boot 4.2.0, 6 demarrages par image (Docker Desktop, 8 coeurs)"
  for t in 21 25 25-aot 25-aot-compact; do for i in 1 2 3 4 5 6; do echo "$t : $(mesure $t | grep -o 'in [0-9.]* seconds')"; done; done
} > preuves/06-demarrage.txt
# Le piege : cache cree SANS en-tetes compacts, lance AVEC.
{ echo "\$ java -XX:+UseCompactObjectHeaders -XX:AOTCache=app.aot -jar boutique-1.0.jar   (cache cree sans l'option)"
  mesure 25-aot -XX:+UseCompactObjectHeaders
} > preuves/06-cache-options-differentes.txt
docker run --rm boutique:25-aot sh -c 'timeout 20 java -XX:AOTCache=app.aot -Xlog:aot -jar boutique-1.0.jar 2>&1 | grep -m2 "AOT cache"' \
  > preuves/06-demarrage-cache-utilise.txt

echo "Preuves ecrites dans preuves/"
