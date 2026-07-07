-- ============================================================
-- Volet 3 : diagnostic de performance
-- ============================================================

-- -----------------------
-- 1. Plan d'execution AVANT index
-- -----------------------

EXPLAIN ANALYZE
SELECT * FROM commandes AS co JOIN clients AS cl ON co.client_id = cl.id WHERE cl.email = 'alice.dubois@example.com';

-- -----------------------
-- 2. Creation de l'index sur la colonne de jointure
-- -----------------------

CREATE INDEX idx_commandes_client_id ON commandes (client_id);

-- -----------------------
-- 3. Plan d'execution APRES index
-- -----------------------

EXPLAIN ANALYZE
SELECT * FROM commandes AS co JOIN clients AS cl ON co.client_id = cl.id WHERE cl.email = 'alice.dubois@example.com';