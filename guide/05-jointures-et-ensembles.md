[← Module 4 — Agrégation](04-agregation.md) · [Sommaire](00-introduction.md) · [Module 6 — Sous-requêtes et CTE →](06-sous-requetes-et-cte.md)

---

# Module 5 — Jointures et opérations ensemblistes

## Leçon 5.1 — Les jointures

### Le problème

Grâce au modèle relationnel, l'information est répartie en tables (leçon 1.1). Mais pour répondre à « affiche chaque compte avec le nom de son titulaire », il faut **recombiner** ces tables. C'est le rôle des jointures, l'opération la plus importante de SQL après `SELECT`.

### Les termes

**INNER JOIN** — garde uniquement les lignes qui ont une correspondance **des deux côtés**.
```sql
SELECT c.prenom, c.nom, co.numero, co.solde
FROM clients AS c
INNER JOIN comptes AS co ON co.client_id = c.id;
```
`JOIN` seul = `INNER JOIN`.

**LEFT JOIN** (LEFT OUTER JOIN) — garde **toutes** les lignes de la table de gauche ; quand il n'y a pas de correspondance à droite, les colonnes de droite valent NULL.
- *Problème résolu :* « tous les clients, **y compris** ceux sans compte ».
```sql
SELECT a.nom AS agence, c.nom AS client
FROM agences AS a
LEFT JOIN clients AS c ON c.agence_id = a.id;
-- L'agence sans client apparaît, avec client = NULL
```

**RIGHT JOIN** — le symétrique : toutes les lignes de droite. Rarement utilisé : on préfère inverser l'ordre des tables et écrire un `LEFT JOIN`, plus lisible.

**FULL OUTER JOIN** — toutes les lignes des deux côtés, avec NULL là où il manque une correspondance.
- *Problème résolu :* les **rapprochements** (comparer deux sources, par exemple le relevé interne et celui d'un partenaire, et voir ce qui manque de chaque côté).

**CROSS JOIN** — produit cartésien : chaque ligne de A avec chaque ligne de B (4 agences × 2 types = 8 lignes).
- *Problème résolu :* générer toutes les combinaisons (par exemple chaque agence × chaque mois, pour un tableau de bord sans trou).
- *Danger :* deux tables de 100 000 lignes → 10 milliards de lignes.

**Auto-jointure** (self join) — joindre une table à elle-même, avec deux alias.
- *Problème résolu :* les relations internes à une table, comme employé → manager.
```sql
SELECT e.nom AS employe, m.nom AS manager
FROM employes AS e
LEFT JOIN employes AS m ON m.id = e.manager_id;
```

### Comment raisonner

Imaginez la jointure en deux temps : (1) toutes les combinaisons possibles de lignes, (2) on ne garde que celles où la condition `ON` est vraie, (3) pour un `LEFT JOIN`, on rajoute les lignes de gauche restées seules. Ce n'est pas comme ça que la base l'exécute (elle est bien plus maligne, module 11), mais c'est le bon modèle mental pour **prédire le résultat**.

### Les pièges

- **La multiplication des lignes** : joindre `clients` à `comptes` donne une ligne **par compte**. Un client à 2 comptes apparaît 2 fois. Si vous faites ensuite `SUM` sur une colonne de `clients`, elle est comptée 2 fois. C'est **le** bug de jointure le plus fréquent en production.
- Filtrer la table de droite d'un `LEFT JOIN` dans le `WHERE` transforme le `LEFT JOIN` en `INNER JOIN` (voir leçon 5.2).
- Oublier la condition de jointure → produit cartésien involontaire.

### Exercice 5.1

1. Chaque compte avec le nom complet de son titulaire et le nom de son agence (3 tables).
2. Toutes les agences avec leur nombre de clients, **y compris** les agences sans client.
3. Les clients **sans aucun virement émis** (indice : `LEFT JOIN` + test de NULL).
4. Chaque virement avec le numéro du compte **source** et le numéro du compte **destination** (la même table jointe deux fois).
5. Chaque employé avec son manager, et le manager de son manager.
6. `SELECT c.nom, SUM(co.solde) FROM clients c JOIN comptes co ON co.client_id = c.id GROUP BY c.nom;` : pourquoi ce résultat est-il faux pour « Kouassi » ? Corrigez.

- [ ] Acquis

---

## Leçon 5.2 — Les conditions de jointure

### Le problème

Toutes les jointures ne se font pas sur une simple égalité de deux colonnes `id`. Il faut savoir écrire des conditions sur plusieurs colonnes, des intervalles, et comprendre ce qui arrive aux NULL.

### Les termes

**Clause ON** — la condition de jointure, aussi libre qu'un `WHERE`.
```sql
-- Les virements entre comptes d'un même client
SELECT v.id, v.montant
FROM virements v
JOIN comptes s ON s.id = v.compte_source_id
JOIN comptes d ON d.id = v.compte_dest_id AND d.client_id = s.client_id;
```

**Clause USING** — raccourci quand les colonnes ont **le même nom** dans les deux tables : `JOIN t2 USING (code)`. La colonne n'apparaît qu'une fois dans le résultat. Peu utilisable dans notre modèle (`client_id` d'un côté, `id` de l'autre) : c'est un argument pour bien nommer ses colonnes.

**Équi-jointure** — condition d'**égalité** (`=`). C'est 95 % des cas.

**Non-équi-jointure** — condition avec `<`, `>`, `BETWEEN`…
- *Problème résolu :* rattacher une valeur à une **tranche**. Exemple : une table de barème de frais par tranche de montant.
```sql
-- Barème défini à la volée (VALUES crée une petite table temporaire)
SELECT v.id, v.montant, b.frais
FROM virements v
JOIN (VALUES (0, 50000, 500), (50000, 500000, 1000), (500000, 999999999, 2500))
     AS b(min_m, max_m, frais)
  ON v.montant >= b.min_m AND v.montant < b.max_m;
```

**Clés composites** — jointure sur **plusieurs** colonnes à la fois (`ON a.pays = b.pays AND a.code = b.code`), quand la clé d'une table est composée de plusieurs colonnes.

**Correspondance des NULL** — `NULL = NULL` n'est pas vrai, donc **deux lignes avec NULL ne se joignent jamais**. Si vous devez les rapprocher, utilisez `IS NOT DISTINCT FROM`.

### ON vs WHERE dans un LEFT JOIN

C'est la subtilité la plus importante de ce module :

```sql
-- A : toutes les agences, avec seulement leurs clients d'Abidjan
SELECT a.nom, c.nom
FROM agences a
LEFT JOIN clients c ON c.agence_id = a.id AND c.ville = 'Abidjan';

-- B : seulement les agences qui ont des clients d'Abidjan
SELECT a.nom, c.nom
FROM agences a
LEFT JOIN clients c ON c.agence_id = a.id
WHERE c.ville = 'Abidjan';
```
Dans **A**, le filtre fait partie de la correspondance : les agences sans client d'Abidjan restent (avec NULL). Dans **B**, le filtre s'applique **après** la jointure et élimine les lignes NULL : le `LEFT JOIN` est devenu un `INNER JOIN` déguisé.

### Exercice 5.2

1. Exécutez les requêtes A et B ci-dessus. Combien de lignes chacune ? Expliquez ligne par ligne.
2. Les virements entre deux comptes du **même** client.
3. Les virements effectués **avant** l'ouverture du compte destination (non-équi-jointure ; il ne devrait pas y en avoir, mais écrire ce contrôle est un vrai réflexe d'audit).
4. Appliquez le barème de frais ci-dessus et calculez le total des frais par compte source.
5. Expliquez pourquoi une jointure sur une colonne nullable peut « perdre » des lignes sans erreur.

- [ ] Acquis

---

## Leçon 5.3 — Les opérations ensemblistes

### Le problème

Les jointures combinent des tables **côte à côte** (on ajoute des colonnes). Parfois, on veut combiner des résultats **l'un sous l'autre** (on ajoute des lignes) ou comparer deux listes : « qui est dans A mais pas dans B ? ».

### Les termes

**UNION** — les lignes de A **et** de B, **sans doublons**.
**UNION ALL** — les lignes de A et de B, **avec** doublons.
```sql
-- Tous les comptes impliqués dans au moins un virement
SELECT compte_source_id AS compte_id FROM virements
UNION
SELECT compte_dest_id FROM virements;
```
*Performance :* `UNION` doit dédoublonner (tri ou hachage). Si vous savez qu'il n'y a pas de doublons, ou si vous voulez les garder, utilisez **`UNION ALL`**.

**INTERSECT** — les lignes présentes dans A **et** dans B.
```sql
-- Comptes qui ont à la fois émis et reçu
SELECT compte_source_id FROM virements
INTERSECT
SELECT compte_dest_id FROM virements;
```

**EXCEPT** (`MINUS` en Oracle) — les lignes de A qui **ne sont pas** dans B.
```sql
-- Comptes qui n'ont jamais émis de virement
SELECT id FROM comptes
EXCEPT
SELECT compte_source_id FROM virements;
```

**Compatibilité des colonnes** — les deux requêtes doivent avoir le **même nombre** de colonnes, de **types compatibles**, dans le **même ordre**. Les noms du résultat sont ceux de la **première** requête.

**Gestion des doublons** — `UNION`, `INTERSECT`, `EXCEPT` dédoublonnent ; leurs versions `ALL` non. Contrairement aux comparaisons, les opérations ensemblistes considèrent **deux NULL comme identiques**.

### Les pièges

- `UNION` par habitude au lieu de `UNION ALL` : coût inutile, et parfois perte de lignes légitimes (deux virements identiques le même jour).
- Colonnes dans un ordre différent : la base ne se plaint pas si les types sont compatibles, mais les données sont mélangées.
- `ORDER BY` s'applique au résultat **final** : on ne l'écrit qu'une fois, à la fin.

### Exercice 5.3

1. Une liste unique de toutes les « personnes » de la banque (clients et employés) avec une colonne `categorie` (« Client » / « Employé »).
2. Les comptes qui ont **reçu** des virements mais n'en ont **jamais émis**.
3. Les villes où la banque a **à la fois** une agence et des clients.
4. Comparez `UNION` et `UNION ALL` sur la question 1 de la leçon : quelle différence de nombre de lignes, et pourquoi ?
5. Réécrivez l'exemple `EXCEPT` avec un `LEFT JOIN`. Laquelle des deux formes trouvez-vous la plus lisible ?

- [ ] Acquis

---

[← Module 4 — Agrégation](04-agregation.md) · [Sommaire](00-introduction.md) · [Module 6 — Sous-requêtes et CTE →](06-sous-requetes-et-cte.md)
