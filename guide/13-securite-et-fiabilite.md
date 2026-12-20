[← Module 12 — SQL avancé](12-sql-avance.md) · [Sommaire](00-introduction.md) · [Module 14 — Workflow de développement SQL →](14-workflow-developpement.md)

---

# Module 13 — Sécurité et fiabilité

## Leçon 13.1 — Le contrôle d'accès

### Le problème

Une application, un analyste, un auditeur et un administrateur n'ont pas les mêmes besoins. Si tout le monde se connecte avec le même compte administrateur, une seule fuite ou une seule erreur expose **toute** la base. Le contrôle d'accès limite les dégâts possibles.

### Les termes

**Utilisateurs et rôles** — en PostgreSQL, tout est « rôle » : un rôle qui peut se connecter est un utilisateur ; un rôle sans connexion sert de **groupe** de droits.
```sql
CREATE ROLE lecture_banque NOLOGIN;
CREATE ROLE analyste LOGIN PASSWORD '...';
GRANT lecture_banque TO analyste;
```

**GRANT** — accorder un droit.
```sql
GRANT USAGE ON SCHEMA banque TO lecture_banque;
GRANT SELECT ON ALL TABLES IN SCHEMA banque TO lecture_banque;
GRANT SELECT (id, nom, prenom, ville) ON banque.clients TO role_marketing;  -- droits par colonne
```

**REVOKE** — retirer un droit.
```sql
REVOKE SELECT ON banque.employes FROM lecture_banque;
```

**Permissions de schéma** — `USAGE` (voir les objets du schéma), `CREATE` (y créer des objets). Sans `USAGE` sur le schéma, les droits sur les tables ne servent à rien.

**Sécurité au niveau des lignes** (Row-Level Security, RLS) — des politiques qui filtrent **automatiquement** les lignes visibles selon l'utilisateur.
```sql
ALTER TABLE banque.clients ENABLE ROW LEVEL SECURITY;
CREATE POLICY clients_par_agence ON banque.clients
    USING (agence_id = current_setting('app.agence_id')::INT);
```
*Problème résolu :* un conseiller de l'agence Plateau ne voit **que** les clients de son agence, même si l'application oublie un filtre. (Les propriétaires de table et superutilisateurs ne sont pas soumis aux politiques par défaut.)

**Moindre privilège** — chaque compte n'a **que** les droits nécessaires à sa fonction. Concrètement :
- l'application ne se connecte jamais en superutilisateur ;
- un compte pour l'application (DML), un pour les migrations (DDL), des comptes en lecture pour l'analyse ;
- les droits sont donnés à des **rôles**, et les utilisateurs reçoivent des rôles.

### Exercice 13.1

Dans votre environnement local :

1. Créez trois rôles : `app_banque` (lecture/écriture sur les tables, sans DDL), `analyste` (lecture seule, sauf la table `employes`), `auditeur` (lecture seule sur tout).
2. Connectez-vous avec chacun (`SET ROLE …;` pour simuler) et vérifiez ce qu'il peut et ne peut pas faire. Notez les messages d'erreur.
3. Donnez au rôle `marketing` l'accès aux colonnes `nom`, `prenom`, `ville` de `clients`, mais pas à `email` ni à `date_naissance`. Testez `SELECT *`.
4. Mettez en place une politique RLS pour que le rôle `conseiller_plateau` ne voie que les clients de l'agence 1. Testez.
5. Expliquez pourquoi une application Spring Boot ne doit jamais se connecter avec le compte `postgres`.

- [ ] Acquis

---

## Leçon 13.2 — Interroger en toute sécurité

### Le problème

L'**injection SQL** est connue depuis plus de 25 ans et figure toujours dans l'OWASP Top 10 : dans l'édition 2025, la catégorie **A05:2025 Injection**, qui couvre aussi le cross-site scripting, la classe au 5e rang (elle était 3e en 2021). OWASP la décrit comme rare mais à fort impact. Elle se produit quand une donnée fournie par l'utilisateur est **collée** dans le texte d'une requête : l'utilisateur peut alors réécrire la requête. Cette leçon fait le lien direct avec votre objectif de cybersécurité.

### Comment fonctionne une injection

Code vulnérable (Java) :
```java
String sql = "SELECT * FROM clients WHERE email = '" + emailSaisi + "'";
```
Si l'utilisateur saisit `' OR '1'='1`, la requête devient :
```sql
SELECT * FROM clients WHERE email = '' OR '1'='1'
```
… et renvoie **tous** les clients. Avec d'autres saisies, l'attaquant peut lire d'autres tables (`UNION SELECT`), modifier ou supprimer des données.

### Les termes

**Requêtes paramétrées** — la requête et les données voyagent **séparément** ; la base ne peut pas confondre une donnée avec du code.
```java
PreparedStatement ps = conn.prepareStatement("SELECT * FROM clients WHERE email = ?");
ps.setString(1, emailSaisi);
```
Avec Spring Data JPA : `@Query("SELECT c FROM Client c WHERE c.email = :email")` avec `@Param` est paramétré. En revanche, une requête native construite par **concaténation** reste vulnérable, même dans Spring.

**Requêtes préparées** (prepared statements) — la requête est analysée une fois puis exécutée avec différents paramètres. Double bénéfice : sécurité et performance.
```sql
PREPARE solde_compte(TEXT) AS SELECT solde FROM comptes WHERE numero = $1;
EXECUTE solde_compte('CI-0001');
```

**Validation des entrées** — vérifier le format attendu (longueur, caractères, plage) **en plus** du paramétrage, jamais à sa place. Préférer les listes d'autorisation (« seulement ces valeurs ») aux listes d'interdiction (« pas d'apostrophe »).

**Risques du SQL dynamique** — certaines parties ne peuvent **pas** être paramétrées : noms de tables ou de colonnes, sens d'un tri (`ORDER BY` choisi par l'utilisateur). Il faut alors une **liste blanche** :
```java
String colonne = Set.of("nom", "ville", "date_creation").contains(tri) ? tri : "nom";
```
En PL/pgSQL : `format('… %I …', nom_colonne)` (`%I` échappe un identifiant, `%L` un littéral).

**Gestion des données sensibles**
- ne sélectionner que les colonnes nécessaires (pas de `SELECT *` vers une API publique) ;
- masquer à l'affichage (`'**** ' || RIGHT(numero, 4)`) ;
- chiffrer les données très sensibles, **hacher** les mots de passe (bcrypt, argon2 : jamais en clair, jamais en MD5) ;
- ne jamais écrire de données sensibles dans les journaux applicatifs.

**Journalisation d'audit** — tracer qui a fait quoi, quand, sur quelles données (table d'audit alimentée par trigger, extension `pgaudit`). Indispensable en banque pour le contrôle interne et les enquêtes après incident.

### Exercice 13.2

1. Sur un **projet personnel de test** (jamais sur un système réel), écrivez en Java une méthode volontairement vulnérable de recherche de client par email, démontrez l'injection `' OR '1'='1`, puis corrigez-la avec un `PreparedStatement`.
2. Quelle saisie permettrait de lire la table `employes` via la méthode vulnérable (pensez à `UNION`) ? Expliquez pourquoi ça fonctionne.
3. Un écran permet de trier la liste des clients par une colonne choisie par l'utilisateur. Écrivez la version sûre.
4. Créez une table `audit_comptes` et un trigger qui y enregistre chaque modification de solde (ancien solde, nouveau solde, utilisateur, date). Testez.
5. Faites les leçons « SQL injection » de PortSwigger Web Security Academy (gratuites) et résumez ce que vous avez appris.

- [ ] Acquis

---

## Leçon 13.3 — Pratiques de fiabilité

### Le problème

Les données d'une banque doivent survivre aux bugs, aux mauvaises manipulations, aux pannes matérielles et aux déploiements ratés. La fiabilité ne vient pas d'un outil unique, mais de pratiques appliquées systématiquement.

### Les termes

**Validation par contraintes** — confier à la base ce qu'elle sait garantir (types, `NOT NULL`, `CHECK`, `UNIQUE`, clés étrangères). Le code applicatif peut changer, être contourné ou contenir un bug ; la contrainte, elle, s'applique toujours.

**Scripts idempotents** — un script qu'on peut exécuter **plusieurs fois** avec le même résultat, sans erreur.
```sql
CREATE TABLE IF NOT EXISTS exercices.parametres (cle TEXT PRIMARY KEY, valeur TEXT NOT NULL);
INSERT INTO exercices.parametres VALUES ('taux_epargne', '0.035')
ON CONFLICT (cle) DO UPDATE SET valeur = EXCLUDED.valeur;
```
*Problème résolu :* un déploiement interrompu à mi-chemin peut être relancé sans tout casser.

**Planification des migrations** — toute modification de schéma en production est préparée : script testé sur une copie, estimation de la durée et des verrous, plan de retour arrière, fenêtre de déploiement.

**Vérification des sauvegardes** — une sauvegarde qui n'a jamais été restaurée **n'est pas une sauvegarde**. On teste régulièrement la restauration (`pg_dump` / `pg_restore`, sauvegardes physiques, restauration à un instant donné).

**Gestion des erreurs** — dans le code applicatif : attraper les erreurs SQL, annuler la transaction, distinguer les erreurs **rejouables** (interblocage, échec de sérialisation) des erreurs **définitives** (violation de contrainte), et rejouer les premières avec une limite.

**Tests de restauration** — chronométrer une restauration complète : c'est votre **RTO** réel (*Recovery Time Objective*, le temps maximal d'indisponibilité acceptable). Et mesurer la quantité de données perdue : votre **RPO** (*Recovery Point Objective*).

### Exercice 13.3

1. Écrivez un script idempotent qui crée la table `beneficiaires` (leçon 7.1), ses contraintes et un index. Exécutez-le trois fois de suite sans erreur.
2. Sauvegardez le schéma `banque` avec `pg_dump`, supprimez-le, restaurez-le, et vérifiez le nombre de lignes de chaque table. Combien de temps cela a-t-il pris ?
3. Rédigez un plan de migration pour ajouter une colonne obligatoire `segment` à `clients` en production (étapes, vérifications, retour arrière).
4. En Java/Spring, comment gérer une erreur de sérialisation (`SQLSTATE 40001`) sur un virement ? Écrivez le pseudo-code.

- [ ] Acquis

---

[← Module 12 — SQL avancé](12-sql-avance.md) · [Sommaire](00-introduction.md) · [Module 14 — Workflow de développement SQL →](14-workflow-developpement.md)
