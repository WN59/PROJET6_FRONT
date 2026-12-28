#!/usr/bin/env bash
#
# BUT DU SCRIPT : écrire le numéro de version dans les fichiers du projet.
# Même fichier dans les deux dépôts. Appelé par semantic-release (.releaserc.yml).
#
# UTILISATION : ./set-version.sh 1.2.3

# Mode strict. "-e" arrête le script dès qu'une commande échoue :
# mieux vaut ne rien publier qu'une image avec le mauvais numéro.
set -euo pipefail

# $1 = le numéro reçu. S'il manque, le script s'arrête avec ce message.
version="${1:?usage: ./set-version.sh <version>}"

cd "$(dirname "${BASH_SOURCE[0]}")"

if [[ -f gradlew ]]; then
  # Projet Java : remplace la ligne "version = '...'" de build.gradle
  sed -i "s/^version = .*/version = '$version'/" build.gradle
  # Vérifie que la ligne a bien été écrite, sinon erreur
  grep -qx "version = '$version'" build.gradle
elif [[ -f package.json ]]; then
  # Projet Angular : npm met à jour package.json et package-lock.json
  npm version "$version" --no-git-tag-version --allow-same-version
else
  echo "ERROR: no gradlew or package.json found: unknown project type." >&2
  exit 2
fi

echo "==> Version set to $version"
