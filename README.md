# Chester — guide et chatbot d'Amelaye in Minerland

Chester est le conseiller de la Reine : un PNJ guide et un chatbot qui répond dans le chat, **en français ou en
anglais**, aux questions sur le jeu, les mods installés, les règles et le lore du serveur.

```
chester comment faire une torche ?
chester c koi l'histoire du serveur          (les fautes sont tolérées)
chester how do I make a boat?                (réponse en anglais)
/chester list
```

## Comment il répond

Tout se passe dans Luanti, sans base de données ni service externe autre que le modèle de langue :

1. **Recherche locale**, en mémoire, tolérante aux fautes et bilingue :
   - le **registre réel du serveur** (objets, noms anglais et français, recettes, origine des minerais), qui fait
     foi pour les recettes ;
   - la **base de connaissances** livrée avec le mod (`knowledge/`) : lore, règles et tutoriels générés depuis le
     wiki, fiches de mods rédigées.
2. **Un seul appel** au modèle (Groq, API compatible OpenAI), avec ce contexte, pour rédiger la réponse dans la
   langue de la question.
3. **Repli** : si le modèle est indisponible, Chester cite le meilleur passage de sa base.

Les réponses sont publiques ; l'aide, l'accueil et l'anti-spam sont privés. Les messages fixes sont traduits par le
moteur selon la langue du client (`locale/`).

## Installation (administratrice)

1. Copier le dossier `chester/` (ou le contenu de `dist/chester-<version>.zip`) dans `mods/`.
2. Dans `minetest.conf` :
   ```
   secure.http_mods = chester          # à ajouter à la liste existante
   chester_groq_api_key = …            # clé Groq ; fichier lisible par le seul compte du serveur
   ```
   **Ne pas** mettre chester dans `secure.trusted_mods` : c'est inutile et dangereux.
3. Redémarrer. Le journal doit afficher `[chester] v16.0.0 chargé` et le nombre de fiches et d'objets indexés.

Dépendances : `default` ; facultatives : `mobs` (mobs_redo, pour le PNJ), `minerland_quests`, `unified_inventory`
(bouton du guide dans l'inventaire).
Réglages (délai, longueurs, anti-spam, quota par minute…) : `settingtypes.txt`.

L'ancienne API PHP (`chester_api.php`) et la table PostgreSQL `chester_knowledge` ne servent plus : elles peuvent
être retirées après sauvegarde.

### Commandes

| Commande | Effet |
|---|---|
| `chester <question>` ou `/chester <question>` | poser une question |
| `/chester list` | ce que Chester connaît |
| `/giveme_chester` (privilège `server`) | œuf de spawn du PNJ |

Le Guide de Chester s'ouvre par son bouton dans l'inventaire (Unified Inventory), sur sa couverture ; il répertorie
toute la base de connaissances (recherche tolérante aux fautes, onglets par catégorie). Le PNJ ne subit aucun dégât. Le frapper déclenche des avertissements, puis une expulsion au 10e coup (un coup par
seconde au plus).

## Enrichir la base de connaissances

- **Lore, règles, tutoriels** : générés depuis le wiki, ne pas les éditer à la main.
  `python3 tools/build_knowledge.py --fetch` télécharge les pages et régénère `knowledge/{lore,regles,tutoriels}/`.
- **Fiches de mods** : `knowledge/mods/<mod>.md`, rédigées à la main. Format et règles : `.claude/skills/knowledge-base/SKILL.md`.

## Développement

Outils, tests et serveur headless : `docs/TOOLING.md`. Plan, décisions et bugs : `docs/PLAN.md`. Règles du projet :
`CLAUDE.md`.

```sh
make check          # lint, traductions, fiches à jour, tests simulés
make itest          # test dans un vrai serveur Luanti headless (faux Groq)
make server-start   # serveur de dev ; make ask Q="comment faire une torche ?" ; make eval
```

## Licence

Code : LGPL 3.0. Données : CC-BY-SA 4.0.
