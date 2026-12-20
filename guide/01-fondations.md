[← Introduction](00-introduction.md) · [Sommaire](00-introduction.md) · [Module 2 — Bases des requêtes →](02-bases-des-requetes.md)

---

# Module 1 — Fondations

## Leçon 1.1 — Concepts relationnels

### Le problème

Imaginez que la banque stocke tout dans un seul fichier Excel : une ligne par virement, avec le nom, l'adresse et le téléphone du client recopiés à chaque fois.

1. **Redondance** : le client change d'adresse, il faut modifier des milliers de lignes.
2. **Incohérence** : on corrige 999 lignes sur 1 000 et la base se contredit.
3. **Aucune garantie** : rien n'empêche un virement vers un compte qui n'existe pas.

Le **modèle relationnel** (Edgar Codd, 1970) règle cela : chaque sorte d'information est rangée **à un seul endroit**, et les informations sont **reliées** entre elles par des identifiants.

### Les termes

**Table**
- *Ce que c'est :* un ensemble de données sur un même sujet (`clients`, `comptes`, `virements`).
- *Problème résolu :* le « tout mélangé ». Chaque sujet a sa place.

**Colonne** (attribut)
- *Ce que c'est :* une caractéristique partagée par toutes les lignes (`nom`, `solde`). Chaque colonne a un **type**.
- *Problème résolu :* la saisie anarchique. Un `solde` de type numérique refuse le texte « beaucoup ».

**Ligne** (enregistrement, tuple)
- *Ce que c'est :* une occurrence concrète : un client précis, un virement précis. Une ligne = un fait.
- *Point clé :* en SQL, les lignes d'une table **n'ont pas d'ordre garanti**. Si vous voulez un ordre, vous le demandez (leçon 2.3).

**Schéma**
- *Ce que c'est :* un espace de noms qui regroupe des tables (dans notre script : `banque`).
- *Problème résolu :* le désordre quand la base grossit (des centaines de tables), et la gestion des droits par domaine (`compta`, `rh`).
- *Attention :* le mot « schéma » désigne aussi, plus largement, la **structure** de la base (le plan des tables). Le contexte dit lequel.

**Relation**
- *Ce que c'est :* le lien entre deux tables. Un compte appartient à un client.
- *Problème résolu :* la recopie. On ne recopie pas le client dans chaque compte, on y met une **référence** vers lui.
- *Le saviez-vous :* en théorie, « relation » désigne la table elle-même. En pratique, on l'emploie pour les liens.

**Contrainte**
- *Ce que c'est :* une règle que la base fait respecter elle-même.
- *Problème résolu :* les données incohérentes. La règle est dans la base : elle protège même quand l'application a un bug, ou quand quelqu'un modifie les données à la main.

**Clé primaire** (PRIMARY KEY)
- *Ce que c'est :* la colonne (ou le groupe de colonnes) qui identifie **une ligne de façon unique et jamais nulle**.
- *Problème résolu :* l'ambiguïté. Notre base contient **deux** « Kouassi Koffi » : seul `id` les distingue.

**Clé étrangère** (FOREIGN KEY)
- *Ce que c'est :* une colonne qui contient la clé primaire d'une autre table (`comptes.client_id` → `clients.id`).
- *Problème résolu :* les références fantômes. La base refuse un compte rattaché au client 999 s'il n'existe pas.

### Les types de relations

| Type | Exemple | Mise en œuvre |
|---|---|---|
| Un à plusieurs (1-N) | un client → plusieurs comptes | clé étrangère côté « plusieurs » (`comptes.client_id`) |
| Un à un (1-1) | un client → une fiche KYC | clé étrangère + contrainte d'unicité |
| Plusieurs à plusieurs (N-N) | comptes joints ↔ clients | une **table d'association** avec deux clés étrangères |

### Les pièges

- Prendre une donnée « métier » comme clé primaire (nom, email) : elle peut changer ou se répéter.
- Croire que l'ordre des lignes affiché est fiable.
- Mettre toutes les règles dans le code Java et aucune dans la base : le jour où un script corrige des données à la main, rien ne protège.

### Exercice 1.1

Sans écrire de SQL, pour la table `virements` (un virement va d'un compte à un autre) :

1. Quelles **colonnes** proposez-vous ?
2. Quelle est la **clé primaire** ?
3. Quelles **clés étrangères**, vers quelles tables ?
4. Citez **deux contraintes** et le problème que chacune évite.
5. Un compte joint appartient à deux clients. Notre modèle actuel le permet-il ? Que faudrait-il changer ?

Comparez ensuite votre réponse à la table `virements` du script (après avoir répondu !) et expliquez les différences.

- [ ] Acquis

---

## Leçon 1.2 — Les familles d'instructions SQL

### Le problème

SQL n'est pas qu'un langage pour « lire » des données. Il sert aussi à créer la structure, modifier les données, sécuriser l'accès et garantir que plusieurs opérations réussissent ensemble. Connaître les familles vous aide à savoir **quel outil** prendre et **quel risque** vous prenez.

### Les termes

**DDL — Data Definition Language** (langage de définition)
- *Instructions :* `CREATE`, `ALTER`, `DROP`, `TRUNCATE`.
- *Problème résolu :* décrire et faire évoluer la **structure** (tables, colonnes, contraintes).
- *Risque :* `DROP TABLE clients` supprime la table et toutes ses données.

**DML — Data Manipulation Language** (langage de manipulation)
- *Instructions :* `INSERT`, `UPDATE`, `DELETE` (et `MERGE`).
- *Problème résolu :* modifier le **contenu**.
- *Risque :* un `UPDATE` sans `WHERE` modifie toutes les lignes.

**DQL — Data Query Language** (langage d'interrogation)
- *Instruction :* `SELECT`.
- *Problème résolu :* lire, filtrer, combiner et résumer les données. C'est ce que vous écrirez 80 % du temps.
- *Note :* beaucoup d'ouvrages classent `SELECT` dans le DML. Le roadmap le sépare, ce qui est pédagogiquement utile : lire ne modifie rien.

**TCL — Transaction Control Language** (contrôle des transactions)
- *Instructions :* `BEGIN`, `COMMIT`, `ROLLBACK`, `SAVEPOINT`.
- *Problème résolu :* un virement = débiter un compte **et** créditer l'autre. Si la seconde opération échoue, la première doit être annulée. Le TCL garantit le « tout ou rien » (module 10).

**Permissions — DCL, Data Control Language**
- *Instructions :* `GRANT`, `REVOKE`.
- *Problème résolu :* qui a le droit de faire quoi. Un conseiller lit les comptes, mais ne supprime pas de table (module 13).

**Syntaxe d'une instruction**
- Une instruction se termine par `;`.
- Les **mots-clés** (`SELECT`, `FROM`) ne sont pas sensibles à la casse. Convention : en majuscules, pour la lisibilité.
- Les **identifiants** (noms de tables, colonnes) : en PostgreSQL, ils sont convertis en minuscules sauf s'ils sont entre guillemets doubles (`"Clients"`). Conseil : tout en minuscules, sans guillemets, avec des `_`.
- Les **chaînes de caractères** se mettent entre **apostrophes simples** : `'Abidjan'`. Une apostrophe dans le texte se double : `'N''Guessan'`.
- Commentaires : `-- sur une ligne` ou `/* sur plusieurs lignes */`.

```sql
-- DQL : lire
SELECT nom, prenom FROM clients;

-- DML : modifier (ne l'exécutez pas encore)
-- UPDATE comptes SET solde = solde + 1000 WHERE id = 1;
```

### Les pièges

- Utiliser des guillemets doubles pour une chaîne : `WHERE ville = "Abidjan"` provoque une erreur en PostgreSQL (il cherche une **colonne** nommée Abidjan).
- Oublier qu'en dehors d'une transaction explicite, chaque instruction est validée immédiatement (autocommit) : pas de « Ctrl+Z ».

### Exercice 1.2

1. Classez dans la bonne famille : `SELECT`, `DROP`, `GRANT`, `UPDATE`, `ROLLBACK`, `ALTER`, `INSERT`, `REVOKE`, `TRUNCATE`, `COMMIT`.
2. Parmi elles, lesquelles peuvent faire **perdre des données** ? Expliquez comment.
3. Exécutez `SELECT nom, prenom FROM clients;` puis `select NOM, PRENOM from CLIENTS;`. Même résultat ? Pourquoi ?
4. Écrivez une requête qui affiche le client dont le nom est `N'Guessan` (vous n'avez vu que `SELECT … FROM …` et le texte ci-dessus : cherchez, et dites-moi où vous bloquez).

- [ ] Acquis

---

## Leçon 1.3 — Les types de données

### Le problème

Le type d'une colonne décide de **ce qu'on peut y mettre**, de **la place occupée**, de **la précision** des calculs et du **tri**. Une erreur de type est souvent invisible au début et coûteuse plus tard : un montant mal typé peut perdre des centimes à chaque calcul.

### Les termes

**Entiers** — `SMALLINT` (±32 767), `INTEGER` / `INT` (±2,1 milliards), `BIGINT` (±9,2 × 10¹⁸)
- *Problème résolu :* compter et identifier, sans décimales, de façon exacte et rapide.
- *Choix :* `INT` par défaut ; `BIGINT` pour des identifiants de tables très volumineuses (journaux, transactions).
- `SERIAL` / `GENERATED ... AS IDENTITY` : un entier auto-incrémenté pour les clés (module 8).

**Nombres décimaux** — `NUMERIC(p, s)` / `DECIMAL(p, s)` vs `REAL` / `DOUBLE PRECISION`
- `NUMERIC(15,2)` : 15 chiffres au total, dont 2 après la virgule. **Exact.**
- `REAL`, `DOUBLE PRECISION` : nombres à virgule flottante. **Approximatifs** (`0.1 + 0.2` ne donne pas exactement `0.3`).
- *Problème résolu :* les montants. **Règle d'or bancaire : l'argent se stocke en `NUMERIC`, jamais en flottant.**

```sql
SELECT 0.1::DOUBLE PRECISION + 0.2::DOUBLE PRECISION;  -- 0.30000000000000004
SELECT 0.1::NUMERIC + 0.2::NUMERIC;                    -- 0.3
```

**Texte** — `CHAR(n)`, `VARCHAR(n)`, `TEXT`
- `CHAR(3)` : longueur fixe, complétée par des espaces. Utile pour les codes de taille fixe (`'XOF'`, `'EUR'`).
- `VARCHAR(100)` : longueur variable, avec un maximum. Le maximum sert de **règle métier** (un nom ne fait pas 10 000 caractères).
- `TEXT` : longueur variable sans maximum. En PostgreSQL, aucune différence de performance avec `VARCHAR`.

**Dates et heures** — `DATE`, `TIME`, `TIMESTAMP`, `TIMESTAMPTZ`, `INTERVAL`
- `DATE` : un jour (`2025-01-05`).
- `TIMESTAMP` : date + heure, **sans** fuseau horaire.
- `TIMESTAMPTZ` : date + heure **avec** gestion du fuseau. Recommandé dès que des utilisateurs ou serveurs sont dans plusieurs fuseaux.
- `INTERVAL` : une durée (`'3 days'`, `'2 hours'`).
- *Problème résolu :* stocker des dates comme du texte (`'05/01/2025'`) empêche de trier correctement, de calculer des écarts et de vérifier qu'une date existe (le 31 février).

**Booléens** — `BOOLEAN` : `TRUE`, `FALSE` (et `NULL`)
- *Problème résolu :* les états oui/non (`actif`). Mieux qu'un `'O'`/`'N'` en texte, qui accepte aussi `'o'`, `'Oui'`, `'X'`…

**Données binaires** — `BYTEA` (PostgreSQL), `BLOB` (autres moteurs)
- *Ce que c'est :* des octets bruts (image, PDF, empreinte cryptographique).
- *Bonne pratique :* pour les gros fichiers, on stocke le fichier sur disque ou dans un stockage objet et **seulement son chemin** en base. La base reste légère et les sauvegardes rapides.

**NULL — l'absence de valeur**
- *Ce que c'est :* « valeur inconnue ou non applicable ». Ce n'est **ni** zéro, **ni** une chaîne vide, **ni** FALSE.
- *Problème résolu :* distinguer « le client n'a pas d'email » de « le client a un email vide ».
- *Conséquence majeure :* toute comparaison avec NULL donne NULL (inconnu), pas TRUE ni FALSE. `NULL = NULL` n'est **pas** vrai. Vous le verrez en détail à la leçon 2.2.

### Les pièges

- Montants en `FLOAT` : erreurs d'arrondi cumulées.
- Dates en `VARCHAR` : tri faux (`'10/01/2025'` avant `'2/01/2025'`).
- Numéros de téléphone ou de compte en entier : le `0` initial disparaît, et on ne fait jamais de calcul dessus. **Si on ne calcule pas dessus, c'est du texte.**
- Utiliser `NULL` et `''` indifféremment pour la même signification.

### Exercice 1.3

1. Pour chaque donnée, proposez un type PostgreSQL et justifiez : montant d'un prêt, taux d'intérêt annuel, numéro de téléphone, date de naissance, heure exacte d'une connexion à l'Internet Banking, nombre d'enfants, photo d'identité, code devise.
2. Exécutez et expliquez le résultat :
   ```sql
   SELECT 10 / 4, 10.0 / 4, 10 / 4.0;
   SELECT NULL = NULL;
   SELECT '2025-02-30'::DATE;
   ```
3. Dans le script, pourquoi `devise` est en `CHAR(3)` et `numero` en `VARCHAR(20)` ?
4. Pourquoi `solde` est en `NUMERIC(15,2)` ? Que se passerait-il avec `NUMERIC(5,2)` pour le compte CI-0010 ?

- [ ] Acquis

---

[← Introduction](00-introduction.md) · [Sommaire](00-introduction.md) · [Module 2 — Bases des requêtes →](02-bases-des-requetes.md)
