#!/usr/bin/env bash
# Ligne 1 (shebang) : dit à Linux de lire ce fichier avec Bash.
#
# BUT DU SCRIPT : lancer les tests du projet (Java ou Angular) et ranger
# les rapports dans test-results/. Même fichier dans les deux dépôts.
#
# CODES DE SORTIE, lus par GitHub :
#   0 = tests réussis, 1 = un test a échoué, 2 = les tests n'ont pas pu se lancer

# --- MODE STRICT ---
# -u          : erreur si on utilise une variable qui n'existe pas
# -o pipefail : erreur si une commande échoue au milieu d'une chaîne "a | b"
set -uo pipefail

# Dossier où on range les rapports de tests
RESULTS_DIR="test-results"

# --- FONCTION : arrêter le script avec un message d'erreur (code 2) ---
# $1 = le message reçu, >&2 = l'écrire dans le canal des erreurs
fail_setup() {
  echo "ERROR: $1" >&2
  exit 2
}

# --- FONCTION : vérifier qu'un programme est installé ---
# "||" veut dire "sinon" : si le programme est introuvable, on arrête tout
require_command() {
  command -v "$1" > /dev/null || fail_setup "'$1' is not installed or not in the PATH."
}

# --- FONCTION : vérifier que c'est la bonne version de Java (back) ---
check_java() {
  # Cherche Java dans JAVA_HOME si la variable existe, sinon dans le PATH
  local java="${JAVA_HOME:+$JAVA_HOME/bin/}java"
  require_command "$java"

  # required = version demandée par le projet, current = version installée
  # sed sert à extraire seulement le numéro, par exemple 21
  local required current
  required=$(sed -n 's/^java\.runtime\.version=\([0-9]*\).*/\1/p' system.properties)
  current=$("$java" -version 2>&1 | sed -n 's/.*version "\([0-9]*\).*/\1/p')
  # Si les deux versions sont différentes, on s'arrête avec un message clair
  [[ "$current" == "$required" ]] \
    || fail_setup "JDK $required is required but JDK $current is used. Set JAVA_HOME to a JDK $required."
}

# --- FONCTION : lancer les tests du back (Java, avec Gradle) ---
run_gradle_tests() {
  check_java
  ./gradlew --console=plain clean test
}

# --- FONCTION : lancer les tests du front (Angular, avec npm) ---
run_npm_tests() {
  require_command node
  require_command npm
  # Si les dépendances ne sont pas installées, on les installe d'abord
  if [[ ! -d node_modules ]]; then
    echo "==> node_modules not found, installing dependencies"
    npm ci || fail_setup "npm ci failed."
  fi
  npm test
}

# ============ LE SCRIPT COMMENCE VRAIMENT ICI ============

# --- 1. Se placer dans le dossier du script, d'où qu'on le lance ---
cd "$(dirname "${BASH_SOURCE[0]}")" || fail_setup "cannot enter the project directory."

# --- 2. Reconnaître le projet (-f = "ce fichier existe") ---
# gradlew = projet Java, package.json = projet Angular, sinon erreur
if [[ -f gradlew ]]; then
  project_type="gradle"
  reports_dir="build/test-results/test"
elif [[ -f package.json ]]; then
  project_type="npm"
  reports_dir="reports"
else
  fail_setup "no gradlew or package.json found: unknown project type."
fi

# --- 3. Supprimer les anciens rapports, pour ne pas les confondre ---
echo "==> Project type: $project_type"
rm -rf "$RESULTS_DIR" "$reports_dir"

# --- 4. Lancer les tests : run_gradle_tests ou run_npm_tests ---
# $? = le code de la dernière commande : on le garde pour la fin
"run_${project_type}_tests"
test_status=$?

# --- 5. Lister les rapports XML produits par les tests ---
# nullglob : si aucun fichier n'est trouvé, la liste est vide
shopt -s nullglob
reports=("$reports_dir"/*.xml)
# Aucun rapport = les tests n'ont pas démarré (erreur de compilation, pas de Chrome...)
[[ ${#reports[@]} -gt 0 ]] || fail_setup "no JUnit report was produced, see the output above."

# --- 6. Copier les rapports dans test-results/ ---
mkdir -p "$RESULTS_DIR"
cp "${reports[@]}" "$RESULTS_DIR/" || fail_setup "cannot copy the reports to $RESULTS_DIR/."
echo "==> ${#reports[@]} JUnit report(s) copied to $RESULTS_DIR/"

# --- 7. Donner le résultat final à GitHub ---
# -ne 0 = "différent de 0" : un test a échoué, donc code 1 (croix rouge)
if [[ $test_status -ne 0 ]]; then
  echo "==> Tests FAILED" >&2
  exit 1
fi
# Sinon le script se termine normalement : code 0 (coche verte)
echo "==> Tests passed"
