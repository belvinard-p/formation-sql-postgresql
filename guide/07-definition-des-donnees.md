[← Module 6 — Sous-requêtes et CTE](06-sous-requetes-et-cte.md) · [Sommaire](00-introduction.md) · [Module 8 — Manipulation des données (DML) →](08-manipulation-des-donnees.md)

---

# Module 7 — Définition des données (DDL)

## Leçon 7.1 — Créer des structures

### Le problème

Jusqu'ici, vous avez interrogé une base qui existait déjà. En projet, c'est vous qui la créez. Une structure bien définie dès le départ évite des années de données sales ; une structure mal pensée se paie à chaque requête.

### Les termes

**CREATE DATABASE** — crée une base de données (un ensemble isolé de schémas, avec ses propres connexions).
```sql
CREATE DATABASE kanbanda;
```
Une application = en général une base. On ne fait pas de requête entre deux bases en PostgreSQL standard.

**CREATE SCHEMA** — crée un espace de noms dans la base.
```sql
CREATE SCHEMA audit;
```
*Problème résolu :* séparer des domaines (`banque`, `audit`, `staging`) et donner des droits différents par domaine.

**CREATE TABLE** — crée une table avec ses colonnes et ses contraintes.
```sql
CREATE TABLE banque.cartes (
    id             SERIAL PRIMARY KEY,
    compte_id      INT NOT NULL REFERENCES banque.comptes(id),
    numero_masque  CHAR(19) NOT NULL,
    date_expiration DATE NOT NULL,
    plafond        NUMERIC(12,2) NOT NULL DEFAULT 500000,
    bloquee        BOOLEAN NOT NULL DEFAULT FALSE
);
```

**Définition de colonne** — `nom type [contraintes] [valeur par défaut]`. Chaque élément répond à une question : *que contient-elle ? est-elle obligatoire ? unique ? que vaut-elle si on ne dit rien ?*

**Valeurs par défaut** (`DEFAULT`) — la valeur utilisée quand l'`INSERT` ne précise pas la colonne.
- *Problème résolu :* éviter de répéter partout `actif = TRUE`, `date_creation = aujourd'hui`.
- Peut être une expression : `DEFAULT CURRENT_TIMESTAMP`.

**Tables temporaires** (`CREATE TEMP TABLE`) — tables qui disparaissent à la fin de la session (ou de la transaction).
- *Problème résolu :* stocker un résultat intermédiaire lourd pendant un traitement (import, calcul de fin de mois), sans polluer le schéma.
```sql
CREATE TEMP TABLE soldes_fin_mois AS
SELECT id, solde FROM banque.comptes;
```

### Les pièges

- Créer des tables sans clé primaire.
- Mettre des colonnes nullables « par défaut » : en PostgreSQL, une colonne est nullable tant qu'on ne dit pas `NOT NULL`. **Inversez le réflexe : tout est `NOT NULL` sauf justification.**
- Noms de tables au pluriel ici, au singulier là : choisissez une convention et tenez-la (leçon 9.3).

### Exercice 7.1

1. Créez un schéma `exercices` et, dedans, une table `beneficiaires` : un client enregistre des bénéficiaires (nom, numéro de compte externe, banque, date d'ajout, actif). Justifiez chaque type, chaque `NOT NULL` et chaque `DEFAULT`.
2. Créez une table temporaire contenant les clients d'Abidjan avec leur solde total. Fermez la session, rouvrez-la : que constatez-vous ?
3. Relisez le script de la mini-banque : listez chaque `DEFAULT` et dites quel problème il résout.

- [ ] Acquis

---

## Leçon 7.2 — Les contraintes

### Le problème

L'application validera les données… sauf le jour où quelqu'un fait une correction à la main, où un autre service écrit dans la même table, où un développeur oublie une vérification. Les contraintes sont la **dernière ligne de défense** : la base refuse ce qui est invalide, quelle que soit la source.

### Les termes

**PRIMARY KEY** — unique + non nulle ; une seule par table. Crée automatiquement un index.

**FOREIGN KEY** — la valeur doit exister dans la table référencée (ou être NULL si la colonne l'autorise).
```sql
client_id INT NOT NULL REFERENCES clients(id)
-- ou, en contrainte de table :
FOREIGN KEY (client_id) REFERENCES clients(id)
```

**UNIQUE** — pas deux lignes avec la même valeur (plusieurs NULL sont autorisés par défaut en PostgreSQL ; depuis la version 15, `UNIQUE NULLS NOT DISTINCT` permet de n'en accepter qu'un).
*Problème résolu :* deux clients avec le même email, deux comptes avec le même numéro.

**NOT NULL** — valeur obligatoire. La contrainte la plus simple et la plus utile.

**CHECK** — une condition booléenne que chaque ligne doit respecter.
```sql
CHECK (montant > 0)
CHECK (type IN ('COURANT', 'EPARGNE'))
CHECK (compte_source_id <> compte_dest_id)
```
Une condition CHECK évaluée à NULL est **acceptée** (logique à trois valeurs) : combinez avec `NOT NULL`.

**Actions référentielles** — ce qui arrive aux lignes « enfants » quand la ligne « parent » est supprimée ou que sa clé change :

| Action | Effet si on supprime le client |
|---|---|
| `NO ACTION` / `RESTRICT` (défaut) | suppression **refusée** tant qu'il a des comptes |
| `CASCADE` | ses comptes sont **supprimés aussi** |
| `SET NULL` | `comptes.client_id` passe à NULL |
| `SET DEFAULT` | `comptes.client_id` prend sa valeur par défaut |

```sql
compte_id INT NOT NULL REFERENCES comptes(id) ON DELETE CASCADE
```
*En banque :* on ne supprime quasiment jamais un client ou un compte (obligation de conservation). `RESTRICT` est le choix prudent ; `CASCADE` est dangereux sur des données financières.

**Nommer ses contraintes** — `CONSTRAINT chk_montant_positif CHECK (montant > 0)`. Le message d'erreur cite ce nom : bien plus clair en production que `virements_montant_check`.

### Les pièges

- `ON DELETE CASCADE` « pour que ça marche » : un `DELETE` d'une ligne efface des milliers de lignes en chaîne.
- Oublier qu'une clé étrangère **ne crée pas d'index** en PostgreSQL sur la colonne enfant (à créer soi-même, module 11).

### Exercice 7.2

Testez chaque contrainte du script en essayant de la **violer**. Pour chaque essai, notez l'instruction, le message d'erreur et la contrainte responsable :

1. Un compte rattaché au client 999.
2. Un virement de montant négatif.
3. Un virement d'un compte vers lui-même.
4. Un client avec l'email d'un client existant.
5. Un compte de type `'TITRE'`.
6. La suppression du client 1.
7. Ajoutez à votre table `beneficiaires` (exercice 7.1) toutes les contraintes utiles, **nommées**. Quelle action référentielle choisissez-vous si le client est supprimé ? Justifiez.

- [ ] Acquis

---

## Leçon 7.3 — Faire évoluer le schéma

### Le problème

Un schéma n'est jamais figé : nouvelle réglementation, nouveau produit, erreur de conception. Il faut le modifier **sans perdre de données** et, souvent, **sans arrêter le service**.

### Les termes

**ALTER TABLE** — modifie une table existante.

**Ajouter des colonnes**
```sql
ALTER TABLE clients ADD COLUMN telephone VARCHAR(20);
ALTER TABLE clients ADD COLUMN pays CHAR(2) NOT NULL DEFAULT 'CI';
```
Ajouter une colonne `NOT NULL` **sans** `DEFAULT` sur une table non vide : erreur (que mettre dans les lignes existantes ?).

**Changer le type d'une colonne**
```sql
ALTER TABLE agences ALTER COLUMN ville TYPE VARCHAR(150);
ALTER TABLE comptes ALTER COLUMN numero TYPE VARCHAR(30);
```
Certains changements **réécrivent toute la table** et la verrouillent pendant ce temps : sur une table de 50 millions de lignes, c'est une interruption de service.

**Ajouter / supprimer une contrainte**
```sql
ALTER TABLE clients ADD CONSTRAINT chk_email CHECK (email LIKE '%@%');
ALTER TABLE clients DROP CONSTRAINT chk_email;
```

**Renommer des objets**
```sql
ALTER TABLE clients RENAME COLUMN date_creation TO date_entree_relation;
ALTER TABLE beneficiaires RENAME TO destinataires;
```
Renommer casse **tout le code** qui utilise l'ancien nom (applications, rapports, vues).

**Supprimer des objets** — `DROP TABLE`, `DROP COLUMN`, `DROP SCHEMA`.
```sql
ALTER TABLE clients DROP COLUMN telephone;
DROP TABLE IF EXISTS exercices.beneficiaires;
```
Irréversible (sauf restauration de sauvegarde).

**Gestion des dépendances** — une table peut être référencée par des clés étrangères, des vues, des fonctions. PostgreSQL **refuse** de supprimer un objet dont d'autres dépendent, sauf avec `CASCADE`, qui supprime aussi les dépendants. Lisez toujours le message d'erreur : il liste les dépendances.

### Les pièges

- `DROP … CASCADE` sans lire ce qui va être supprimé.
- Modifier la structure en production à la main, sans script versionné (module 14).
- Renommer une colonne utilisée par une application en service : il faut une transition (ajouter la nouvelle, copier, basculer le code, supprimer l'ancienne).

### Exercice 7.3

Dans votre schéma `exercices` (pas dans `banque`) :

1. Copiez la table clients : `CREATE TABLE exercices.clients_copie AS SELECT * FROM banque.clients;`
2. Ajoutez une colonne `telephone`, puis une colonne `pays` obligatoire avec la valeur par défaut `'CI'`.
3. Tentez d'ajouter une colonne `segment` `NOT NULL` sans défaut. Expliquez l'erreur et donnez deux façons de la contourner proprement.
4. Agrandissez `nom` à 150 caractères. Essayez ensuite de le **réduire** à 5 caractères : que se passe-t-il ?
5. Essayez `DROP TABLE banque.clients;` **dans une transaction** (`BEGIN; … ROLLBACK;`). Lisez le message et expliquez-le.
6. Décrivez les étapes pour renommer `clients.ville` en `clients.commune` dans une application en production sans interruption.

- [ ] Acquis

---

[← Module 6 — Sous-requêtes et CTE](06-sous-requetes-et-cte.md) · [Sommaire](00-introduction.md) · [Module 8 — Manipulation des données (DML) →](08-manipulation-des-donnees.md)
