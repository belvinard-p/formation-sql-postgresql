[← Module 11 — Index et performance](11-index-et-performance.md) · [Sommaire](00-introduction.md) · [Module 13 — Sécurité et fiabilité →](13-securite-et-fiabilite.md)

---

# Module 12 — SQL avancé

## Leçon 12.1 — Les fonctions de fenêtrage

### Le problème

`GROUP BY` résume les lignes et les **fait disparaître** : on obtient le total par client, mais on perd le détail des comptes. Comment afficher **chaque** compte **et**, sur la même ligne, le total de son client, son rang, ou un cumul ? C'est le rôle des fonctions de fenêtrage, probablement l'outil SQL le plus puissant pour l'analyse.

### Les termes

**Clause OVER** — transforme une fonction en fonction de fenêtrage : elle calcule sur un ensemble de lignes (la « fenêtre ») **sans les regrouper**.
```sql
SELECT numero, client_id, solde,
       SUM(solde) OVER () AS total_banque
FROM comptes;
```

**PARTITION BY** — découpe la fenêtre en groupes (comme `GROUP BY`, mais sans fusionner les lignes).
```sql
SELECT numero, client_id, solde,
       SUM(solde) OVER (PARTITION BY client_id) AS total_client,
       ROUND(100 * solde / NULLIF(SUM(solde) OVER (PARTITION BY client_id), 0), 1) AS part_pct
FROM comptes;
```
(Le `NULLIF` de la leçon 3.3 évite la division par zéro pour Moussa Diallo, dont l'unique compte a un solde nul. Retirez-le pour voir l'erreur.)

**Ordre de fenêtre** (`ORDER BY` dans `OVER`) — ordonne les lignes **dans** chaque partition ; indispensable pour les rangs et les cumuls.

**Fonctions de rang**
- `ROW_NUMBER()` — 1, 2, 3, 4 (toujours unique).
- `RANK()` — 1, 2, 2, 4 (ex æquo, puis saut).
- `DENSE_RANK()` — 1, 2, 2, 3 (ex æquo, sans saut).
- `NTILE(n)` — répartit en *n* groupes (quartiles, déciles).
```sql
-- Top-N par groupe : les 2 plus gros virements émis par chaque compte
SELECT *
FROM (
    SELECT v.*, ROW_NUMBER() OVER (PARTITION BY compte_source_id ORDER BY montant DESC) AS rang
    FROM virements v
) t
WHERE rang <= 2;
```

**Fonctions de décalage** — `LAG(col)` (valeur de la ligne précédente), `LEAD(col)` (suivante), `FIRST_VALUE`, `LAST_VALUE`.
```sql
SELECT id, compte_source_id, date_virement,
       date_virement - LAG(date_virement) OVER (PARTITION BY compte_source_id ORDER BY date_virement) AS ecart
FROM virements;
```

**Agrégats en fenêtre** — `SUM`, `AVG`, `COUNT`, `MIN`, `MAX` avec `OVER` : cumuls, moyennes mobiles.

**Clauses de cadre** (frame) — précisent **quelles lignes** de la partition entrent dans le calcul, par rapport à la ligne courante.
```sql
SUM(montant) OVER (PARTITION BY compte_source_id ORDER BY date_virement
                   ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS cumul
AVG(montant) OVER (ORDER BY date_virement ROWS BETWEEN 2 PRECEDING AND CURRENT ROW) AS moyenne_mobile_3
```
*Piège :* avec un `ORDER BY` et **sans** cadre explicite, le cadre par défaut est `RANGE BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW`, qui inclut les ex æquo de la ligne courante, et `LAST_VALUE` renvoie alors… la ligne courante. Précisez toujours le cadre quand il compte.

Les fonctions de fenêtrage s'évaluent **après** `WHERE`, `GROUP BY` et `HAVING` : pour filtrer sur leur résultat, il faut une sous-requête ou une CTE (comme dans l'exemple Top-N).

### Exercice 12.1

1. Chaque compte avec son rang par solde décroissant dans la banque (`ROW_NUMBER`, `RANK`, `DENSE_RANK` côte à côte). Où diffèrent-ils ? Créez une égalité de solde pour le voir.
2. Le solde cumulé des virements validés **par compte source**, dans l'ordre chronologique.
3. Pour chaque virement, l'écart de montant avec le virement précédent du même compte.
4. Refaites la question « le compte le mieux doté de chaque client » (leçon 6.3) avec `ROW_NUMBER`. Quelle version préférez-vous ?
5. Répartissez les clients en 4 quartiles de patrimoine total (`NTILE`).
6. Reprenez l'exercice 6.2.3 (écart mensuel) avec `LAG`. Comparez la longueur et la lisibilité.

- [ ] Acquis

---

## Leçon 12.2 — Les requêtes récursives

### Le problème

Certaines données sont des **arbres** ou des **graphes** : organigramme (employé → manager → manager…), arborescence de comptes comptables, chaîne de virements. On ne connaît pas la profondeur à l'avance : impossible d'écrire « le bon nombre » d'auto-jointures. Les CTE récursives parcourent la structure jusqu'au bout.

### Les termes

Une CTE récursive a deux parties, liées par `UNION ALL` :

**Membre d'ancrage** (anchor member) — le point de départ (exécuté une fois).
**Membre récursif** (recursive member) — ce qui s'ajoute à chaque tour, en joignant la CTE à elle-même.

```sql
WITH RECURSIVE organigramme AS (
    -- ancrage : le sommet
    SELECT id, nom, poste, manager_id, 1 AS niveau, nom::TEXT AS chemin
    FROM employes
    WHERE manager_id IS NULL

    UNION ALL

    -- récursion : les subordonnés des lignes déjà trouvées
    SELECT e.id, e.nom, e.poste, e.manager_id, o.niveau + 1, o.chemin || ' > ' || e.nom
    FROM employes e
    JOIN organigramme o ON e.manager_id = o.id
)
SELECT niveau, nom, poste, chemin
FROM organigramme
ORDER BY chemin;
```

**Conditions d'arrêt** — la récursion s'arrête quand le membre récursif **ne renvoie plus aucune ligne**. Si les données forment une boucle, elle ne s'arrête jamais : il faut une garde (profondeur maximale, détection de cycle).

**Requêtes hiérarchiques** — descendre (tous les subordonnés d'un manager) ou remonter (toute la chaîne hiérarchique d'un employé).

**Détection de cycles** — mémoriser le chemin parcouru et arrêter si on repasse par un nœud déjà vu.
```sql
-- PostgreSQL 14+ : clause CYCLE
WITH RECURSIVE chaine AS (...)
CYCLE id SET est_cycle USING chemin_ids
SELECT ...
```
Ou, à la main, avec un tableau : `WHERE NOT e.id = ANY(o.chemin_ids)`.

**Construction de chemin** — accumuler le parcours (`chemin || ' > ' || nom`, ou un tableau `ARRAY[...]`) pour afficher ou trier l'arborescence.

### Exercice 12.2

1. Affichez l'organigramme avec une indentation par niveau (indice : `REPEAT('  ', niveau)`).
2. Tous les subordonnés, directs et indirects, de « Aka Pauline ».
3. La chaîne hiérarchique complète de « Sylla Karim » jusqu'au directeur général (récursion en remontant).
4. La masse salariale de chaque manager **en incluant toute son équipe**.
5. Ajoutez un cycle volontaire (`UPDATE employes SET manager_id = 9 WHERE id = 1;` dans une transaction), relancez la question 2 et observez. Protégez la requête contre les cycles, puis `ROLLBACK`.
6. Générez avec une CTE récursive les 12 mois de 2025, sans `generate_series`.

- [ ] Acquis

---

## Leçon 12.3 — Fonctionnalités avancées de données

### Le problème

Toutes les données ne rentrent pas dans des colonnes simples : documents JSON reçus d'une API, listes, recherche dans du texte libre, tableaux croisés. Les SGBD modernes (PostgreSQL en tête) offrent des outils pour les traiter **en SQL**, sans tout extraire dans l'application.

### Les termes

**Fonctions JSON** — PostgreSQL a deux types : `JSON` (texte) et `JSONB` (binaire, indexable, recommandé).
```sql
CREATE TABLE exercices.evenements (id SERIAL PRIMARY KEY, donnees JSONB NOT NULL);
INSERT INTO exercices.evenements (donnees) VALUES
('{"type": "connexion", "client_id": 1, "canal": "mobile", "ip": "10.0.0.5"}'),
('{"type": "virement", "client_id": 2, "montant": 50000, "tags": ["loyer", "mensuel"]}');

SELECT donnees->>'type' AS type,                -- ->> : extrait en texte
       (donnees->>'client_id')::INT AS client_id,
       donnees->'tags' AS tags                   -- -> : extrait en JSON
FROM exercices.evenements
WHERE donnees @> '{"type": "virement"}';         -- @> : « contient »
```
*À savoir :* le JSON en base est pratique pour des données variables (journaux, réponses d'API), mais ce n'est pas un substitut au modèle relationnel pour les données métier structurées.

**Opérations sur les tableaux** — type `ARRAY`, `ANY`, `unnest` (transforme un tableau en lignes), `array_agg` (l'inverse).
```sql
SELECT client_id, array_agg(numero ORDER BY numero) AS comptes
FROM comptes GROUP BY client_id;
```

**Pivot** (tableau croisé) — transformer des lignes en colonnes : statuts en colonnes, mois en lignes. En SQL standard, avec l'agrégation conditionnelle :
```sql
SELECT DATE_TRUNC('month', date_virement)::DATE AS mois,
       COUNT(*) FILTER (WHERE statut = 'VALIDE')     AS valides,
       COUNT(*) FILTER (WHERE statut = 'REJETE')     AS rejetes,
       COUNT(*) FILTER (WHERE statut = 'EN_ATTENTE') AS en_attente
FROM virements
GROUP BY 1
ORDER BY 1;
```

**Jointures latérales** (`LATERAL`) — une sous-requête du `FROM` qui peut utiliser les colonnes des tables **à sa gauche**. Une sorte de « boucle pour chaque ligne », idéale pour le Top-N par groupe.
```sql
-- Les 2 derniers virements de chaque compte
SELECT co.numero, d.date_virement, d.montant
FROM comptes co
CROSS JOIN LATERAL (
    SELECT v.date_virement, v.montant
    FROM virements v
    WHERE v.compte_source_id = co.id
    ORDER BY v.date_virement DESC
    LIMIT 2
) d;
```

**Colonnes générées** — colonnes calculées automatiquement à partir d'autres, stockées et toujours à jour.
```sql
ALTER TABLE exercices.clients_copie
ADD COLUMN nom_complet TEXT GENERATED ALWAYS AS (prenom || ' ' || nom) STORED;
```
*Problème résolu :* une dénormalisation contrôlée (leçon 9.2) sans risque d'incohérence.

**Recherche plein texte** — chercher des mots dans du texte libre, avec gestion des variantes (pluriels, conjugaisons) et classement par pertinence. `tsvector` (texte indexé) et `tsquery` (recherche).
```sql
SELECT id, libelle
FROM virements
WHERE to_tsvector('french', COALESCE(libelle, '')) @@ to_tsquery('french', 'remboursements');
-- trouve "Remboursement" malgré le pluriel
```
Bien plus puissant (et indexable avec GIN) que `LIKE '%…%'`.

### Exercice 12.3

1. Ajoutez 5 événements JSON variés (connexions, virements, échecs d'authentification) et écrivez : le nombre d'événements par type ; les échecs d'authentification par client ; les événements dont le tag contient « loyer ».
2. Pour chaque client, la liste de ses numéros de compte dans une seule colonne (`array_agg`), puis l'inverse avec `unnest`.
3. Un tableau croisé : agences en lignes, types de compte en colonnes, solde total dans les cellules.
4. Avec `LATERAL`, le plus gros virement reçu par chaque client.
5. Ajoutez une colonne générée `age_compte_jours` à une copie de `comptes`. Est-ce possible avec `CURRENT_DATE` ? Pourquoi ?
6. Recherchez en plein texte les virements dont le libellé parle d'« épargne ».

- [ ] Acquis

---

[← Module 11 — Index et performance](11-index-et-performance.md) · [Sommaire](00-introduction.md) · [Module 13 — Sécurité et fiabilité →](13-securite-et-fiabilite.md)
