# Volet 3 — Diagnostic de performance

## Plan d'exécution AVANT index

Requête :
```sql
SELECT * FROM commandes AS co
JOIN clients AS cl ON co.client_id = cl.id
WHERE cl.email = 'alice.dubois@example.com';
```

```
 Hash Join  (cost=1.09..120.48 rows=833 width=598) (actual time=0.096..2.633 rows=862.00 loops=1)
   Hash Cond: (co.client_id = cl.id)
   Buffers: shared hit=48
   ->  Seq Scan on commandes co  (cost=0.00..97.00 rows=5000 width=46) (actual time=0.020..1.350 rows=5000.00 loops=1)
         Buffers: shared hit=47
   ->  Hash  (cost=1.07..1.07 rows=1 width=552) (actual time=0.034..0.036 rows=1.00 loops=1)
         Buckets: 1024  Batches: 1  Memory Usage: 9kB
         Buffers: shared hit=1
         ->  Seq Scan on clients cl  (cost=0.00..1.07 rows=1 width=552) (actual time=0.014..0.017 rows=1.00 loops=1)
               Filter: ((email)::text = 'alice.dubois@example.com'::text)
               Rows Removed by Filter: 5
               Buffers: shared hit=1
 Planning:
   Buffers: shared hit=225
 Planning Time: 3.861 ms
 Execution Time: 3.046 ms
```

## Index créé

```sql
CREATE INDEX idx_commandes_client_id ON commandes (client_id);
```

## Plan d'exécution APRÈS index

Même requête :
```sql
SELECT * FROM commandes AS co
JOIN clients AS cl ON co.client_id = cl.id
WHERE cl.email = 'alice.dubois@example.com';
```

```
 Nested Loop  (cost=14.74..81.56 rows=833 width=598) (actual time=0.243..1.046 rows=862.00 loops=1)
   Buffers: shared hit=48 read=2
   ->  Seq Scan on clients cl  (cost=0.00..1.07 rows=1 width=552) (actual time=0.026..0.031 rows=1.00 loops=1)
         Filter: ((email)::text = 'alice.dubois@example.com'::text)
         Rows Removed by Filter: 5
         Buffers: shared hit=1
   ->  Bitmap Heap Scan on commandes co  (cost=14.74..72.15 rows=833 width=46) (actual time=0.212..0.650 rows=862.00 loops=1)
         Recheck Cond: (client_id = cl.id)
         Heap Blocks: exact=47
         Buffers: shared hit=47 read=2
         ->  Bitmap Index Scan on idx_commandes_client_id  (cost=0.00..14.53 rows=833 width=0) (actual time=0.173..0.174 rows=862.00 loops=1)
               Index Cond: (client_id = cl.id)
               Index Searches: 1
               Buffers: shared read=2
 Planning:
   Buffers: shared hit=25 read=1
 Planning Time: 0.996 ms
 Execution Time: 1.307 ms
```

## Analyse

Avant l'index, Postgres doit lire **toute** la table `commandes` (les 5000 lignes, via un "Seq Scan") pour trouver les commandes du bon client. Après avoir créé l'index sur `commandes.client_id`, Postgres utilise cet index pour aller chercher directement les ~862 lignes du client concerné, sans parcourir toute la table. Le temps d'exécution passe d'environ **2.7 ms à 1.3 ms**, soit environ deux fois plus rapide. Avec seulement 5000 lignes l'écart reste faible, mais il se creuserait beaucoup plus sur une table de plusieurs millions de commandes.
