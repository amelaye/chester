-- Recherche dans la base de connaissances, hors moteur (mock), pour vérifier qu'une fiche est trouvée.
-- Usage : luajit tools/kb_search.lua "question" ["question" …]
-- Affiche, pour chaque question, la langue détectée et les paragraphes retenus (score, fiche, début du texte).
-- Le registre du jeu n'est PAS celui du serveur ici (mock minimal) : pour le contexte complet, make ask / make eval.
local ROOT = (arg[0]:match("^(.*)/tools/kb_search%.lua$")) or "."
package.path = ROOT .. "/?.lua;" .. package.path
-- tests/mock_core.lua déduit la racine du dépôt de arg[0] : on se fait passer pour le lanceur des tests
arg[0] = ROOT .. "/tests/run.lua" -- luacheck: ignore 122
local T = require("tests.harness")

local questions = { ... }
if #questions == 0 then
	print('usage : luajit tools/kb_search.lua "question" ["question" …]')
	os.exit(1)
end
T.env()
print(("%d fiches, %d paragraphes"):format(#chester.knowledge.fiches, #chester.knowledge.paragraphs))
for _, q in ipairs(questions) do
	print(("\n== %s  [%s]"):format(q, chester.lang.detect(q)))
	local found = chester.knowledge.find(q)
	if #found == 0 then print("  (rien)") end
	for _, e in ipairs(found) do
		print(("  %5.2f %s %s"):format(e.score, chester.knowledge.label(e.paragraph),
			e.paragraph.text:sub(1, 90):gsub("\n", " ")))
	end
end
