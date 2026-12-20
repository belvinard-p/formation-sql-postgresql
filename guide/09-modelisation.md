[← Module 8 — Manipulation des données (DML)](08-manipulation-des-donnees.md) · [Sommaire](00-introduction.md) · [Module 10 — Transactions et concurrence →](10-transactions-et-concurrence.md)

---

# Module 9 — Modélisation des données

## Leçon 9.1 — Conception relationnelle

### Le problème

Avant d'écrire un `CREATE TABLE`, il faut décider **quelles tables** créer. Une mauvaise conception ne se corrige pas avec de meilleures requêtes : elle se paie en données incohérentes, en requêtes contorsionnées et en migrations douloureuses.

### Les termes

**Identification des entités** — repérer les « choses » distinctes du métier, qui ont une identité propre et une durée de vie : client, compte, agence, virement, carte. Méthode simple : dans la description du besoin, les **noms communs** importants sont des entités candidates.

**Choix des attributs** — les caractéristiques de chaque entité. Questions à se poser : est-ce une donnée **de cette entité** ou d'une autre ? Est-elle **atomique** (une seule valeur) ? Est-elle **calculable** (l'âge se calcule depuis la date de naissance : on ne le stocke pas) ?

**Modélisation des relations** — comment les entités se lient : un client **possède** des comptes, un virement **débite** un compte et **crédite** un autre.

**Cardinalité** — combien d'occurrences de chaque côté :
- **1-1** : un client ↔ un dossier KYC.
- **1-N** : un client → N comptes. *Implémentation :* clé étrangère côté N.
- **N-N** : comptes joints ↔ clients. *Implémentation :* une table d'association (`titulaires(compte_id, client_id, role)`).
- Et l'**optionnalité** : un client peut-il exister **sans** compte ? (0..N ou 1..N). Elle se traduit en `NULL` / `NOT NULL` et en règles applicatives.

**Conception de la clé primaire** — stable (ne change jamais), unique, courte, sans signification métier de préférence (leçon 9.3).

**Conception des clés étrangères** — même type que la clé référencée, nom explicite (`compte_source_id` plutôt que `compte1`), `NOT NULL` si la relation est obligatoire, action référentielle choisie consciemment.

**Le schéma entité-relation (ERD)** — le plan de la base : des boîtes (entités) et des liens (relations, avec leurs cardinalités). On le dessine **avant** de coder.

### Exercice 9.1

Votre projet personnel Kanbanda (gestion de tâches type Kanban) servira de cas pratique :

1. Listez les entités (au moins : utilisateur, tableau, colonne, carte/tâche, commentaire, étiquette).
2. Pour chacune, les attributs et leurs types.
3. Les relations et leurs cardinalités (une carte peut-elle avoir plusieurs étiquettes ? un tableau plusieurs membres ?).
4. Dessinez l'ERD (papier, draw.io, dbdiagram.io…) et envoyez-le.
5. Modélisez les comptes joints dans la mini-banque : quelles tables changent, et comment ?

- [ ] Acquis

---

## Leçon 9.2 — Normalisation

### Le problème

La normalisation est la méthode formelle pour éliminer la **redondance** et les **anomalies** :
- *anomalie de mise à jour :* l'adresse du client est stockée à 3 endroits, on en modifie 2 ;
- *anomalie d'insertion :* impossible d'enregistrer une agence tant qu'elle n'a pas de client ;
- *anomalie de suppression :* en supprimant le dernier client d'une agence, on perd les informations de l'agence.

### Les termes

**Dépendance fonctionnelle** — A → B signifie « connaître A permet de connaître B avec certitude ». `client_id → nom` ; `numero_compte → client_id`. Toute la normalisation repose sur cette notion.

**Première forme normale (1FN)** — chaque cellule contient **une seule valeur atomique** ; pas de groupes répétés.
- *Violation :* une colonne `telephones = '0700000000, 0500000000'`, ou des colonnes `compte1`, `compte2`, `compte3`.
- *Correction :* une table séparée (`telephones(client_id, numero)`).

**Deuxième forme normale (2FN)** — 1FN, et chaque attribut non clé dépend de **toute** la clé (pas seulement d'une partie). Ne concerne que les clés composées.
- *Violation :* table `titulaires(compte_id, client_id, nom_client)` : `nom_client` ne dépend que de `client_id`.

**Troisième forme normale (3FN)** — 2FN, et aucun attribut non clé ne dépend d'un **autre attribut non clé** (pas de dépendance transitive).
- *Violation :* `clients(id, nom, agence_id, ville_agence)` : `ville_agence` dépend de `agence_id`, pas du client.

**Forme normale de Boyce-Codd (FNBC / BCNF)** — version plus stricte de la 3FN : pour toute dépendance A → B, A doit être une clé candidate. Les cas 3FN-mais-pas-FNBC sont rares ; retenez surtout que la 3FN est l'objectif courant.

Moyen mnémotechnique (de Bill Kent) : chaque attribut dépend « de la clé, de toute la clé, et de rien d'autre que la clé ».

**Dénormalisation contrôlée** — réintroduire **volontairement** de la redondance pour la performance ou la simplicité de lecture : stocker `solde` dans `comptes` alors qu'il pourrait être recalculé depuis tous les mouvements. C'est un **choix conscient**, documenté, avec un mécanisme qui garantit la cohérence (transaction, trigger, recalcul).

### Exercice 9.2

Voici une table « tout-en-un » issue d'un ancien fichier Excel :

```
operations(num_operation, date_op, num_compte, type_compte, nom_client,
           tel_client, agence, ville_agence, montant, devise, taux_change_du_jour)
```

1. Listez les dépendances fonctionnelles.
2. Identifiez les violations de 1FN, 2FN et 3FN (s'il y a des clients à plusieurs téléphones, que se passe-t-il ?).
3. Décomposez en tables en 3FN et donnez leurs clés.
4. Montrez une anomalie de mise à jour, d'insertion et de suppression dans la table d'origine.
5. Notre table `comptes` stocke `solde`. Est-ce une dénormalisation ? Quel risque, et comment le maîtriser ?

- [ ] Acquis

---

## Leçon 9.3 — Intégrité et conventions de nommage

### Le problème

Un modèle juste mais mal nommé ou mal protégé reste fragile : on se trompe de colonne, on stocke des valeurs hors domaine, on perd les liens. Cette leçon rassemble les règles qui rendent une base **fiable et lisible pendant des années**.

### Les termes

**Intégrité de domaine** — chaque valeur appartient à son domaine autorisé : bon type, `CHECK`, `NOT NULL`, listes de valeurs.

**Intégrité d'entité** — chaque ligne est identifiable de façon unique : une clé primaire, jamais nulle.

**Intégrité référentielle** — chaque référence pointe vers une ligne qui existe : les clés étrangères.

**Conventions de nommage** — quelques règles courantes (l'important est d'en avoir **une** et de la tenir) :
- minuscules et `snake_case` : `date_ouverture`, pas `DateOuverture` ;
- tables au pluriel (`clients`) **ou** au singulier (`client`), mais pas les deux ;
- clé primaire `id`, clé étrangère `<entité>_id` (`client_id`) ;
- booléens qui se lisent comme une question : `actif`, `est_bloque` ;
- dates suffixées : `date_ouverture` ou `ouvert_le` ;
- contraintes et index préfixés : `pk_`, `fk_`, `uq_`, `chk_`, `idx_`.

**Clés de substitution** (surrogate keys) — un identifiant **sans signification métier**, généré par la base (`id SERIAL`).
- *Avantages :* stable, court, ne change jamais.
- *Inconvénient :* ne garantit pas l'unicité métier : il faut **en plus** une contrainte `UNIQUE` sur la clé naturelle (sinon deux fois le même numéro de compte avec deux `id` différents).

**Clés naturelles** — un identifiant issu du métier (numéro de compte, code IBAN, code devise ISO).
- *Avantages :* signification immédiate, pas de jointure pour la lire.
- *Inconvénient :* peut changer (fusion d'agences, renumérotation), parfois long, parfois sensible (numéro de pièce d'identité : à ne **jamais** utiliser comme clé).
- *Bon compromis courant :* clé de substitution comme clé primaire + clé naturelle en `UNIQUE`. C'est exactement ce que fait `comptes` (`id` + `numero UNIQUE`).

### Exercice 9.3

1. Pour chaque table du script de la mini-banque, identifiez la clé de substitution et la clé naturelle éventuelle. Manque-t-il des contraintes `UNIQUE` ?
2. Relevez dans le script les éléments qui assurent l'intégrité de domaine, d'entité et référentielle.
3. Proposez des noms pour les contraintes existantes selon la convention `pk_`, `fk_`, `uq_`, `chk_`.
4. Pour la table `devises` d'une banque, choisiriez-vous une clé naturelle ou de substitution ? Même question pour `clients`. Justifiez.
5. Appliquez ces règles à votre modèle Kanbanda (leçon 9.1) et envoyez la version corrigée.

- [ ] Acquis

---

[← Module 8 — Manipulation des données (DML)](08-manipulation-des-donnees.md) · [Sommaire](00-introduction.md) · [Module 10 — Transactions et concurrence →](10-transactions-et-concurrence.md)
