---
description: Trouve et corrige un bug décrit par BIGBOSS, teste et publie
argument-hint: ce qui ne marche pas (où, quand, ce qui se passe)
---
BIGBOSS signale un bug : $ARGUMENTS

1. Trouve la cause dans le code. Si possible, reproduis le bug avec Playwright (voir CLAUDE.md).
2. Corrige-le proprement, sans casser le reste.
3. Monte la version si `gta.html` change. Teste tout comme expliqué dans CLAUDE.md.
   Vérifie précisément que le bug a disparu.
4. Ajoute une entrée en tête de `updates` dans `maj.json`. Commite et pousse sur `main`.
5. Explique à BIGBOSS, en mode pote, ce qui clochait et ce qui a changé.
   Si tu n'as pas pu reproduire le bug, dis-le, et dis ce que tu as corrigé quand même.
