[← Module 5 — Jointures et opérations ensemblistes](05-jointures-et-ensembles.md) · [Sommaire](00-introduction.md) · [Module 7 — Définition des données (DDL) →](07-definition-des-donnees.md)

---

# Module 6 — Sous-requêtes et CTE

## Leçon 6.1 — Les sous-requêtes

### Le problème

Certaines questions se répondent en deux temps : « les comptes dont le solde dépasse **la moyenne** ». Il faut d'abord calculer la moyenne, puis l'utiliser. Une sous-requête est une requête **à l'intérieur** d'une autre.

### Les termes

**Sous-requête scalaire** — renvoie **une seule valeur** (1 ligne, 1 colonne) ; utilisable partout où une valeur est admise.
```sql
SELECT numero, solde
FROM comptes
WHERE solde > (SELECT AVG(solde) FROM comptes);
```
Si elle renvoie plus d'une ligne : erreur. Si elle n'en renvoie aucune : NULL.

**Sous-requête multi-lignes** — renvoie une **liste** de valeurs ; utilisée avec `IN`, `ANY`, `ALL`.
```sql
SELECT nom, prenom
FROM clients
WHERE id IN (SELECT client_id FROM comptes WHERE type = 'EPARGNE');
```

**Sous-requête corrélée** — fait référence à une colonne de la requête **extérieure** ; elle est (logiquement) réévaluée pour chaque ligne.
```sql
-- Comptes dont le solde dépasse la moyenne DE LEUR TYPE
SELECT numero, type, solde
FROM comptes AS ext
WHERE solde > (SELECT AVG(solde) FROM comptes AS int WHERE int.type = ext.type);
```

**EXISTS** — vrai si la sous-requête renvoie **au moins une ligne**. Les colonnes renvoyées n'ont pas d'importance.
```sql
-- Clients ayant au moins un virement rejeté
SELECT c.nom, c.prenom
FROM clients c
WHERE EXISTS (
    SELECT 1
    FROM comptes co
    JOIN virements v ON v.compte_source_id = co.id
    WHERE co.client_id = c.id AND v.statut = 'REJETE'
);
```
*Pourquoi `EXISTS` est souvent préférable :* il s'arrête dès la première ligne trouvée, et il ne crée pas de doublons (contrairement à une jointure).

**Sous-requêtes IN** — `col IN (SELECT …)`. Équivalent à `EXISTS` dans la plupart des cas, **sauf avec NULL** : `NOT IN` sur une sous-requête qui renvoie un NULL renvoie **toujours vide**. Règle : pour « n'existe pas », préférez **`NOT EXISTS`**.

**Tables dérivées** — une sous-requête dans le `FROM`, traitée comme une table temporaire (elle doit avoir un alias).
```sql
SELECT segment, COUNT(*)
FROM (
    SELECT CASE WHEN solde >= 1000000 THEN 'Gros' ELSE 'Petit' END AS segment
    FROM comptes
) AS t
GROUP BY segment;
```
*Problème résolu :* réutiliser un calcul (ici `segment`) sans le répéter, et grouper sur une expression calculée.

### Les pièges

- `NOT IN` + NULL.
- `= (SELECT …)` qui renvoie plusieurs lignes en production alors qu'il n'en renvoyait qu'une en test.
- Imbriquer 4 niveaux de sous-requêtes : illisible. C'est le signal pour passer aux CTE (leçon 6.2).

### Exercice 6.1

1. Le ou les virements dont le montant est le plus élevé (sans `ORDER BY … LIMIT`).
2. Les clients qui ont **plus d'un** compte (avec une sous-requête dans le `WHERE`).
3. Pour chaque client, son nombre de comptes, en sous-requête scalaire corrélée dans le `SELECT`.
4. Les comptes qui n'ont **jamais reçu** de virement : écrivez-le avec `NOT IN`, puis avec `NOT EXISTS`. Les deux sont-ils sûrs ici ? Dans quel cas `NOT IN` deviendrait-il faux ?
5. Les employés mieux payés que la moyenne de leur agence.

- [ ] Acquis

---

## Leçon 6.2 — Les expressions de table communes (CTE)

### Le problème

Une requête de reporting réelle enchaîne souvent plusieurs étapes : filtrer, calculer, regrouper, comparer. Avec des sous-requêtes imbriquées, on lit de l'intérieur vers l'extérieur, et c'est vite illisible. Les CTE permettent d'écrire ces étapes **dans l'ordre**, avec des noms.

### Les termes

**Clause WITH** — définit une ou plusieurs requêtes nommées, utilisables ensuite comme des tables.
```sql
WITH virements_valides AS (
    SELECT * FROM virements WHERE statut = 'VALIDE'
)
SELECT compte_source_id, SUM(montant) AS total_emis
FROM virements_valides
GROUP BY compte_source_id;
```

**Plusieurs CTE** — séparées par des virgules ; chacune peut utiliser les précédentes.
```sql
WITH emis AS (
    SELECT compte_source_id AS compte_id, SUM(montant) AS total
    FROM virements WHERE statut = 'VALIDE' GROUP BY compte_source_id
),
recus AS (
    SELECT compte_dest_id AS compte_id, SUM(montant) AS total
    FROM virements WHERE statut = 'VALIDE' GROUP BY compte_dest_id
)
SELECT co.numero,
       COALESCE(r.total, 0) - COALESCE(e.total, 0) AS flux_net
FROM comptes co
LEFT JOIN emis  e ON e.compte_id = co.id
LEFT JOIN recus r ON r.compte_id = co.id
ORDER BY flux_net DESC;
```

**CTE récursives** (`WITH RECURSIVE`) — une CTE qui fait référence à elle-même, pour parcourir des **hiérarchies** (organigramme). Vue en détail à la leçon 12.2.

**Portée d'une CTE** — une CTE n'existe que **le temps de la requête** qui la suit. Elle n'est pas stockée, et une autre requête ne peut pas l'utiliser.

**Matérialisation** — la base peut soit calculer la CTE **une fois** et stocker le résultat (matérialisée), soit l'**intégrer** dans la requête principale comme une sous-requête (inlining) pour mieux optimiser. Depuis PostgreSQL 12, une CTE est intégrée automatiquement si elle n'est **pas récursive**, **sans effet de bord** (un `SELECT` sans fonction volatile) et **référencée une seule fois** ; avant la version 12, elle était toujours calculée à part. On peut forcer le choix avec `AS MATERIALIZED` ou `AS NOT MATERIALIZED`.

**Décomposition de requête** — la vraie compétence : découper un problème complexe en étapes simples, vérifiables **une par une** (on peut exécuter chaque CTE isolément pour contrôler).

### Les pièges

- Croire qu'une CTE est toujours plus rapide qu'une sous-requête (ou toujours plus lente) : c'est le plan d'exécution qui tranche (module 11).
- Faire une CTE pour chaque petit calcul : la lisibilité, pas la quantité.

### Exercice 6.2

1. Réécrivez la question 5 de l'exercice 6.1 avec une CTE.
2. Avec deux CTE : le total émis et le total reçu (virements validés) par **client** (et non par compte), puis le flux net par client.
3. Un rapport mensuel : pour chaque mois, le nombre de virements validés, le montant total, et l'**écart en %** avec le mois précédent (vous pouvez le faire sans fonction de fenêtrage, avec une auto-jointure de la CTE sur elle-même).
4. Exécutez chaque CTE de votre réponse à la question 2 séparément. En quoi cette possibilité aide-t-elle à déboguer ?

- [ ] Acquis

---

## Leçon 6.3 — Patterns de requêtes avancés

### Le problème

Certaines questions reviennent dans tous les métiers, sous des formes différentes. Les reconnaître vous fait gagner des heures : ce sont des « patterns » avec des solutions connues.

### Les termes

**Anti-jointure** — « les A qui n'ont **pas** de B ». Formes : `NOT EXISTS` (recommandée), `LEFT JOIN … WHERE b.id IS NULL`, `EXCEPT`.
*Exemple métier :* clients sans compte actif, comptes sans mouvement depuis 12 mois (comptes dormants, une obligation réglementaire dans beaucoup de pays).

**Semi-jointure** — « les A qui ont **au moins un** B », sans dupliquer A. Formes : `EXISTS`, `IN`.
*Exemple :* clients ayant au moins un virement rejeté (sans répéter le client autant de fois qu'il a de rejets).

**Greatest-per-group** (le plus grand par groupe) — « le compte le mieux doté **de chaque client** », « le dernier virement **de chaque compte** ». Une des questions d'entretien SQL les plus fréquentes.
```sql
-- Version sous-requête corrélée
SELECT co.*
FROM comptes co
WHERE co.solde = (SELECT MAX(solde) FROM comptes c2 WHERE c2.client_id = co.client_id);
```
(Version moderne avec les fonctions de fenêtrage : leçon 12.1. PostgreSQL propose aussi `DISTINCT ON`.)

**Détection de trous** (gap detection) — trouver les absences dans une séquence : numéros de chèques manquants, jours sans transaction, identifiants sautés.
```sql
SELECT g.jour::DATE
FROM generate_series('2025-03-01'::DATE, '2025-03-31'::DATE, '1 day') AS g(jour)
WHERE NOT EXISTS (
    SELECT 1 FROM virements v WHERE v.date_virement::DATE = g.jour::DATE
);
```

**Top-N par groupe** — les *N* plus gros virements **par compte** (généralisation du greatest-per-group). Solution propre avec `ROW_NUMBER()` (leçon 12.1) ou `LATERAL` (leçon 12.3).

**Division relationnelle** — « les A qui ont **tous** les B ». Exemple : les clients qui possèdent **tous** les types de compte.
```sql
SELECT client_id
FROM comptes
GROUP BY client_id
HAVING COUNT(DISTINCT type) = (SELECT COUNT(DISTINCT type) FROM comptes);
```
*Le saviez-vous :* c'est le seul des opérateurs de l'algèbre relationnelle de Codd qui n'a pas de mot-clé SQL dédié.

### Exercice 6.3

1. Les clients qui n'ont **aucun** compte épargne (anti-jointure, deux formes).
2. Pour chaque compte, le virement émis le plus récent (greatest-per-group).
3. Les jours de février 2025 sans aucun virement.
4. Les clients qui ont émis des virements vers **tous** les autres clients d'Abidjan (division relationnelle ; il est possible qu'aucun ne le fasse : votre requête doit alors renvoyer zéro ligne, et vous devez pouvoir le prouver).
5. Pour chaque agence, l'employé le mieux payé. Que se passe-t-il en cas d'égalité ?

- [ ] Acquis

---

[← Module 5 — Jointures et opérations ensemblistes](05-jointures-et-ensembles.md) · [Sommaire](00-introduction.md) · [Module 7 — Définition des données (DDL) →](07-definition-des-donnees.md)
