---
name: release-deploy
description: Préparer une livraison de chester (vérifications, archive, notes de version) et la procédure d'installation que l'administratrice applique en production (réglages minetest.conf, clé API, retrait de l'API PHP). À utiliser avant de livrer une version ou pour rédiger les instructions d'installation.
---

# Livraison

## Avant de livrer (agent)
1. `make check` passe ; `make itest` passe (sortie copiée dans le compte rendu).
2. Bugs connus : aucun « CORRIGÉ » en attente ; `docs/PLAN.md` à jour (bugs cochés, décisions).
3. Revue `security-reviewer` faite pour tout changement touchant chat, HTTP, sortie du modèle ou PNJ.
4. `mod.conf` : `version = x.y.z` incrémentée, `depends`/`optional_depends` exacts, `min_minetest_version = 5.15`.
5. `settingtypes.txt` : tous les réglages `chester_*` documentés.
6. README à jour (architecture réelle : pas de PostgreSQL ni de PHP une fois la refonte faite).
7. `make dist` → `dist/chester-<version>.zip` ; vérifier son contenu (`unzip -l`) : pas de `tools/`, `tests/`,
   `docs/`, `.deps/`, `.run/`, clé ou fichier `.old`.
8. Notes de version (CHANGELOG.md) : changements visibles par les joueurs, réglages nouveaux ou renommés.

## Installation en production (administratrice uniquement — jamais un agent)
1. Sauvegarder l'ancien dossier `mods/chester`.
2. Copier le contenu de l'archive dans `/home/minetest/luanti5_15_1/mods/chester/`.
3. `minetest.conf` :
   ```
   secure.http_mods = chester          # ajouter à la liste existante, séparée par des virgules
   chester_groq_api_key = …            # clé Groq ; le fichier doit rester lisible par le seul compte du serveur
   # chester_groq_model = openai/gpt-oss-120b   # défaut ; un modèle retiré par Groq (llama-3.3-70b-versatile,
   #                                             # groq/compound-mini…) fait échouer chaque requête (code 400)
   ```
   Retirer `chester` de `secure.trusted_mods` s'il y figure (inutile, dangereux).
4. Redémarrer le serveur ; vérifier le journal : ligne `[chester] … chargé`, aucune erreur `[chester]`.
5. En jeu : `chester comment faire une torche ?`, une question de lore, une question hors sujet.
6. Une fois la refonte en production et stable : l'API PHP (`chester_api.php`) et la table PostgreSQL
   `chester_knowledge` peuvent être retirées du serveur web (après sauvegarde : `pg_dump -t chester_knowledge`).

## Retour arrière
Remettre l'ancien dossier sauvegardé et redémarrer. Les données persistantes de chester (compteurs d'accueil) sont
dans le mod storage du monde et restent compatibles.
