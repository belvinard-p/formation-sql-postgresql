[← Module 2 — Bases des requêtes](02-bases-des-requetes.md) · [Sommaire](00-introduction.md) · [Module 4 — Agrégation →](04-agregation.md)

---

# Module 3 — Expressions et fonctions

## Leçon 3.1 — Les opérateurs

### Le problème

Les données brutes ne répondent pas directement aux questions : il faut calculer des intérêts, assembler un libellé, comparer des valeurs de types différents. Bien connaître les opérateurs évite les résultats faux **silencieux** (sans erreur, mais faux).

### Les termes

**Opérateurs arithmétiques** — `+`, `-`, `*`, `/`, `%` (modulo), `^` (puissance en PostgreSQL).
- *Piège majeur :* entre deux entiers, `/` fait une **division entière** : `7 / 2 = 3`.
```sql
SELECT 7 / 2, 7 / 2.0, 7 % 2;   -- 3, 3.5000000000000000, 1
```

**Opérateurs de comparaison** — vus en 2.2. S'appliquent aussi aux expressions : `WHERE solde * 0.035 > 100000`.
PostgreSQL ajoute `IS DISTINCT FROM` : une comparaison qui traite NULL comme une valeur (`NULL IS DISTINCT FROM NULL` → FALSE).

**Opérateurs logiques** — `AND`, `OR`, `NOT`, avec la logique à trois valeurs (2.2).

**Concaténation** — `||` (norme SQL) ou `CONCAT()`.
```sql
SELECT prenom || ' ' || nom FROM clients;
SELECT 'Ville : ' || ville FROM clients;        -- NULL si ville est NULL
SELECT CONCAT('Ville : ', ville) FROM clients;   -- CONCAT ignore les NULL
```

**Priorité des opérateurs** — comme en mathématiques : `*` et `/` avant `+` et `-` ; comparaisons ensuite ; puis `NOT`, `AND`, `OR`.
- *Règle pratique :* en cas de doute, des parenthèses. Elles ne coûtent rien et documentent l'intention.

**Conversion de type**
- *Implicite :* la base convertit toute seule quand c'est sans ambiguïté (`'2025-01-05'` comparé à une `DATE`).
- *Explicite :* `CAST(valeur AS type)` (norme) ou `valeur::type` (PostgreSQL).
```sql
SELECT CAST('150000' AS NUMERIC) + 1;
SELECT '2025-03-01'::DATE + 30;        -- 2025-03-31
SELECT 7::NUMERIC / 2;                 -- 3.5
```
- *Problème résolu :* forcer le bon calcul (division décimale) ou comparer des données stockées dans des types différents.

### Les pièges

- Division entière involontaire dans un calcul de pourcentage : `nb_rejets / nb_total * 100` donne souvent **0**.
- Concaténation avec `||` sur une colonne NULL : toute la chaîne devient NULL.
- Conversions implicites dans un `WHERE` sur une colonne indexée : peuvent empêcher l'usage de l'index (module 11).

### Exercice 3.1

1. Calculez pour chaque compte le solde après prélèvement de frais de 2 500 et d'une taxe de 0,5 % du solde.
2. Affichez pour chaque client « NOM Prénom (ville) ». Que se passe-t-il pour Akissi Yao ? Proposez deux corrections.
3. Prédisez puis vérifiez : `SELECT 2 + 3 * 4, (2 + 3) * 4, 10 - 2 - 3, 2 ^ 3 ^ 2;`
4. Sur 15 virements, 2 sont rejetés. Écrivez un calcul qui affiche le taux de rejet en pourcentage avec 2 décimales. Montrez d'abord la version fausse (division entière), puis la bonne.

- [ ] Acquis

---

## Leçon 3.2 — Fonctions scalaires

### Le problème

Nettoyer un nom mal saisi, extraire le mois d'une date, arrondir un montant : ces traitements reviennent sans cesse. Les fonctions scalaires les font **ligne par ligne**, directement dans la requête.

*Scalaire* = une valeur en entrée (par ligne), une valeur en sortie. À ne pas confondre avec les fonctions d'**agrégation** (module 4), qui résument plusieurs lignes en une seule.

### Les termes

**Fonctions de chaînes**

| Fonction | Rôle | Exemple |
|---|---|---|
| `UPPER`, `LOWER`, `INITCAP` | casse | `UPPER(nom)` |
| `LENGTH` | longueur | `LENGTH(email)` |
| `TRIM`, `LTRIM`, `RTRIM` | enlever les espaces | `TRIM('  Yao ')` |
| `SUBSTRING` | extraire | `SUBSTRING(numero FROM 4 FOR 4)` |
| `POSITION` | trouver | `POSITION('@' IN email)` |
| `REPLACE` | remplacer | `REPLACE(numero, '-', '')` |
| `LEFT`, `RIGHT` | début / fin | `LEFT(nom, 1)` |

*Problème résolu :* données saisies de façon hétérogène (« abidjan », « ABIDJAN », « Abidjan ») et besoin de formats d'affichage.

**Fonctions numériques** — `ROUND(x, n)`, `TRUNC(x, n)`, `CEIL`, `FLOOR`, `ABS`, `MOD`, `POWER`, `SQRT`.
```sql
SELECT ROUND(solde * 0.035, 0) AS interets FROM comptes;
```
`ROUND(2.5)` = 3, `TRUNC(2.9)` = 2 : arrondir et tronquer ne sont pas la même chose, et en banque, la règle d'arrondi est souvent **réglementaire**.

**Fonctions de dates**

| Fonction | Rôle |
|---|---|
| `CURRENT_DATE`, `CURRENT_TIMESTAMP`, `NOW()` | date / heure actuelle |
| `EXTRACT(YEAR FROM d)`, `EXTRACT(MONTH FROM d)` | extraire une partie |
| `DATE_TRUNC('month', d)` | ramener au début du mois |
| `AGE(d1, d2)` | écart en années/mois/jours |
| `d + INTERVAL '30 days'` | ajouter une durée |
| `TO_CHAR(d, 'DD/MM/YYYY')` | formater pour l'affichage |

```sql
SELECT prenom, nom,
       EXTRACT(YEAR FROM AGE(CURRENT_DATE, date_naissance)) AS age
FROM clients;
```

**Fonctions conditionnelles** — `GREATEST(a, b, …)`, `LEAST(a, b, …)`, et les expressions `CASE`, `COALESCE`, `NULLIF` (leçon 3.3).

**Fonctions de gestion des NULL** — `COALESCE(a, b, …)` renvoie la première valeur non nulle ; `NULLIF(a, b)` renvoie NULL si a = b. Détaillées en 3.3.

**Fonctions de conversion** — `CAST`, `::`, `TO_CHAR`, `TO_DATE`, `TO_NUMBER`.
```sql
SELECT TO_DATE('05/01/2025', 'DD/MM/YYYY');
SELECT TO_CHAR(1250000, 'FM9 999 999');
```

### Les pièges

- Appliquer une fonction sur une colonne dans le `WHERE` (`WHERE UPPER(ville) = 'ABIDJAN'`) : correct, mais empêche un index ordinaire (module 11).
- Les fonctions de dates diffèrent beaucoup d'un moteur à l'autre (`DATEADD` en SQL Server, `DATE_ADD` en MySQL). Vérifiez toujours la documentation de **votre** moteur.

### Exercice 3.2

1. Affichez les noms des clients en majuscules et leur prénom avec seulement l'initiale (« KOUASSI K. »).
2. Extrayez le **domaine** de chaque email (ce qui suit le `@`).
3. Affichez l'âge de chaque client. Que se passe-t-il pour Marie N'Guessan ?
4. Affichez les virements avec la date au format `JJ/MM/AAAA` et le mois en toutes lettres.
5. Pour chaque compte, calculez depuis combien d'**années complètes** il est ouvert.
6. Affichez les virements effectués un **week-end** (cherchez la bonne fonction).

- [ ] Acquis

---

## Leçon 3.3 — Expressions conditionnelles

### Le problème

Les règles métier sont pleines de « si… alors… sinon » : classer un client selon son solde, afficher « Non renseigné » au lieu d'un vide, éviter une division par zéro. Sans expressions conditionnelles, il faudrait sortir les données et faire ce travail dans le code de l'application.

### Les termes

**Expression CASE** — le « si… alors… sinon » de SQL. Elle produit une **valeur**, utilisable partout où une valeur est admise (`SELECT`, `WHERE`, `ORDER BY`…).

**CASE recherché** (searched CASE) — chaque branche a sa propre condition.
```sql
SELECT numero, solde,
       CASE
           WHEN solde >= 5000000 THEN 'Premium'
           WHEN solde >= 500000  THEN 'Standard'
           WHEN solde > 0        THEN 'Basique'
           ELSE 'À surveiller'
       END AS segment
FROM comptes;
```
Les branches sont évaluées **dans l'ordre** ; la première vraie gagne. Sans `ELSE`, le résultat est NULL.

**CASE simple** — compare une seule expression à des valeurs.
```sql
SELECT id,
       CASE statut
           WHEN 'VALIDE'     THEN 'Exécuté'
           WHEN 'REJETE'     THEN 'Refusé'
           WHEN 'EN_ATTENTE' THEN 'En cours'
       END AS statut_libelle
FROM virements;
```
Plus court, mais limité à l'égalité (et `CASE ville WHEN NULL` ne marche jamais).

**COALESCE** — première valeur non nulle d'une liste.
```sql
SELECT nom, COALESCE(email, 'Non renseigné') AS email FROM clients;
```
*Problème résolu :* valeurs par défaut à l'affichage, et calculs qui seraient « contaminés » par NULL (`solde + COALESCE(bonus, 0)`).

**NULLIF** — renvoie NULL si les deux arguments sont égaux.
```sql
-- Éviter la division par zéro : si le solde vaut 0, on divise par NULL → résultat NULL au lieu d'une erreur
SELECT numero, 50000 / NULLIF(solde, 0) AS ratio FROM comptes;
```
*Problème résolu :* la division par zéro, et les valeurs « bidon » (`NULLIF(libelle, '')` transforme une chaîne vide en NULL).

**Agrégation conditionnelle** — un `CASE` à l'intérieur d'une fonction d'agrégation, pour compter ou sommer selon une condition. On l'utilisera au module 4 :
```sql
SELECT SUM(CASE WHEN statut = 'VALIDE' THEN montant ELSE 0 END) AS total_valide
FROM virements;
```

### Les pièges

- Oublier le `ELSE` et obtenir des NULL inattendus.
- Ordonner mal les `WHEN` : `WHEN solde > 0` avant `WHEN solde >= 5000000` classe tout le monde en « Basique ».
- Types incohérents entre branches (`THEN 'Oui'` et `THEN 1`) : erreur.

### Exercice 3.3

1. Classez les clients par tranche d'âge : « < 30 ans », « 30-45 ans », « > 45 ans », « Âge inconnu ».
2. Affichez les virements avec leur libellé, ou « Sans libellé » s'il est vide.
3. Affichez les comptes avec une colonne `alerte` : « Solde nul » si le solde vaut 0, « Compte inactif » s'il est inactif, « OK » sinon. Que se passe-t-il pour un compte inactif à solde nul ? Est-ce le comportement voulu ? Justifiez votre ordre des branches.
4. Triez les virements pour afficher d'abord les EN_ATTENTE, puis les REJETE, puis les VALIDE (indice : `CASE` dans `ORDER BY`).
5. Écrivez en une seule requête : le nombre de virements validés, le nombre de rejetés, et le montant total des validés (agrégation conditionnelle ; vous pouvez lire le début du module 4).

- [ ] Acquis

---

[← Module 2 — Bases des requêtes](02-bases-des-requetes.md) · [Sommaire](00-introduction.md) · [Module 4 — Agrégation →](04-agregation.md)
