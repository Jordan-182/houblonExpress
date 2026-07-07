-- ============================================================
-- Triggers d'intégrité sur la table articles
-- ============================================================

-- -----------------------
-- Trigger 1 : mise à jour automatique de date_modification
-- -----------------------

-- La fonction
CREATE FUNCTION update_article_date()
RETURNS TRIGGER AS $$
BEGIN
    NEW.date_modification := now();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Le trigger qui l'appelle
CREATE TRIGGER trg_update_article_date
BEFORE UPDATE ON articles
FOR EACH ROW
EXECUTE FUNCTION update_article_date();

-- -----------------------
-- Trigger 2 : interdiction d'un quantite_stock négatif
-- -----------------------

-- La fonction
CREATE FUNCTION negative_stock_check()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.quantite_stock < 0 THEN
        RAISE EXCEPTION 'Le stock pour un article ne peut pas être négatif (reçu : %)', NEW.quantite_stock;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Le trigger qui l'appelle
CREATE TRIGGER trg_negative_stock_check
BEFORE INSERT OR UPDATE ON articles
FOR EACH ROW
EXECUTE FUNCTION negative_stock_check();

-- ============================================================
-- Tests
-- ============================================================

-- Test 1 : mise à jour normale -> date_modification doit changer toute seule
SELECT id, nom, date_modification FROM articles WHERE id = 1;
-- On note la date de modification avant l'update

UPDATE articles SET nom = 'IPA' WHERE id = 1;
-- On ne modifie que le nom, jamais date_modification directement

SELECT id, nom, date_modification FROM articles WHERE id = 1;
-- Résultat attendu : nom = 'IPA' ET date_modification a changé automatiquement

-- Test 2 : stock négatif -> doit être rejeté
UPDATE articles SET quantite_stock = -2 WHERE id = 1;
-- Résultat attendu : erreur "Le stock pour un article ne peut pas être négatif (reçu : -2)",
-- la transaction est annulée et quantite_stock reste inchangé