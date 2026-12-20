-- =====================================================================
-- Formation SQL pas à pas — PostgreSQL
-- Fichier : 02_table_test_1M.sql
-- Rôle    : crée la table exercices.mouvements (1 000 000 de lignes
--           aléatoires) pour les exercices du module 11 (index et
--           performance).
-- Usage   : psql "<chaîne de connexion>" -f sql/02_table_test_1M.sql
-- Note    : la création prend de quelques secondes à une minute.
--           Les valeurs sont aléatoires : vos résultats différeront
--           légèrement de ceux d'une autre personne.
--           Supprimez la table après le module 11 (DROP TABLE en fin
--           de fichier) pour libérer de l'espace, notamment sur une
--           offre gratuite (Neon : 1 Go par projet).
-- Licence : MIT
-- =====================================================================

CREATE SCHEMA IF NOT EXISTS exercices;
DROP TABLE IF EXISTS exercices.mouvements;

CREATE TABLE exercices.mouvements AS
SELECT g AS id,
       (random() * 100000)::INT AS compte_id,
       (random() * 1000000)::NUMERIC(15,2) AS montant,
       TIMESTAMP '2020-01-01' + random() * INTERVAL '5 years' AS date_mvt,
       (ARRAY['VALIDE','REJETE','EN_ATTENTE'])[1 + (random() * 2)::INT] AS statut
FROM generate_series(1, 1000000) AS g;
ANALYZE exercices.mouvements;

-- Vérification : doit renvoyer 1000000
SELECT COUNT(*) AS nb_lignes FROM exercices.mouvements;

-- Taille occupée par la table
SELECT pg_size_pretty(pg_total_relation_size('exercices.mouvements')) AS taille;

-- À exécuter après le module 11 pour libérer l'espace :
-- DROP TABLE exercices.mouvements;
