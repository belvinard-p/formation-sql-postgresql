[← Module 1 — Fondations](01-fondations.md) · [Sommaire](00-introduction.md) · [Module 3 — Expressions et fonctions →](03-expressions-et-fonctions.md)

---

# Module 2 — Bases des requêtes

## Leçon 2.1 — Sélectionner des données

### Le problème

Une table peut contenir des millions de lignes et des dizaines de colonnes. On a besoin d'en extraire **exactement** ce qui sert à une question donnée, sous une forme lisible.

### Les termes

**Clause SELECT** — *quelles colonnes* afficher.
**Clause FROM** — *dans quelle table* les prendre.

```sql
SELECT nom, prenom, ville
FROM clients;
```

`SELECT *` affiche toutes les colonnes. Pratique pour explorer, **à éviter dans le code applicatif** : si une colonne est ajoutée à la table, la requête change de forme, ramène des données inutiles (voire sensibles) et empêche certaines optimisations.

**Alias de colonne** (`AS`)
- *Problème résolu :* donner un nom lisible à une colonne ou à un calcul.
```sql
SELECT numero AS numero_compte,
       solde * 0.035 AS interets_annuels
FROM comptes;
```
Un alias avec espaces ou majuscules se met entre guillemets doubles : `AS "Intérêts annuels"`.

**DISTINCT**
- *Problème résolu :* supprimer les lignes en double dans le **résultat**.
```sql
SELECT DISTINCT ville FROM clients;
```
`DISTINCT` porte sur **toute la ligne** sélectionnée, pas sur la première colonne : `SELECT DISTINCT nom, prenom` élimine les doublons de couples (nom, prénom).

**Noms qualifiés**
- *Ce que c'est :* préfixer une colonne par sa table ou une table par son schéma : `clients.nom`, `banque.clients`.
- *Problème résolu :* l'ambiguïté. Dès qu'on combine plusieurs tables qui ont toutes une colonne `id` ou `nom`, il faut dire laquelle (module 5).
```sql
SELECT clients.nom, clients.prenom FROM banque.clients;
SELECT c.nom, c.prenom FROM clients AS c;   -- alias de table
```

**Expressions**
- *Ce que c'est :* tout calcul qui produit une valeur : `solde * 1.05`, `nom || ' ' || prenom`, `CURRENT_DATE - date_ouverture`.
- *Problème résolu :* obtenir directement l'information utile sans la recalculer dans l'application.
```sql
SELECT prenom || ' ' || nom AS client,
       CURRENT_DATE - date_creation AS jours_anciennete
FROM clients;
```

### L'ordre d'écriture vs l'ordre d'exécution

On **écrit** `SELECT … FROM …`, mais la base **lit d'abord** `FROM` (quelle table), **puis** `SELECT` (quelles colonnes). Retenez cet ordre logique, il expliquera beaucoup d'erreurs :

`FROM` → `WHERE` → `GROUP BY` → `HAVING` → `SELECT` → `DISTINCT` → `ORDER BY` → `LIMIT`

### Les pièges

- `SELECT *` en production.
- Croire que `DISTINCT` est gratuit : il trie ou hache tout le résultat. S'il est là « pour enlever des doublons bizarres », c'est souvent le signe d'une jointure mal écrite.

### Exercice 2.1

1. Affichez le numéro, le type et le solde de tous les comptes.
2. Affichez la liste des villes **distinctes** des clients. Combien de lignes ? Y a-t-il une ligne vide ? Pourquoi ?
3. Affichez le nom complet (« Prénom Nom ») de chaque client sous l'alias `client`.
4. Affichez pour chaque compte le numéro et le solde augmenté de 3,5 % (alias `solde_projete`).
5. `SELECT DISTINCT nom FROM clients;` et `SELECT DISTINCT nom, prenom FROM clients;` : combien de lignes chacune ? Expliquez.

- [ ] Acquis

---

## Leçon 2.2 — Filtrer les lignes

### Le problème

Lire toute la table ne sert presque jamais. On veut **les comptes actifs**, **les virements de mars**, **les clients d'Abidjan**. Le filtrage doit se faire dans la base : ramener un million de lignes à l'application pour en garder dix est lent et coûteux.

### Les termes

**Clause WHERE** — garde uniquement les lignes pour lesquelles la condition est **vraie**.
```sql
SELECT numero, solde FROM comptes WHERE solde > 1000000;
```

**Opérateurs de comparaison** — `=`, `<>` (ou `!=`), `<`, `<=`, `>`, `>=`.
Ils fonctionnent sur les nombres, les dates et les textes (ordre alphabétique).

**Opérateurs logiques** — `AND`, `OR`, `NOT`.
- *Priorité :* `NOT` puis `AND` puis `OR`. **Mettez des parenthèses** dès que vous mélangez `AND` et `OR`.
```sql
-- Comptes courants d'un solde > 100 000, ou n'importe quel compte en EUR
SELECT numero, type, solde, devise
FROM comptes
WHERE (type = 'COURANT' AND solde > 100000) OR devise = 'EUR';
```

**BETWEEN** — intervalle **bornes incluses**.
```sql
SELECT * FROM virements WHERE montant BETWEEN 20000 AND 50000;
```
*Piège classique avec les dates-heures :* `date_virement BETWEEN '2025-03-01' AND '2025-03-31'` **exclut** un virement le 31 mars à 10 h (car `'2025-03-31'` vaut 31 mars à 00:00). Préférez :
```sql
WHERE date_virement >= '2025-03-01' AND date_virement < '2025-04-01'
```

**IN** — appartenance à une liste.
```sql
SELECT * FROM virements WHERE statut IN ('REJETE', 'EN_ATTENTE');
```
Plus lisible qu'une suite de `OR`.

**LIKE** — correspondance de motif sur du texte.
- `%` : n'importe quelle suite de caractères (même vide). `_` : exactement un caractère.
```sql
SELECT * FROM clients WHERE email LIKE '%@mail.ci';
SELECT * FROM comptes WHERE numero LIKE 'CI-000_';
```
`LIKE` est sensible à la casse. PostgreSQL propose `ILIKE` pour l'ignorer.

**Tests de NULL** — `IS NULL`, `IS NOT NULL`.
- *Le point le plus important de la leçon :* `WHERE email = NULL` ne renvoie **jamais** rien. NULL signifie « inconnu », et « est-ce égal à inconnu ? » donne « inconnu », pas vrai.
```sql
SELECT nom, prenom FROM clients WHERE email IS NULL;
```

### La logique à trois valeurs

En SQL, une condition peut être **TRUE**, **FALSE** ou **UNKNOWN** (inconnu). `WHERE` ne garde que les TRUE.

| A | B | A AND B | A OR B |
|---|---|---|---|
| TRUE | UNKNOWN | UNKNOWN | TRUE |
| FALSE | UNKNOWN | FALSE | UNKNOWN |

Conséquence : `WHERE ville <> 'Abidjan'` **n'affiche pas** la cliente dont la ville est NULL. Elle n'est ni dans « Abidjan » ni dans « pas Abidjan ».

### Les pièges

- `= NULL` au lieu de `IS NULL`.
- `BETWEEN` sur des dates-heures.
- `NOT IN (…)` avec une liste qui contient NULL : le résultat est **vide** (vous comprendrez pourquoi en faisant l'exercice).
- `LIKE '%texte%'` sur une grosse table : ne peut pas utiliser un index classique, donc lent (module 11).

### Exercice 2.2

1. Les comptes **actifs** de type EPARGNE.
2. Les virements **validés** d'un montant d'au moins 100 000.
3. Les virements de **février 2025** (sans `BETWEEN`, et expliquez pourquoi).
4. Les clients dont le nom commence par « K ».
5. Les clients **sans** ville renseignée.
6. Les clients qui **n'habitent pas** à Abidjan. Combien en trouvez-vous ? Combien devriez-vous en trouver si on considère qu'une ville inconnue « n'est pas Abidjan » ? Corrigez la requête pour les inclure.
7. Exécutez et expliquez : `SELECT * FROM clients WHERE ville NOT IN ('Bouaké', NULL);`

- [ ] Acquis

---

## Leçon 2.3 — Trier et limiter

### Le problème

Sans `ORDER BY`, l'ordre des lignes est celui qui arrange la base à cet instant ; il peut changer d'une exécution à l'autre. Pour afficher « les 10 plus gros virements » ou paginer un relevé, il faut un ordre **déterministe** et une limite.

### Les termes

**ORDER BY** — trie le résultat.
**ASC** (croissant, par défaut) / **DESC** (décroissant).
```sql
SELECT numero, solde FROM comptes ORDER BY solde DESC;
```

**Plusieurs clés de tri** — en cas d'égalité sur la première, on départage avec la suivante.
```sql
SELECT nom, prenom, date_naissance
FROM clients
ORDER BY nom ASC, prenom ASC, date_naissance DESC;
```

**Ordre des NULL** — en PostgreSQL, les NULL sont considérés comme **plus grands** que tout : à la fin en ASC, au début en DESC. On peut le forcer :
```sql
SELECT nom, ville FROM clients ORDER BY ville ASC NULLS FIRST;
```

**LIMIT** — ne garder que les *n* premières lignes.
**OFFSET** — sauter les *m* premières lignes.
```sql
-- Page 2 d'un relevé, 5 virements par page
SELECT id, montant, date_virement
FROM virements
ORDER BY date_virement DESC, id DESC
LIMIT 5 OFFSET 5;
```
Norme SQL équivalente : `OFFSET 5 ROWS FETCH FIRST 5 ROWS ONLY`.

### Les pièges

- `LIMIT` sans `ORDER BY` : « les 5 premiers » n'a aucun sens, le résultat peut changer.
- Un tri **non unique** avec pagination : si deux virements ont la même date, l'un peut apparaître sur deux pages ou sur aucune. Ajoutez toujours une colonne unique en dernière clé (`id`).
- `OFFSET` sur de grandes valeurs (page 10 000) : la base lit et jette toutes les lignes précédentes. Au-delà de quelques milliers, on utilise la « pagination par clé » (`WHERE date_virement < :derniere_date_vue`), vue au module 11.

### Exercice 2.3

1. Les 3 comptes au plus gros solde.
2. Les clients triés par ville (les villes inconnues **en premier**), puis par nom.
3. Les virements du plus récent au plus ancien, **page 3** avec 4 virements par page.
4. Le plus petit virement **validé**. Deux requêtes peuvent répondre : écrivez celle avec `ORDER BY` + `LIMIT`.
5. Expliquez pourquoi `ORDER BY date_virement LIMIT 5` peut donner un résultat différent d'une exécution à l'autre si deux virements ont la même date, et corrigez.

- [ ] Acquis

---

[← Module 1 — Fondations](01-fondations.md) · [Sommaire](00-introduction.md) · [Module 3 — Expressions et fonctions →](03-expressions-et-fonctions.md)
