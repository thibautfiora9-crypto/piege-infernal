---
description: Grosse mise à jour - demandes de BIGBOSS, défauts de samsam et bonnes idées des joueurs, puis test et publication
---
Fais une mise à jour complète du site.

1. Lance `node tests/smoke.js` avant de changer quoi que ce soit.
   S'il échoue, corrige ce bug en premier.
2. Traite les demandes de BIGBOSS en attente dans `demandes.json`.
   Chaque demande faite passe dans `faites`, avec ce qui a été fait.
3. Traite les nouveaux défauts de samsam, comme dans la commande /defauts.
4. Traite les idées des joueurs pas encore traitées : fais toutes les bonnes idées faisables proprement, les plus votées d'abord.
   Refuse les mauvaises ou les interdites, avec la raison.
5. Monte la version, teste tout et mets à jour `maj.json` :
   - `updates` ;
   - `status` ;
   - `defauts` ;
   - `next`.
   Commite et pousse sur `main`.
6. Résume pour BIGBOSS, en mode pote.

Précisions de BIGBOSS (facultatif) : $ARGUMENTS
