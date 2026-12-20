[← Module 9 — Modélisation des données](09-modelisation.md) · [Sommaire](00-introduction.md) · [Module 11 — Index et performance →](11-index-et-performance.md)

---

# Module 10 — Transactions et concurrence

## Leçon 10.1 — Les bases des transactions

### Le problème

Un virement = **deux** écritures : débiter A, créditer B. Si le serveur tombe entre les deux, l'argent a disparu. Et pendant ce temps, mille autres opérations s'exécutent en parallèle. Les transactions garantissent que la base reste juste **malgré les pannes et la concurrence**.

### Les propriétés ACID

- **Atomicité** — tout ou rien : les deux écritures, ou aucune.
- **Cohérence** — la transaction fait passer la base d'un état valide à un autre état valide (les contraintes sont respectées).
- **Isolation** — les transactions concurrentes ne se voient pas dans un état intermédiaire (leçon 10.2).
- **Durabilité** — une fois validée, la transaction survit à une panne (elle est écrite dans le journal sur disque).

### Les termes

**BEGIN** (ou `START TRANSACTION`) — ouvre une transaction.
**COMMIT** — valide : les modifications deviennent définitives et visibles des autres.
**ROLLBACK** — annule tout depuis le `BEGIN`.

```sql
BEGIN;
UPDATE comptes SET solde = solde - 50000 WHERE id = 1;
UPDATE comptes SET solde = solde + 50000 WHERE id = 3;
INSERT INTO virements (compte_source_id, compte_dest_id, montant, date_virement, statut, libelle)
VALUES (1, 3, 50000, NOW(), 'VALIDE', 'Loyer avril');
COMMIT;
```

**Points de sauvegarde** (`SAVEPOINT`) — un repère à l'intérieur d'une transaction, pour n'annuler qu'une partie.
```sql
BEGIN;
UPDATE comptes SET solde = solde - 1000 WHERE id = 1;
SAVEPOINT avant_frais;
UPDATE comptes SET solde = solde - 999999999 WHERE id = 1;  -- erreur de saisie
ROLLBACK TO SAVEPOINT avant_frais;
COMMIT;  -- seule la première mise à jour est validée
```

**Comportement autocommit** — par défaut, la plupart des clients (psql, JDBC…) valident **chaque instruction** automatiquement. Une transaction n'existe que si vous l'ouvrez. En Java/Spring, `@Transactional` ouvre et ferme la transaction pour vous.

**Frontières de transaction** — où commence et où finit une transaction. Règles :
- y mettre **tout** ce qui doit réussir ensemble ;
- **rien** de lent (appel à un service externe, envoi d'email) : une transaction ouverte longtemps bloque les autres ;
- en PostgreSQL, après une erreur dans une transaction, toutes les instructions suivantes sont refusées jusqu'au `ROLLBACK` (« current transaction is aborted »).

### Exercice 10.1

1. Écrivez la transaction complète d'un virement de 75 000 du compte `CI-0009` vers `CI-0004` (débit, crédit, enregistrement). Exécutez-la avec `ROLLBACK` à la fin, puis vérifiez que rien n'a changé.
2. Dans une transaction, provoquez volontairement une erreur au milieu (par exemple un montant négatif). Que se passe-t-il pour l'instruction suivante ? Pour le `COMMIT` ?
3. Utilisez un `SAVEPOINT` pour enregistrer trois virements dont le deuxième échoue, en validant le premier et le troisième.
4. Pourquoi ne faut-il pas appeler l'API d'un partenaire (qui met parfois 30 secondes à répondre) à l'intérieur d'une transaction de virement ? Que proposeriez-vous ?

- [ ] Acquis

---

## Leçon 10.2 — L'isolation

### Le problème

Deux conseillers consultent et modifient le même compte au même moment. Que voit chacun ? Isoler parfaitement chaque transaction coûterait très cher en performance. Les bases proposent donc des **niveaux d'isolation**, qui échangent de la performance contre des garanties.

### Les anomalies d'isolation

- **Lecture sale** (dirty read) — lire une modification **non encore validée** par une autre transaction (qui sera peut-être annulée).
- **Lecture non répétable** (non-repeatable read) — relire la même ligne dans la même transaction et obtenir une **autre valeur**, car quelqu'un l'a modifiée et validée entre-temps.
- **Lecture fantôme** (phantom read) — relancer la même requête et obtenir **de nouvelles lignes** insérées entre-temps.
- **Anomalie de sérialisation** (write skew) — deux transactions lisent les mêmes données, prennent chacune une décision valide, et ensemble produisent un état **invalide**. Exemple : règle « le total des deux comptes d'un client doit rester positif » ; deux retraits simultanés, chacun vérifie la règle avec l'ancien total, les deux passent.

### Les niveaux

| Niveau | Lecture sale | Non répétable | Fantôme | Sérialisation |
|---|---|---|---|---|
| **Read uncommitted** | possible* | possible | possible | possible |
| **Read committed** (défaut PostgreSQL) | non | possible | possible | possible |
| **Repeatable read** | non | non | non** | possible |
| **Serializable** | non | non | non | non |

\* PostgreSQL traite `READ UNCOMMITTED` comme `READ COMMITTED` : il n'autorise jamais les lectures sales.
\*\* En PostgreSQL, `REPEATABLE READ` empêche aussi les fantômes (la norme ne l'exige pas).

**Isolation par instantané** (snapshot isolation) — la technique de PostgreSQL (MVCC, *Multi-Version Concurrency Control*) : chaque transaction voit une **photo** cohérente de la base. Les lecteurs ne bloquent pas les écrivains, et inversement. `REPEATABLE READ` en PostgreSQL = snapshot isolation.

```sql
BEGIN ISOLATION LEVEL SERIALIZABLE;
-- ...
COMMIT;  -- peut échouer avec "could not serialize access" : il faut alors rejouer la transaction
```

### Exercice 10.2

Ouvrez **deux sessions** (deux fenêtres psql ou deux onglets) A et B :

1. *Lecture non répétable :* A : `BEGIN;` puis lit le solde du compte 1. B : modifie ce solde (sans transaction explicite). A : relit. Que voit A ? Recommencez avec `BEGIN ISOLATION LEVEL REPEATABLE READ;` dans A.
2. *Fantôme :* même expérience avec `SELECT COUNT(*) FROM virements;` dans A et un `INSERT` dans B.
3. *Write skew :* imaginez la règle « la somme des soldes de CI-0001 et CI-0002 doit rester ≥ 0 ». Écrivez deux transactions qui la violent ensemble en `REPEATABLE READ`. Que se passe-t-il en `SERIALIZABLE` ?
4. Quel niveau d'isolation choisiriez-vous pour : un rapport de fin de journée, un virement, un tableau de bord rafraîchi toutes les 10 secondes ? Justifiez.

- [ ] Acquis

---

## Leçon 10.3 — Les verrous

### Le problème

Quand deux transactions veulent **modifier** la même donnée, l'une doit attendre l'autre. Les verrous organisent cette attente. Mal compris, ils provoquent des blocages, des lenteurs et des interblocages en production.

### Les termes

**Verrou partagé** (shared lock) — plusieurs transactions peuvent le détenir en même temps ; il empêche la **modification** mais pas la lecture. `SELECT … FOR SHARE`.

**Verrou exclusif** (exclusive lock) — une seule transaction à la fois ; les autres qui veulent modifier (ou verrouiller) **attendent**. Posé automatiquement par `UPDATE` et `DELETE` sur les lignes touchées, ou explicitement par `SELECT … FOR UPDATE`.

```sql
-- Pattern classique du virement sûr : verrouiller avant de vérifier le solde
BEGIN;
SELECT solde FROM comptes WHERE id = 1 FOR UPDATE;
-- vérifier en application que solde >= montant
UPDATE comptes SET solde = solde - 50000 WHERE id = 1;
UPDATE comptes SET solde = solde + 50000 WHERE id = 3;
COMMIT;
```
Sans `FOR UPDATE`, deux retraits simultanés peuvent tous deux lire le même solde et le rendre négatif.

**Verrous de ligne** (row-level) — ne bloquent que les lignes concernées. C'est ce que fait PostgreSQL pour le DML : deux virements sur des comptes différents ne s'attendent pas.

**Verrous de table** (table-level) — bloquent toute la table. Posés par certaines opérations DDL (`ALTER TABLE`, `TRUNCATE`, `DROP`) ou explicitement (`LOCK TABLE`). Un `ALTER TABLE` en pleine journée peut bloquer toute l'application.

**Interblocage** (deadlock) — A détient le compte 1 et attend le compte 3 ; B détient le compte 3 et attend le compte 1. Personne ne peut avancer. PostgreSQL le **détecte** et annule l'une des deux transactions avec une erreur.
- *Prévention :* toujours verrouiller les ressources dans le **même ordre** (par exemple par `id` croissant, quel que soit le sens du virement).

**Délais d'attente** (lock timeouts) — limiter le temps d'attente d'un verrou pour échouer vite au lieu de bloquer indéfiniment.
```sql
SET lock_timeout = '3s';
```
Et `NOWAIT` / `SKIP LOCKED` : ne pas attendre du tout, ou sauter les lignes déjà verrouillées (idéal pour des files de traitements).

### Exercice 10.3

Avec deux sessions A et B :

1. A : `BEGIN; UPDATE comptes SET solde = solde - 1 WHERE id = 1;` (sans valider). B : essaie de modifier la même ligne. Que se passe-t-il ? Et si B modifie le compte 2 ?
2. Provoquez un interblocage (A verrouille 1 puis 3, B verrouille 3 puis 1). Lisez le message d'erreur. Laquelle des deux transactions a été annulée ?
3. Réécrivez la transaction de virement pour qu'elle **ne puisse pas** provoquer d'interblocage, quel que soit le sens du virement.
4. Dans B, utilisez `SET lock_timeout = '2s';` avant d'attendre le verrou de A. Que se passe-t-il ?
5. Expliquez à un collègue, en 5 lignes, pourquoi « vérifier le solde puis débiter » sans `FOR UPDATE` est un bug, même si tous les tests passent.

- [ ] Acquis

---

[← Module 9 — Modélisation des données](09-modelisation.md) · [Sommaire](00-introduction.md) · [Module 11 — Index et performance →](11-index-et-performance.md)
