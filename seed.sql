-- Volet 3 : peuplement de commandes pour le diagnostic de performance
-- Prerequis : schema_initial.sql (avec ses 6 clients) + migration.sql deja appliques
-- (commandes.id et commandes.client_id sont des UUID a ce stade)

-- On vide commandes (CASCADE vide aussi lignes_commande, qui la reference)
-- mais on garde les clients intacts : ce sont eux qu'on va reutiliser en FK.
TRUNCATE TABLE lignes_commande, commandes CASCADE;

-- On recupere une seule fois la liste des id clients dans un tableau.
-- (une sous-requete non correlee dans le SELECT ne serait evaluee qu'une
-- seule fois par Postgres et donnerait toujours le meme client)
WITH client_ids AS (
    SELECT array_agg(id) AS ids FROM clients
)
INSERT INTO commandes (client_id, montant, date_commande)
SELECT
    ids[1 + floor(random() * array_length(ids, 1))::int],
    round((random() * 195 + 5)::numeric, 2),
    now() - (random() * interval '730 days')
FROM generate_series(1, 5000), client_ids;
