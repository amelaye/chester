---
titre: Le Smartshop, boutique automatique (smartshop)
mots: smartshop, smart shop, smartchop, smarshop, smartshope, boutique, boutique automatique, boutique intelligente, magasin, shop, store, vendre, vente, sell, selling, acheter, achat, buy, prix, price, client, clients, customer, marchand, merchant, commerce, trade, stock, stockage, storage, external storage, smartshop external storage, wifi storage, send, refill, customer, private, strict meta, monnaie, rendre la monnaie, change, minegeld, bordure, rouge, red, violet, purple, vert, green
mods: smartshop, currency
source: ../Awards/docs/audit/ch06_ch09.md (luanti-smartshop) ; ../Awards/.audit_src/smartshop (mod.conf, README.md, crafting.lua, nodes/shop.lua, nodes/storage.lua) ; quêtes ch09.smart_crafter, ch09.shop_opening
---
Le Smartshop est une boutique qui vend toute seule, même quand tu n'es pas connecté. Il se fabrique avec quatre coffres verrouillés, quatre panneaux en bois et une torche. Pose-le puis fais un clic droit dessus : les 4 cases du haut reçoivent ce que tu vends, les 4 cases juste en dessous le prix de chaque article, et les 32 autres cases servent de stock. Tu n'es pas obligé de proposer quatre articles.

## Acheter

Le client fait un clic droit sur la boutique puis clique sur l'article voulu : le prix est pris dans son inventaire et l'article lui est donné. Seuls les échanges possibles s'affichent, et avec le Minegeld la boutique rend la monnaie. La bordure devient rouge quand un article est épuisé, violette quand la boutique est trop pleine pour encaisser, verte quand elle contient des paiements. Le bouton « customer » te montre ta boutique comme la voit un client.

## Stockage externe

Le stockage externe (fragments de mese, coffres verrouillés, acier et cuivre) agrandit ton stock : clique sur « refill » (réassort) ou « send » (envoi des paiements), puis frappe un bloc de stockage. Plusieurs boutiques peuvent partager le même stockage, pratique pour réunir tous tes paiements. Si tu décoches « private », ceux qui peuvent casser la boutique (par exemple tes associés sur une zone partagée) peuvent aussi la configurer.
