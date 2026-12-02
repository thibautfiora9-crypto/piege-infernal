---
description: Corrige tous les nouveaux défauts signalés par samsam, teste et publie
---
Corrige tous les défauts de samsam qui ne sont pas encore traités.

1. Récupère la liste avec `rpc/defect_list` (voir CLAUDE.md). Compare-la avec la clé `defauts` de `maj.json`.
   S'il n'y a rien de nouveau, dis-le en une phrase et arrête-toi.
2. Pour chaque nouveau défaut, corrige-le dans le jeu sans remettre en question l'avis de samsam.
   Respecte quand même les règles de sécurité de CLAUDE.md : un défaut interdit est marqué `refuse`, avec la raison.
   Si un défaut n'est pas clair, choisis l'interprétation la plus logique pour le jeu et note-la.
3. Monte la version si `gta.html` change. Teste tout comme expliqué dans CLAUDE.md.
4. Dans `maj.json` :
   - marque chaque défaut dans `defauts` ;
   - ajoute une entrée en tête de `updates`.
5. Commite et pousse sur `main`.
6. Résume pour BIGBOSS, en mode pote : ce qui est corrigé, ce qui est refusé et pourquoi, la nouvelle version.

Précisions de BIGBOSS (facultatif) : $ARGUMENTS
