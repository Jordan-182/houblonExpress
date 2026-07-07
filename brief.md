# Bases de données - Houblon Express : clés, triggers et performance

_Tu rejoins l'équipe backend de Houblon Express, une plateforme de vente de bières artisanales en pleine croissance. Ta mission : fiabiliser et faire tenir la charge sur la base de données du site avant le prochain pic de commandes._

## Introduction

Houblon Express a démarré petit, mais ça change vite : le catalogue de bières s'étoffe, les commandes affluent depuis le site web, l'application mobile et bientôt des partenaires (bars, épiceries fines) qui passeront par l'API publique. La direction technique a listé trois chantiers urgents avant la prochaine campagne marketing :

1. **Les identifiants exposés dans l'API** posent question — l'entreprise prévoit à terme de répliquer les commandes entre plusieurs bases régionales, et ne veut pas que des identifiants séquentiels laissent deviner le volume de ventes à la concurrence.
2. **Le stock de bières** doit rester fiable : un bug a récemment permis d'enregistrer une quantité négative pour une IPA en rupture, ce qui a cassé l'affichage du site.
3. **Le site rame** depuis que la table des commandes a dépassé plusieurs milliers de lignes : certaines pages de suivi client mettent plusieurs secondes à charger.

Tu vas traiter ces trois chantiers un par un, puis les rassembler dans un challenge final.

## Challenge

Houblon Express te confie la remise à niveau complète de sa base de données. Le schéma existant t'est fourni dans `schema_initial.sql` (à côté de ce sujet), avec ses données : c'est ta base de départ imposée, tu dois la faire évoluer par petites touches (`ALTER TABLE`, `CREATE TRIGGER`, `CREATE INDEX`...) et non la redessiner ou la recréer de zéro. Tu dois livrer un repo GitHub structuré autour des trois chantiers vus dans cette quête.

**Volet 1 — Migration des clés primaires**

1. À partir du schéma fourni dans `schema_initial.sql` (déjà peuplé de données), écris un fichier `migration.sql` qui fait **évoluer ce schéma en place**, sur les quatre tables (`clients`, `commandes`, `articles`, `lignes_commande`) : uniquement des instructions `ALTER TABLE` (ajout de colonnes, bascule des clés étrangères, suppression des anciennes colonnes...), sans jamais utiliser `DROP TABLE` ni `CREATE TABLE` sur ces tables. Migre les clés vers le type que tu juges le plus adapté (UUID, ou justifie de rester en `serial`/`bigserial`).
2. **Justifie ton choix en commentaires SQL** dans le fichier, en citant au moins un avantage et un inconvénient, en t'appuyant sur le contexte d'API publique et de synchronisation multi-région de Houblon Express.

**Volet 2 — Triggers d'intégrité**

3. Dans un fichier `triggers.sql`, ajoute sur la table `articles` :
   - un trigger `BEFORE UPDATE` qui met à jour automatiquement `date_modification`
   - un trigger `BEFORE INSERT OR UPDATE` qui empêche d'enregistrer une `quantite_stock` négative via `RAISE EXCEPTION`
4. Ajoute dans ce même fichier des requêtes de test (avec commentaires expliquant le résultat attendu) prouvant qu'une mise à jour normale fonctionne et qu'une quantité négative est rejetée.

**Volet 3 — Diagnostic de performance**

5. Dans un fichier `seed.sql`, peuple `commandes` avec au moins 5000 lignes (`generate_series` ou script de ton choix), réparties sur un nombre plus restreint de `clients`. Ne duplique pas l'email du client sur `commandes` : il doit rester uniquement sur `clients`.
6. Dans un fichier `queries.sql`, regroupe : la requête `EXPLAIN ANALYZE` qui récupère les commandes d'un client donné en filtrant sur `clients.email` (via une jointure avec `commandes`) avant tout index, la commande `CREATE INDEX` correspondante sur la colonne de jointure `commandes.client_id`, puis la même requête `EXPLAIN ANALYZE` relancée après l'index.
7. Dans un fichier `resultats.md`, colle les deux plans d'exécution obtenus (avant/après) et explique en une ou deux phrases la différence observée (opération utilisée, temps d'exécution).

**Livraison**

8. Pousse `migration.sql`, `triggers.sql`, `seed.sql`, `queries.sql` et `resultats.md` sur un dépôt GitHub, et soumets le lien du dépôt.
