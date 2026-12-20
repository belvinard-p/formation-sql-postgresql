[← Module 3 — Expressions et fonctions](03-expressions-et-fonctions.md) · [Sommaire](00-introduction.md) · [Module 5 — Jointures et opérations ensemblistes →](05-jointures-et-ensembles.md)

---

# Module 4 — Agrégation

## Leçon 4.1 — Fonctions d'agrégation

### Le problème

La direction ne demande pas la liste des 2 millions de virements ; elle demande « combien », « quel total », « quelle moyenne ». Les fonctions d'agrégation **résument plusieurs lignes en une seule valeur**.

### Les termes

**COUNT** — compter.
- `COUNT(*)` compte les **lignes**.
- `COUNT(colonne)` compte les valeurs **non nulles** de la colonne.
```sql
SELECT COUNT(*) AS nb_clients, COUNT(email) AS nb_avec_email FROM clients;  -- 8 et 7
```

**SUM** — somme. **AVG** — moyenne. **MIN** / **MAX** — plus petite / plus grande valeur.
```sql
SELECT SUM(montant), AVG(montant), MIN(montant), MAX(montant)
FROM virements
WHERE statut = 'VALIDE';
```
`MIN` et `MAX` fonctionnent aussi sur les dates et les textes.

**Agrégation DISTINCT** — n'agréger que les valeurs distinctes.
```sql
SELECT COUNT(DISTINCT ville) FROM clients;   -- nombre de villes différentes
```

**Règle fondamentale :** toutes les fonctions d'agrégation (sauf `COUNT(*)`) **ignorent les NULL**. C'est une source d'erreurs subtiles : `AVG(note)` calcule la moyenne **des notes connues**, pas en comptant les absents comme zéro.

### Les pièges

- `SELECT nom, COUNT(*) FROM clients;` → erreur : on ne peut pas afficher une colonne « ligne par ligne » à côté d'un résumé de toutes les lignes (leçon 4.2 explique comment).
- `AVG` sur une colonne entière en PostgreSQL renvoie un décimal ; dans d'autres moteurs, il peut tronquer.
- `SUM` sur des montants de **devises différentes** (XOF + EUR) : la base calcule sans broncher, le résultat n'a aucun sens. La base ne connaît pas votre métier.

### Exercice 4.1

1. Nombre de comptes, nombre de comptes actifs.
2. Solde total, moyen, minimal et maximal des comptes en XOF.
3. Date du premier et du dernier virement.
4. Nombre de virements **avec** libellé, et nombre **sans** (avec `COUNT` uniquement, sans `WHERE`).
5. Combien de clients différents ont au moins un compte ? (Une seule table suffit.)
6. Expliquez pourquoi `SELECT SUM(solde) FROM comptes;` est une mauvaise réponse à « quel est l'encours total de la banque ? ».

- [ ] Acquis

---

## Leçon 4.2 — Grouper les résultats

### Le problème

« Le solde total » ne suffit pas : on veut le solde total **par type de compte**, **par devise**, **par agence**. Il faut découper les lignes en groupes et agréger chaque groupe séparément.

### Les termes

**GROUP BY** — regroupe les lignes qui ont la même valeur, puis applique l'agrégation à chaque groupe.
```sql
SELECT type, COUNT(*) AS nb, SUM(solde) AS total
FROM comptes
GROUP BY type;
```
**Règle d'or :** dans le `SELECT`, une colonne non agrégée **doit** figurer dans le `GROUP BY`. Logique : pour le groupe « COURANT », il y a plusieurs numéros de compte ; lequel afficher ? La base refuse de choisir au hasard.

**Plusieurs colonnes de regroupement** — un groupe par **combinaison** de valeurs.
```sql
SELECT type, devise, COUNT(*), SUM(solde)
FROM comptes
GROUP BY type, devise;
```

**HAVING** — filtre les **groupes** après agrégation (alors que `WHERE` filtre les **lignes** avant).
```sql
SELECT client_id, COUNT(*) AS nb_comptes
FROM comptes
GROUP BY client_id
HAVING COUNT(*) >= 2;
```
Rappel de l'ordre logique : `FROM` → `WHERE` → `GROUP BY` → `HAVING` → `SELECT`. Donc on ne peut pas utiliser un agrégat dans `WHERE`, ni (en norme SQL) un alias du `SELECT` dans `HAVING`.

**GROUPING SETS** — plusieurs regroupements en une seule requête.
```sql
SELECT type, devise, SUM(solde)
FROM comptes
GROUP BY GROUPING SETS ((type), (devise), ());
```
`()` = le total général. Les colonnes qui ne font pas partie d'un regroupement apparaissent à NULL sur ces lignes.

**ROLLUP** — sous-totaux hiérarchiques (de droite à gauche).
```sql
SELECT devise, type, SUM(solde)
FROM comptes
GROUP BY ROLLUP (devise, type);
-- totaux par (devise, type), puis par devise, puis total général
```

**CUBE** — **toutes** les combinaisons de sous-totaux.
```sql
SELECT devise, type, SUM(solde) FROM comptes GROUP BY CUBE (devise, type);
```

*Problème résolu par ces trois derniers :* les rapports de synthèse avec sous-totaux, sans écrire et assembler plusieurs requêtes.

### Les pièges

- Mettre dans `HAVING` une condition qui porte sur les lignes (`HAVING type = 'COURANT'`) : correct mais moins efficace et moins clair que `WHERE`.
- Confondre les NULL « vrais » et les NULL de sous-total dans un `ROLLUP`. La fonction `GROUPING(colonne)` permet de les distinguer.

### Exercice 4.2

1. Nombre de clients par ville (la ville inconnue doit apparaître).
2. Pour chaque statut de virement : nombre et montant total.
3. Les clients (par `client_id`) dont le solde cumulé dépasse 1 000 000.
4. Le montant total des virements validés **par mois** (utilisez `DATE_TRUNC`).
5. Avec `ROLLUP`, le solde total par devise et par type, avec sous-totaux par devise et total général. Repérez les lignes de sous-total.
6. Expliquez l'erreur : `SELECT type, numero, SUM(solde) FROM comptes GROUP BY type;`

- [ ] Acquis

---

## Leçon 4.3 — Sémantique de l'agrégation

### Le problème

Les agrégats ont des comportements par défaut qui paraissent logiques… jusqu'au jour où ils produisent un chiffre faux dans un rapport. Cette leçon rassemble les règles fines à connaître pour avoir **confiance** dans vos totaux.

### Les termes

**Gestion des NULL** — rappel et conséquences :
- `COUNT(*)` compte tout ; `COUNT(col)` ignore les NULL ; `SUM`, `AVG`, `MIN`, `MAX` ignorent les NULL.
- `SUM` d'un ensemble ne contenant **que** des NULL (ou vide) renvoie **NULL**, pas 0.
- Pour `GROUP BY`, tous les NULL sont rangés **ensemble** dans un même groupe.

**Règles de regroupement** — ce qui peut figurer dans le `SELECT` d'une requête groupée : les colonnes du `GROUP BY`, des agrégats, des constantes, et des expressions construites uniquement à partir de ces éléments. PostgreSQL accepte aussi les colonnes **dépendantes de la clé primaire** groupée (si on groupe par `clients.id`, on peut afficher `clients.nom`).

**Filtres d'agrégat** (`FILTER`) — restreindre les lignes prises en compte par **un** agrégat.
```sql
SELECT COUNT(*)                                   AS nb_total,
       COUNT(*)     FILTER (WHERE statut = 'REJETE') AS nb_rejetes,
       SUM(montant) FILTER (WHERE statut = 'VALIDE') AS total_valide
FROM virements;
```
Équivalent standard, plus verbeux : l'agrégation conditionnelle avec `CASE` (leçon 3.3).

**Totaux conditionnels** — calculer plusieurs indicateurs côte à côte dans la même ligne (par mois : validés, rejetés, en attente). C'est la base de tous les tableaux de bord.

**Comptage de valeurs distinctes** — `COUNT(DISTINCT col)`. Attention aux performances sur de gros volumes, et au fait qu'il ignore les NULL.

**Comportement sur un résultat vide**
- **Sans** `GROUP BY` : une requête d'agrégation renvoie **toujours une ligne**, même si aucune ligne ne correspond (`COUNT` = 0, `SUM` = NULL).
- **Avec** `GROUP BY` : s'il n'y a aucune ligne, il n'y a **aucun groupe**, donc **aucune ligne** de résultat.
```sql
SELECT COUNT(*), SUM(montant) FROM virements WHERE montant > 999999999;  -- 1 ligne : 0, NULL
SELECT statut, COUNT(*) FROM virements WHERE montant > 999999999 GROUP BY statut; -- 0 ligne
```

### Les pièges

- Un rapport qui affiche « Total : (vide) » au lieu de « 0 » : `COALESCE(SUM(x), 0)`.
- Un tableau de bord où le mois sans aucun virement **disparaît** au lieu d'afficher 0 (il faut générer la liste des mois et faire une jointure externe : module 5).
- `AVG` d'une colonne où les NULL signifient en réalité 0.

### Exercice 4.3

1. En une seule ligne : nombre total de virements, nombre validés, rejetés, en attente, et montant total validé. Écrivez-le avec `FILTER`, puis avec `CASE`.
2. Même chose, mais **par mois**.
3. Calculez le montant total des virements de plus de 10 millions. Que renvoie la requête ? Faites en sorte qu'elle affiche 0.
4. Combien de libellés **différents** existe-t-il ? Le virement sans libellé est-il compté ?
5. Expliquez pourquoi ces deux requêtes ne renvoient pas le même nombre de lignes :
   `SELECT COUNT(*) FROM comptes WHERE devise = 'USD';`
   `SELECT devise, COUNT(*) FROM comptes WHERE devise = 'USD' GROUP BY devise;`

- [ ] Acquis

---

[← Module 3 — Expressions et fonctions](03-expressions-et-fonctions.md) · [Sommaire](00-introduction.md) · [Module 5 — Jointures et opérations ensemblistes →](05-jointures-et-ensembles.md)
