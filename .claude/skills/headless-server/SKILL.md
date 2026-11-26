---
name: headless-server
description: Faire tourner chester dans un vrai serveur Luanti sans interface (headless) sur le poste de dev — préparation des dépendances, démarrage/arrêt, questions au bot sans client, lecture du contexte envoyé au modèle, faux Groq, vrai Groq, connexion d'un client. À utiliser pour essayer une modification dans le moteur réel, reproduire un bug, ou inspecter le prompt.
---

# Serveur headless de développement

Tout vit dans `.run/` (ignoré par git) ; rien n'est écrit ailleurs. Le serveur écoute sur 127.0.0.1:30001,
monde plat, créatif, sans dégâts. Le mod `chester` est le dépôt lui-même (lien symbolique) : **un redémarrage
suffit pour recharger le code** (`make server-restart`), Luanti ne recharge pas les mods à chaud.

## Première fois
```sh
CHESTER_DEPS_FROM=../Awards/.audit_src LUANTI_APP=/chemin/vers/luanti-5.15.1 make deps   # copie, sans réseau
make deps                      # ou : clone minetest_game et mobs_redo depuis leurs dépôts publics
tools/luanti_bin.sh            # affiche le moteur retenu (LUANTI_BIN pour en forcer un)
```
`.deps/` contient des **copies** (indépendantes des dossiers sources) ; `CHESTER_DEPS_LINK=1` pour des liens.
```sh
```
Mods supplémentaires (pour tester des questions sur ethereal, rings…) :
`CHESTER_DEPS_FROM=../Awards/.audit_src CHESTER_EXTRA_MODS="ethereal rings glooptest" make deps` puis
`make server-restart`. Tous les dossiers de `.deps/mods/` sont chargés.

## Boucle de travail
```sh
make server-start                       # faux Groq (127.0.0.1:8099) + serveur ; affiche les lignes [Chester]
make ask Q="comment faire une torche ?" # « chester » est ajouté si absent ; affiche tout le chat produit
make ask Q="/chester list"              # commandes de chat aussi
tools/server.sh groq 2                  # 2 dernières requêtes reçues par le faux Groq : question, taille du
                                        # prompt, CONTEXTE injecté (--full pour le prompt complet)
tools/server.sh logs                    # journal (logs -f pour suivre)
make server-restart                     # après une modification du code
make server-stop
tools/server.sh reset                   # efface le monde de dev (compteurs d'accueil, mod storage…)
```
Anti-spam : 2 s entre deux questions du même joueur. Changer de joueur : `CHESTER_PLAYER=bob make ask Q=…`.

## Comment « ask » fonctionne
`tools/chester_dev/` (mod de dev, activé par `chester_dev.enabled = true`, jamais livré) lit
`<monde>/chester_inbox.txt` toutes les 0,5 s, exécute chaque ligne `joueur<TAB>message` par les vrais callbacks
de chat (ou la vraie commande pour `/…`) et écrit tout le chat émis dans `<monde>/chester_outbox.txt`.
`tools/server.sh ask` écrit dans l'une et lit l'autre. Limite : pas de vrai joueur connecté (pas d'objet joueur) ;
pour l'accueil, le PNJ et les coups, utiliser un client ou les tests simulés.

## Faux Groq (`tools/fake_groq.py`)
Réponses déterministes, journal JSON Lines de chaque requête (`.run/fake_groq.jsonl`). Mots magiques dans la
question : `FAKE_ERROR_500`, `FAKE_ERROR_429`, `FAKE_TIMEOUT` (délai), `FAKE_INJECTION` (réponse avec séquence
de couleur et sauts de ligne). Clé vide → 401, comme le vrai service. La requête de détection des mods (ancien
code) est reconnue par `--mods-marker` et reçoit `--mods` (défaut « default »).

## Vrai Groq (quota réel : seulement à la demande de l'utilisatrice)
```sh
make server-stop
CHESTER_GROQ=real GROQ_API_KEY=… tools/server.sh start
```
La clé est écrite dans `.run/luanti.conf` (droits 600, ignoré par git). Ne jamais l'afficher ni la journaliser.

## Se connecter avec un client
Luanti → Rejoindre une partie → adresse `127.0.0.1`, port `30001`, nom `dev` (admin) ou autre.
`CHESTER_LAN=1` pour écouter sur toutes les interfaces (autre machine du réseau local).

## Dépannage
- « le serveur s'est arrêté au démarrage » : les lignes `ERROR` sont affichées ; souvent une erreur Lua du mod.
- « HTTP API non disponible » : `secure.http_mods = chester` absent de `.run/luanti.conf` (régénéré à chaque start).
- Port occupé : `CHESTER_PORT=30002` / `CHESTER_GROQ_PORT=8097`.
- Moteur : la production est en 5.15.1 ; un comportement vu seulement en 5.18 n'est pas une preuve.
