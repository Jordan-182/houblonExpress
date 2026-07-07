-- ============================================================
-- Migration des clés primaires : SERIAL/composite -> UUID (uuidv7)
-- ============================================================


-- Décisions prises pour les ID des différentes tables :
--
-- clients  -> SERIAL migré vers UUID (uuidv7)
--   Avantage : un id séquentiel exposé côté API publique permettrait à un
--   concurrent de deviner le nombre de clients de Houblon Express (données
--   sensibles). Un UUID ne révèle aucune information sur le volume. De plus,
--   avec un ID SERIAL il serait facile de deviner l'ID d'un client.
--   Inconvénient : un UUID (16 octets) est plus lourd qu'un entier (4/8 octets),
--   moins lisible pour un humain lors d'un debug, et alourdit un peu la taille
--   des index par rapport à un SERIAL/BIGSERIAL.
--
-- commandes -> SERIAL migré vers UUID (uuidv7)
--   Avantage : évite de laisser transparaître le nombre de commandes en cours
--   (information sensible pour la concurrence, et pour l'image de marque vis-à-vis
--   des clients). Permet aussi de répliquer les commandes entre plusieurs bases
--   régionales sans collision d'id (contrairement à un SERIAL, généré
--   indépendamment par chaque base).
--   Inconvénient : mêmes limites que pour clients (poids de stockage, lisibilité,
--   index plus volumineux).
--
-- articles -> reste en SERIAL
--   Avantage : le catalogue d'articles est une donnée centralisée (pas de
--   création indépendante par plusieurs bases régionales) et son volume (nombre
--   de bières au catalogue) n'est pas une information sensible à protéger,
--   contrairement au nombre de clients ou de commandes. SERIAL reste donc plus
--   simple, plus léger et plus lisible.
--   Inconvénient : si le catalogue devait un jour être partagé/répliqué entre
--   plusieurs bases régionales (ex: gestion indépendante par des partenaires),
--   un SERIAL redeviendrait sujet aux collisions d'id et il faudrait alors
--   migrer vers UUID comme pour clients/commandes.

-- Stratégie de migration ("expand / contract") :
-- On ne peut pas convertir directement une colonne SERIAL en UUID (les valeurs
-- entières n'ont pas de correspondance directe avec un UUID), et il est interdit
-- d'utiliser DROP TABLE / CREATE TABLE. On procède donc uniquement avec des
-- ALTER TABLE :
--   1. Expand : on ajoute une nouvelle colonne UUID (_new) à côté de chaque
--      colonne à migrer (PK et FK concernées), sans toucher aux colonnes
--      existantes.
--   2. On peuple ces nouvelles colonnes : uuidv7() pour les PK, et un
--      UPDATE ... FROM ... qui fait la correspondance ancien id -> nouvel id
--      pour les FK, en s'appuyant sur les anciennes colonnes encore présentes.
--      C'est pour ça qu'on garde les anciennes colonnes vivantes jusqu'à ce que
--      TOUTES les tables aient été peuplées : lignes_commande a par exemple
--      besoin de l'ancien commandes.id pour retrouver le bon commandes.id_new.
--   3. Contract : une fois toutes les nouvelles colonnes peuplées et cohérentes,
--      on bascule les contraintes (on supprime les FK avant les PK qu'elles
--      référencent), on supprime les anciennes colonnes, on renomme les
--      nouvelles à la place des anciennes, puis on recrée PK/FK sur les
--      nouvelles colonnes. Les séquences SERIAL devenues inutiles sont
--      supprimées automatiquement par Postgres via le DROP COLUMN (elles sont
--      OWNED BY la colonne qu'elles alimentaient).

-- -----------------------
-- Table clients
-- -----------------------

-- 1. Ajout de la nouvelle colonne UUID
ALTER TABLE clients ADD COLUMN id_new UUID DEFAULT uuidv7();

-- 2. Peuplement des lignes existantes (le DEFAULT ne s'applique qu'aux futurs INSERT)
UPDATE clients SET id_new = uuidv7() WHERE id_new IS NULL;

-- 3. Contrainte NOT NULL sur la nouvelle colonne avant de basculer la PK
ALTER TABLE clients ALTER COLUMN id_new SET NOT NULL;

-- -----------------------
-- Table commandes
-- -----------------------

-- 1. Nouvelle colonne UUID pour la PK de commandes
ALTER TABLE commandes ADD COLUMN id_new UUID DEFAULT uuidv7();
UPDATE commandes SET id_new = uuidv7() WHERE id_new IS NULL;
ALTER TABLE commandes ALTER COLUMN id_new SET NOT NULL;

-- 2. Nouvelle colonne UUID pour la FK vers clients
ALTER TABLE commandes ADD COLUMN client_id_new UUID;

UPDATE commandes
SET client_id_new = clients.id_new
FROM clients
WHERE commandes.client_id = clients.id;

ALTER TABLE commandes ALTER COLUMN client_id_new SET NOT NULL;

-- -----------------------
-- Table lignes_commande
-- -----------------------

-- Nouvelle colonne UUID pour la FK vers commandes (article_id ne change pas)
ALTER TABLE lignes_commande ADD COLUMN commande_id_new UUID;

UPDATE lignes_commande
SET commande_id_new = commandes.id_new
FROM commandes
WHERE lignes_commande.commande_id = commandes.id;

ALTER TABLE lignes_commande ALTER COLUMN commande_id_new SET NOT NULL;

-- -----------------------
-- Suppression des anciennes contraintes (FK d'abord, puis PK)
-- -----------------------

ALTER TABLE commandes DROP CONSTRAINT commandes_client_id_fkey;
ALTER TABLE lignes_commande DROP CONSTRAINT lignes_commande_commande_id_fkey;

ALTER TABLE clients DROP CONSTRAINT clients_pkey;
ALTER TABLE commandes DROP CONSTRAINT commandes_pkey;

-- -----------------------
-- Finalisation clients
-- -----------------------

ALTER TABLE clients DROP COLUMN id;
ALTER TABLE clients RENAME COLUMN id_new TO id;
ALTER TABLE clients ADD PRIMARY KEY (id);

-- -----------------------
-- Finalisation commandes
-- -----------------------

ALTER TABLE commandes DROP COLUMN id;
ALTER TABLE commandes RENAME COLUMN id_new TO id;
ALTER TABLE commandes ADD PRIMARY KEY (id);

ALTER TABLE commandes DROP COLUMN client_id;
ALTER TABLE commandes RENAME COLUMN client_id_new TO client_id;
ALTER TABLE commandes ADD CONSTRAINT commandes_client_id_fkey
    FOREIGN KEY (client_id) REFERENCES clients(id);

-- -----------------------
-- Finalisation lignes_commande
-- -----------------------

ALTER TABLE lignes_commande DROP CONSTRAINT lignes_commande_pkey;
ALTER TABLE lignes_commande DROP COLUMN commande_id;
ALTER TABLE lignes_commande RENAME COLUMN commande_id_new TO commande_id;
ALTER TABLE lignes_commande ADD CONSTRAINT lignes_commande_commande_id_fkey
    FOREIGN KEY (commande_id) REFERENCES commandes(id);
ALTER TABLE lignes_commande ADD PRIMARY KEY (commande_id, article_id);