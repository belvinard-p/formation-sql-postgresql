[← Module 10 — Transactions et concurrence](10-transactions-et-concurrence.md) · [Sommaire](00-introduction.md) · [Module 12 — SQL avancé →](12-sql-avance.md)

---

# Module 11 — Index et performance

## Leçon 11.1 — Les index

### Le problème

Pour trouver le compte `CI-0007` sans index, la base lit **toutes** les lignes de la table. Sur 12 lignes, c'est instantané ; sur 50 millions, c'est plusieurs secondes, et la requête bloque des ressources pour tous les autres. Un index fonctionne comme l'index d'un livre : il indique directement où se trouvent les lignes.

### Les termes

**Index B-tree** (arbre équilibré) — l'index par défaut. Les valeurs sont **triées** dans un arbre ; on trouve une valeur en quelques lectures, même sur des milliards de lignes.
- *Sert pour :* `=`, `<`, `>`, `BETWEEN`, `IN`, `ORDER BY`, `LIKE 'texte%'` (préfixe).
```sql
CREATE INDEX idx_virements_date ON virements (date_virement);
```

**Index hash** — uniquement pour l'égalité (`=`). Rarement plus intéressant qu'un B-tree en PostgreSQL ; à connaître surtout pour les entretiens.

**Index composite** (multi-colonnes) — un index sur plusieurs colonnes, dans un **ordre** donné.
```sql
CREATE INDEX idx_virements_source_date ON virements (compte_source_id, date_virement);
```
Il sert pour un filtre sur `compte_source_id`, ou sur `compte_source_id` **et** `date_virement`, mais pas (ou mal) pour un filtre sur `date_virement` seule. Comme un annuaire trié par nom puis prénom : inutile pour chercher tous les « Koffi ».

**Index unique** — garantit l'unicité. Créé automatiquement par `PRIMARY KEY` et `UNIQUE`.

**Index couvrant** (covering index) — un index qui contient **toutes** les colonnes dont la requête a besoin : la base répond sans lire la table (*index-only scan*).
```sql
CREATE INDEX idx_comptes_client_incl ON comptes (client_id) INCLUDE (solde);
```

**Index partiel** — n'indexe que les lignes qui respectent une condition : plus petit, plus rapide.
```sql
CREATE INDEX idx_virements_en_attente ON virements (date_virement) WHERE statut = 'EN_ATTENTE';
```
*Cas idéal :* une petite fraction des lignes est constamment interrogée (les virements en attente parmi des millions de validés).

### Le coût des index

Un index n'est **pas gratuit** :
- chaque `INSERT`, `UPDATE`, `DELETE` doit aussi mettre à jour **tous** les index de la table ;
- il occupe de l'espace disque et de la mémoire.

Règle : indexer ce qui est **réellement** filtré, joint ou trié souvent, et en particulier **les clés étrangères** (PostgreSQL ne le fait pas automatiquement).

### Exercice 11.1

Créez la table de test volumineuse (1 million de lignes, environ 70 Mo) en exécutant [`sql/02_table_test_1M.sql`](../sql/02_table_test_1M.sql). Supprimez-la à la fin du module pour libérer l'espace.

1. Mesurez (`\timing` dans psql) : `SELECT * FROM exercices.mouvements WHERE compte_id = 4242;`
2. Créez un index sur `compte_id`, puis remesurez. Quel gain ?
3. Créez un index composite `(compte_id, date_mvt)`. Testez un filtre sur `compte_id` seul, puis sur `date_mvt` seul. Que constatez-vous ?
4. Créez un index partiel pour les mouvements en attente et comparez sa taille à celle d'un index complet : `SELECT pg_size_pretty(pg_relation_size('nom_index'));`
5. Quelles colonnes de la mini-banque mériteraient un index ? Justifiez chacune.

- [ ] Acquis

---

## Leçon 11.2 — La planification des requêtes

### Le problème

SQL est **déclaratif** : vous dites *quoi*, la base décide *comment*. Le composant qui décide s'appelle l'optimiseur (ou planificateur). Quand une requête est lente, il faut **lire son plan** pour comprendre ce que la base a choisi, au lieu de deviner.

### Les termes

**Plan d'exécution** — l'arbre des opérations choisi par la base.
```sql
EXPLAIN SELECT * FROM virements WHERE compte_source_id = 1;
EXPLAIN ANALYZE SELECT * FROM virements WHERE compte_source_id = 1;  -- exécute vraiment et mesure
```
`EXPLAIN ANALYZE` **exécute** la requête : attention avec un `UPDATE` ou `DELETE` (enveloppez-le dans `BEGIN; … ROLLBACK;`).

**Parcours de table** (Seq Scan) — lecture de toute la table. Pas forcément mauvais : sur une petite table, ou quand on lit la majorité des lignes, c'est le plus rapide.

**Parcours d'index** — `Index Scan` (index puis table), `Index Only Scan` (index seul, cf. index couvrant), `Bitmap Index Scan` (l'index marque les pages à lire, puis lecture groupée ; efficace pour un nombre moyen de lignes).

**Algorithmes de jointure**
- **Nested Loop** — pour chaque ligne de A, chercher dans B. Excellent si A est petit et B indexé.
- **Hash Join** — construire une table de hachage du plus petit côté, puis parcourir l'autre. Bon pour de gros volumes sur une égalité.
- **Merge Join** — trier les deux côtés et les fusionner. Bon quand les données sont déjà triées (index).

**Estimations de cardinalité** — le nombre de lignes que l'optimiseur **pense** obtenir à chaque étape (`rows=` dans le plan). C'est la clé de tout : une estimation fausse (1 ligne prévue, 1 million réelles) mène à un mauvais algorithme. Dans `EXPLAIN ANALYZE`, comparez `rows` estimé et `actual rows`.

**Estimations de coût** — `cost=0.00..431.00` : une unité arbitraire (lectures disque, CPU) que l'optimiseur minimise. Le premier nombre est le coût avant la première ligne, le second le coût total.

### Exercice 11.2

Sur la table `exercices.mouvements` :

1. `EXPLAIN ANALYZE` d'une recherche par `compte_id` **avant** et **après** l'index : notez le type de parcours, le temps, les lignes estimées et réelles.
2. `EXPLAIN ANALYZE SELECT * FROM exercices.mouvements WHERE montant > 10;` : pourquoi la base fait-elle un Seq Scan même avec un index sur `montant` ?
3. Sur la mini-banque, lisez le plan d'une jointure `clients` / `comptes` / `virements`. Quel algorithme de jointure est choisi ? Pourquoi, d'après vous, sur ces volumes ?
4. Collez un plan sur explain.depesz.com ou explain.dalibo.com et décrivez ce que l'outil met en évidence.

- [ ] Acquis

---

## Leçon 11.3 — Optimiser les requêtes

### Le problème

En production, quelques requêtes lentes consomment souvent la majorité des ressources. Les optimiser demande une méthode : **mesurer, comprendre le plan, corriger, remesurer**. Pas d'intuition sans mesure.

### Les termes

**Sélectivité d'un prédicat** — la proportion de lignes qu'une condition garde. `statut = 'EN_ATTENTE'` (2 %) est **sélectif** : un index est utile. `actif = TRUE` (99 %) ne l'est pas : un index ne sert à rien.

**Conditions « sargable »** (*Search ARGument ABLE*) — conditions qui peuvent utiliser un index. La règle : **ne pas transformer la colonne indexée**.

| Non sargable | Sargable |
|---|---|
| `WHERE EXTRACT(YEAR FROM date_virement) = 2025` | `WHERE date_virement >= '2025-01-01' AND date_virement < '2026-01-01'` |
| `WHERE solde * 1.1 > 1000000` | `WHERE solde > 1000000 / 1.1` |
| `WHERE UPPER(email) = 'X@MAIL.CI'` | index sur expression `ON clients (UPPER(email))`, ou stocker normalisé |
| `WHERE email LIKE '%@mail.ci'` | index trigramme (`pg_trgm`) si vraiment nécessaire |

**Ordre de jointure** — l'optimiseur choisit l'ordre dans lequel joindre les tables ; il se trompe quand ses estimations sont fausses. On corrige rarement l'ordre à la main : on corrige les **statistiques** ou la requête.

**Maintenance des statistiques** — l'optimiseur s'appuie sur des statistiques (nombre de lignes, distribution des valeurs). `ANALYZE` les met à jour ; l'autovacuum de PostgreSQL le fait automatiquement, mais après un gros chargement, lancez-le vous-même.

**Compromis des index** — chaque index accélère certaines lectures et ralentit **toutes** les écritures. Sur une table qui reçoit 1 000 insertions par seconde, dix index inutiles coûtent cher. Supprimez les index jamais utilisés (`pg_stat_user_indexes`).

**Mesurer les requêtes** (benchmarking)
- mesurer **plusieurs fois** (le premier passage lit le disque, les suivants profitent du cache) ;
- tester avec un **volume réaliste** (une requête rapide sur 12 lignes ne dit rien) ;
- en production, repérer les requêtes coûteuses avec l'extension `pg_stat_statements`.

Autres réflexes : ne sélectionner que les colonnes utiles, préférer `EXISTS` à `COUNT(*) > 0`, paginer par clé plutôt que par grand `OFFSET`, éviter les requêtes dans une boucle applicative (le problème « N+1 » bien connu avec les ORM comme Hibernate).

### Exercice 11.3

Sur `exercices.mouvements` (avec un index sur `date_mvt`) :

1. Comparez les plans et les temps de `WHERE EXTRACT(YEAR FROM date_mvt) = 2023` et de sa version sargable.
2. Créez un index sur `statut`. Est-il utilisé pour `statut = 'VALIDE'` ? Pour `statut = 'EN_ATTENTE'` si vous rendez ce statut rare (`UPDATE` pour qu'il ne concerne que 1 % des lignes, puis `ANALYZE`) ? Expliquez.
3. Pagination : comparez `ORDER BY id LIMIT 20 OFFSET 900000` et `WHERE id > 900000 ORDER BY id LIMIT 20`.
4. Supprimez les statistiques en recréant la table sans `ANALYZE`, puis comparez les estimations de cardinalité avant et après `ANALYZE`.
5. Rédigez votre méthode personnelle d'analyse d'une requête lente, en 6 étapes maximum.

- [ ] Acquis

---

[← Module 10 — Transactions et concurrence](10-transactions-et-concurrence.md) · [Sommaire](00-introduction.md) · [Module 12 — SQL avancé →](12-sql-avance.md)
