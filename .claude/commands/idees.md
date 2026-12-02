---
description: Regarde la boîte à idées des joueurs et propose les meilleures à faire
---
Regarde les idées des joueurs. Ne code rien pour l'instant.

1. Récupère les idées avec `rpc/idea_list` (voir CLAUDE.md). Compare-les avec la clé `status` de `maj.json`.
2. Garde seulement les idées pas encore traitées.
   Écarte celles qui sont interdites par les règles de sécurité de CLAUDE.md, avec la raison en une phrase.
3. Présente à BIGBOSS les meilleures idées, en mode pote, classées par intérêt et par nombre de votes.
   Pour chacune, donne la taille du boulot : petit, moyen ou gros.
4. Demande-lui lesquelles faire. Ensuite, fais-les, teste, publie et marque-les dans `status` de `maj.json`.

Précisions de BIGBOSS (facultatif) : $ARGUMENTS
