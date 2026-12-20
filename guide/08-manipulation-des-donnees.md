[← Module 7 — Définition des données (DDL)](07-definition-des-donnees.md) · [Sommaire](00-introduction.md) · [Module 9 — Modélisation des données →](09-modelisation.md)

---

# Module 8 — Manipulation des données (DML)

## Leçon 8.1 — Insérer des données

### Le problème

Les données arrivent par l'application, par des imports de fichiers, par des copies entre tables. Il faut savoir insérer efficacement, récupérer les identifiants générés et gérer les doublons.

### Les termes

**INSERT** — ajoute des lignes. **Toujours** lister les colonnes.
```sql
INSERT INTO clients (nom, prenom, email, ville, agence_id)
VALUES ('Touré', 'Fatou', 'fatou.toure@mail.ci', 'Abidjan', 2);
```
Sans liste de colonnes, l'instruction dépend de l'ordre physique des colonnes et casse dès qu'on en ajoute une.

**Insertions multiples** — plusieurs lignes en une instruction : beaucoup plus rapide qu'une boucle d'`INSERT` (un aller-retour réseau au lieu de mille).
```sql
INSERT INTO agences (nom, ville) VALUES
('Agence Korhogo', 'Korhogo'),
('Agence Daloa',   'Daloa');
```

**INSERT SELECT** — insère le résultat d'une requête.
```sql
INSERT INTO exercices.clients_copie (id, nom, prenom, email, ville, date_naissance, agence_id, date_creation)
SELECT id, nom, prenom, email, ville, date_naissance, agence_id, date_creation
FROM banque.clients WHERE ville = 'Bouaké';
```
*Problème résolu :* archivage, copie de données, chargement d'une table de reporting.

**Valeurs par défaut** — omettre la colonne, ou écrire `DEFAULT` explicitement.

**Identifiants générés** — `SERIAL` (historique PostgreSQL) ou `GENERATED ALWAYS AS IDENTITY` (norme SQL, recommandé pour les nouvelles tables). La base attribue le numéro ; on ne le choisit pas.
- Les numéros **ne sont pas** garantis sans trous : une transaction annulée « consomme » un numéro. Ne jamais utiliser un identifiant auto-incrémenté comme numéro de pièce comptable qui doit être continu.

**RETURNING** (PostgreSQL) — renvoie les valeurs de la ligne insérée, dont l'identifiant généré.
```sql
INSERT INTO comptes (numero, client_id, type, date_ouverture)
VALUES ('CI-0013', 2, 'EPARGNE', CURRENT_DATE)
RETURNING id, numero, solde;
```
*Problème résolu :* éviter un second `SELECT` (et la course entre deux sessions) pour retrouver l'id créé.

**Gestion des conflits** — `ON CONFLICT` (PostgreSQL, « upsert ») : que faire si l'insertion viole une contrainte d'unicité.
```sql
INSERT INTO clients (nom, prenom, email, agence_id)
VALUES ('Traoré', 'Aminata', 'aminata.traore@mail.ci', 2)
ON CONFLICT (email) DO NOTHING;

INSERT INTO clients (nom, prenom, email, ville, agence_id)
VALUES ('Traoré', 'Aminata', 'aminata.traore@mail.ci', 'Yamoussoukro', 2)
ON CONFLICT (email) DO UPDATE SET ville = EXCLUDED.ville;
```
`EXCLUDED` désigne la ligne qu'on tentait d'insérer. Équivalent norme SQL : `MERGE` (PostgreSQL 15+).

### Exercice 8.1

Travaillez dans une transaction pour pouvoir annuler : `BEGIN;` … `ROLLBACK;`

1. Insérez un nouveau client et récupérez son id avec `RETURNING`.
2. Ouvrez-lui deux comptes en une seule instruction.
3. Réinsérez le même client (même email) : observez l'erreur, puis réécrivez l'`INSERT` pour ne rien faire en cas de doublon, puis pour mettre à jour sa ville.
4. Archivez dans `exercices.virements_archive` (créée par `CREATE TABLE … AS … WITH NO DATA`) tous les virements de janvier 2025 avec un `INSERT SELECT`.
5. Faites un `INSERT` puis un `ROLLBACK`, puis un nouvel `INSERT` validé : l'identifiant obtenu suit-il immédiatement le précédent ? Expliquez.

- [ ] Acquis

---

## Leçon 8.2 — Mettre à jour des données

### Le problème

Les soldes bougent, les clients déménagent, les statuts changent. Un `UPDATE` mal écrit est l'une des erreurs les plus graves en production : il modifie silencieusement des milliers de lignes.

### Les termes

**UPDATE** — modifie des lignes existantes.
```sql
UPDATE clients SET ville = 'Abidjan' WHERE id = 5;
```

**Mises à jour conditionnelles** — le `WHERE` décide **quelles** lignes ; `CASE` peut décider **quelle valeur**.
```sql
UPDATE comptes
SET solde = solde + CASE WHEN type = 'EPARGNE' THEN solde * 0.035 ELSE 0 END
WHERE actif;
```

**Mises à jour avec jointure** — modifier une table selon les valeurs d'une autre (`UPDATE … FROM` en PostgreSQL).
```sql
-- Désactiver les comptes des clients de l'agence 4
UPDATE comptes co
SET actif = FALSE
FROM clients c
WHERE c.id = co.client_id AND c.agence_id = 4;
```

**Mises à jour par sous-requête**
```sql
UPDATE comptes
SET actif = FALSE
WHERE client_id IN (SELECT id FROM clients WHERE agence_id = 4);
```

**Retourner les lignes modifiées** — `RETURNING` fonctionne aussi avec `UPDATE`.
```sql
UPDATE comptes SET solde = solde - 2500 WHERE id = 1 RETURNING numero, solde;
```

**Pratiques de mise à jour sûre**
1. **Écrire d'abord le `SELECT`** avec le même `WHERE`, et compter les lignes.
2. Ouvrir une **transaction** (`BEGIN`), exécuter l'`UPDATE`, vérifier le nombre de lignes affectées, puis `COMMIT` ou `ROLLBACK`.
3. Se méfier des `UPDATE` sans `WHERE` (certains outils permettent de les interdire).
4. Pour une correction de masse en production : sauvegarder les lignes concernées avant (`CREATE TABLE sauvegarde_x AS SELECT …`).

### Exercice 8.2

Toujours dans `BEGIN; … ROLLBACK;` :

1. Bloquez (`actif = FALSE`) tous les comptes à solde nul. Faites d'abord le `SELECT` de contrôle.
2. Appliquez des frais de tenue de compte de 1 500 à tous les comptes courants actifs en XOF, et affichez les comptes modifiés avec leur nouveau solde.
3. Passez à `'REJETE'` les virements `'EN_ATTENTE'` dont le compte source a un solde inférieur au montant (`UPDATE … FROM`).
4. Vous exécutez par erreur `UPDATE clients SET ville = 'Abidjan';` dans une session **sans** transaction. Que s'est-il passé ? Comment auriez-vous pu l'éviter ? Comment réparer ?
5. Écrivez votre « checklist personnelle » d'un `UPDATE` en production (5 points maximum).

- [ ] Acquis

---

## Leçon 8.3 — Supprimer des données

### Le problème

Supprimer est l'action la plus risquée et la plus encadrée, surtout en banque, où la réglementation impose souvent de **conserver** les données plusieurs années. Il faut savoir supprimer… et savoir quand ne pas le faire.

### Les termes

**DELETE** — supprime des lignes.
```sql
DELETE FROM virements WHERE statut = 'REJETE' AND date_virement < '2025-01-01';
```

**Suppressions conditionnelles** — mêmes règles que l'`UPDATE` : `SELECT` d'abord, transaction, vérification.

**Suppressions avec jointure** — `DELETE … USING` (PostgreSQL).
```sql
DELETE FROM virements v
USING comptes co
WHERE co.id = v.compte_source_id AND co.actif = FALSE;
```

**TRUNCATE** — vide **toute** une table, beaucoup plus vite qu'un `DELETE` (pas de traitement ligne par ligne).
- Ne déclenche pas les triggers `ON DELETE` ligne par ligne, réinitialise éventuellement les séquences (`RESTART IDENTITY`), et refuse de vider une table référencée par une clé étrangère (sauf `CASCADE`).
- *Usage typique :* tables de travail ou de chargement (staging).

**Suppressions en cascade** — via `ON DELETE CASCADE` sur les clés étrangères (leçon 7.2). Puissant, mais un seul `DELETE` peut en déclencher des milliers d'autres.

**Retourner les lignes supprimées** — `DELETE … RETURNING *`. Permet d'archiver en une seule instruction :
```sql
WITH supprimes AS (
    DELETE FROM virements WHERE statut = 'REJETE' RETURNING *
)
INSERT INTO exercices.virements_archive SELECT * FROM supprimes;
```

**Suppression logique** (soft delete) — au lieu de supprimer, on marque : `actif = FALSE` ou `date_suppression = now()`. C'est la norme pour les données métier : historique conservé, annulation possible, audit facilité. En contrepartie, chaque requête doit filtrer sur ce marqueur.

### Exercice 8.3

Dans `BEGIN; … ROLLBACK;` :

1. Supprimez les virements rejetés en les archivant **dans la même instruction** (CTE + `RETURNING`).
2. Essayez de supprimer le compte `CI-0001`. Que se passe-t-il et pourquoi ?
3. Comparez `DELETE FROM exercices.clients_copie;` et `TRUNCATE exercices.clients_copie;` : différences de comportement et de cas d'usage.
4. On vous demande de « supprimer » un client qui clôture sa relation. Proposez une solution de suppression logique : modification de structure, requête de clôture, et impact sur les requêtes existantes.

- [ ] Acquis

---

[← Module 7 — Définition des données (DDL)](07-definition-des-donnees.md) · [Sommaire](00-introduction.md) · [Module 9 — Modélisation des données →](09-modelisation.md)
