---
name: luanti-api
description: Aide-mémoire vérifié de l'API Lua de Luanti 5.15 utile à chester (chat, commandes, HTTP, sécurité des mods, lecture de fichiers du mod, registre d'objets et recettes, mod storage, mobs_redo, globalsteps). À utiliser avant d'écrire ou de relire du code Lua du mod, ou pour vérifier qu'une fonction moteur existe et se comporte comme supposé.
---

# API Luanti pour chester

## Règle d'or
Ne jamais supposer une API. Vérifier dans l'ordre :
1. Les sources des dépendances : `.deps/games/minetest/mods/` (minetest_game), `.deps/mods/mobs/` (`api.lua`,
   `api.txt`, `documentation.md`) ; pour les autres mods : `../Awards/.audit_src/<mod>/`.
2. La documentation officielle : https://github.com/luanti-org/luanti/blob/5.15.1/doc/lua_api.md
3. Le moteur lui-même : `make server-start` puis `make ask` / journal, ou un contrôle dans `chester_itest`.
En cas de doute persistant : protéger l'appel (`if core.xxx then … end`) et le noter dans `docs/PLAN.md`.

## Chat et commandes
| API | Comportement |
|---|---|
| `core.register_on_chat_message(f)` | `f(name, message)` ; retourner `true` **consomme** le message (il n'est pas diffusé). Chester retourne `false` : la question reste visible de tous. Les commandes `/…` n'y passent pas. |
| `core.register_chatcommand(cmd, def)` | `def.func(name, param)` → `true/false, "message"` (le message est envoyé au joueur). `def.privs = {server=true}`. |
| `core.chat_send_player(name, text)` / `core.chat_send_all(text)` | Pas de limite moteur de longueur : **tronquer soi-même**. Un `\n` produit plusieurs lignes. Les séquences `\27(c@#rrggbb)` colorent : nettoyer tout texte externe. |
| `core.colorize(color, text)` | Ajoute une séquence de couleur et la réinitialisation. |
| `core.get_player_by_name(name)` | `nil` si hors ligne : vérifier avant d'agir sur un joueur. |

## HTTP (Groq)
```lua
local http = core.request_http_api()   -- UNIQUEMENT au chargement, dans le corps principal du mod
-- nil si chester n'est pas dans secure.http_mods : le signaler (core.log("error", …)) et désactiver le LLM
http.fetch({
	url = url, method = "POST", timeout = 15,          -- secondes ; le moteur abandonne au-delà
	post_data = body,   -- JSON ; core.write_json écrit TOUT nombre en décimal (300 -> 300.0) : entiers à la main
	extra_headers = { "Content-Type: application/json", "Authorization: Bearer " .. key },
}, function(res)                                        -- appelé plus tard, dans le thread principal
	-- res.succeeded (bool), res.code (HTTP), res.data (texte), res.timeout (bool)
end)
```
- Asynchrone : rien ne bloque. Le joueur peut s'être déconnecté au retour : revérifier.
- `core.parse_json(s)` renvoie `nil` (et journalise) sur JSON invalide : toujours `pcall` + contrôle de structure.
- Le moteur journalise lui-même `ERROR[CurlFetch]` pour chaque échec HTTP : ce n'est pas une erreur du mod.

## Fichiers et sécurité des mods
- Lecture des fichiers du mod : `io.open(core.get_modpath("chester") .. "/knowledge/x.md", "r")` — autorisé.
- Lister un dossier : `core.get_dir_list(path, false)` (fichiers) / `true` (dossiers).
- Écriture : seulement dans le monde (`core.get_worldpath()`) ; pour l'état, préférer le mod storage.
- `secure.trusted_mods` donne `require`, `os.execute`… : **jamais** pour chester.

## Registre
- `core.registered_nodes|tools|craftitems|items[name]` : `def.description` peut contenir des séquences de
  traduction/couleur (`\27(T@…)`, `\27E`) : utiliser `core.strip_colors` puis nettoyer, ou
  `core.get_translated_string("fr", desc)` pour la version française quand une traduction existe.
- `core.get_all_craft_recipes(name)` → liste de `{ method|type, width, items = {[i] = "item"|"group:x"}, output }` ;
  `items` est indexé par case (trous possibles) ; plusieurs recettes possibles (la 1re n'est pas « la » recette :
  ex. bloc d'or ← 2 dalles). Préférer les recettes de type `normal`, présenter les groupes en clair.
- `core.registered_aliases` : alias d'objets. `core.registered_biomes` : biomes (heat_point, humidity_point…).
- Tout est enregistré dans `core.register_on_mods_loaded`… mais **les traductions ne sont pas encore chargées**.
  `core.get_translated_string(lang, …)` appelé à ce moment (ou avant) met en cache une langue VIDE pour toute la
  session (vérifié en 5.15.1 : « fr » et « en » perdus, « de » intact car demandé plus tard). Tout ce qui traduit
  côté serveur se fait au premier pas : `core.register_on_mods_loaded(function() core.after(0, build) end)`.
- `core.get_translated_string` côté serveur fonctionne pour toute langue dont des fichiers `.tr` existent dans les
  mods (y compris `en` si un mod fournit `.en.tr`).
- `pairs()` sur le registre : ordre **non déterministe** → trier avant de tronquer une liste.

## Mod storage et persistance
- `core.get_mod_storage()` : `get_string/set_string/get_int/set_int/contains/get_keys`. Une clé par joueur.
- État en mémoire par joueur (anti-spam…) : nettoyer dans `core.register_on_leaveplayer`.

## Temps et boucles
- `core.after(sec, f, ...)` pour différer. `core.get_us_time()` horloge monotone (µs) ; `os.time()` à la seconde.
- `core.register_globalstep(f(dtime))` : appelé ~20 fois/s. **Jamais** de parcours de `core.luaentities` ni
  d'appel `get_objects_inside_radius` à chaque pas. Accumuler `dtime` et agir à intervalle (≥ 1 s) si inévitable.

## mobs_redo (PNJ)
- `mobs:register_mob(name, def)` (appel avec `:`), `mobs:register_egg(name, desc, texture, addegg)`.
- Coups : `def.do_punch(self, hitter, tflp, tool_caps, dir, damage)` ; retourner `false` annule les dégâts et le
  recul. C'est LE bon endroit pour compter les coups d'un joueur (et non un globalstep sur `ctrl.dig`).
- Invulnérabilité : `armor` en table, ex. `armor = { immortal = 1 }` (armor_groups), ou `do_punch` → `false`.
- `on_rightclick(self, clicker)` ; `type = "npc"`, `passive = true`, `walk_velocity = 0`.
- Nametag : `self.nametag` + `self.object:set_properties({ nametag = … })`.
