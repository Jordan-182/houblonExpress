CREATE TABLE clients (
    id SERIAL PRIMARY KEY,
    nom VARCHAR(100) NOT NULL,
    email VARCHAR(150) UNIQUE NOT NULL
);

CREATE TABLE articles (
    id SERIAL PRIMARY KEY,
    nom VARCHAR(100) NOT NULL,
    quantite_stock INTEGER NOT NULL DEFAULT 0,
    date_modification TIMESTAMP NOT NULL DEFAULT now()
);

CREATE TABLE commandes (
    id SERIAL PRIMARY KEY,
    client_id INTEGER NOT NULL REFERENCES clients(id),
    montant NUMERIC(10, 2) NOT NULL,
    date_commande TIMESTAMP NOT NULL DEFAULT now()
);

CREATE TABLE lignes_commande (
    commande_id INTEGER NOT NULL REFERENCES commandes(id),
    article_id INTEGER NOT NULL REFERENCES articles(id),
    quantite INTEGER NOT NULL DEFAULT 1,
    PRIMARY KEY (commande_id, article_id)
);


-- Jeu de données de test pour Houblon Express
-- A executer sur le schema initial (schema_initial.sql) tel quel,
-- avant de commencer les chantiers du brief (migration, triggers, perf).

-- Nettoyage (ordre inverse des FK) pour pouvoir relancer le script plusieurs fois
TRUNCATE TABLE lignes_commande, commandes, articles, clients RESTART IDENTITY CASCADE;

-- Clients
INSERT INTO clients (nom, email) VALUES
    ('Alice Dubois',     'alice.dubois@example.com'),
    ('Benoit Martin',    'benoit.martin@example.com'),
    ('Chloe Petit',      'chloe.petit@example.com'),
    ('David Bernard',    'david.bernard@example.com'),
    ('Emma Leroy',       'emma.leroy@example.com'),
    ('Hugo Fontaine',    'hugo.fontaine@example.com');

-- Articles (bieres du catalogue)
INSERT INTO articles (nom, quantite_stock, date_modification) VALUES
    ('IPA Houblon Sauvage',        120, now()),
    ('Blonde Terroir',             200, now()),
    ('Stout Cafe Torrefie',         45, now()),
    ('Triple Abbaye',               80, now()),
    ('Pale Ale Citrus',            150, now()),
    ('Ambree Automnale',            60, now()),
    ('IPA Session Faible Degre',     0, now()),  -- rupture de stock, cf. bug du brief
    ('Weizen Bananee',              90, now());

-- Commandes (montant coherent avec les lignes ci-dessous)
INSERT INTO commandes (client_id, montant, date_commande) VALUES
    (1,  24.50, now() - interval '10 days'),
    (1,  12.00, now() - interval '3 days'),
    (2,  36.75, now() - interval '7 days'),
    (3,   8.90, now() - interval '1 day'),
    (4,  45.20, now() - interval '15 days'),
    (5,  19.60, now() - interval '2 days'),
    (6,  30.00, now() - interval '5 days');

-- Lignes de commande
INSERT INTO lignes_commande (commande_id, article_id, quantite) VALUES
    (1, 1, 2),
    (1, 2, 1),
    (2, 4, 1),
    (3, 3, 3),
    (3, 5, 2),
    (4, 2, 1),
    (5, 4, 2),
    (5, 6, 1),
    (6, 5, 2),
    (7, 1, 1),
    (7, 8, 2);