# Guide de formation SQL — de zéro à opérationnel

*Formation pas à pas suivant le roadmap SQL de roadmap.sh — PostgreSQL — fil rouge : une mini-banque*

---

## Comment utiliser ce guide

**Objectif : la compétence, pas la fin du guide.** Chaque leçon suit le même canevas :

1. **Le problème** — la situation concrète qui rend la notion nécessaire.
2. **Les termes** — pour chacun : ce que c'est, le problème qu'il résout, un exemple.
3. **Les pièges** — les erreurs que font même les développeurs expérimentés.
4. **Exercice** — à faire vraiment, sur votre base, avant de passer à la suite.
5. **Acquis** — une case à cocher uniquement après correction.

**Règles du jeu :**

- Les corrigés ne sont **pas** dans ce guide. Envoyez vos réponses (requêtes + résultats + raisonnement) pour correction.
- Tapez les exemples vous-même au lieu de les copier : la mémoire vient des doigts.
- Avant d'exécuter une requête, **prédisez le résultat**. Si la base vous surprend, c'est là que vous apprenez.
- Ne passez à la leçon suivante que lorsque l'exercice est corrigé et compris.

**Rythme conseillé :** une leçon tous les 2 à 3 jours, soit environ 4 mois pour les 42 leçons.

**Suivi de progression**

| Module | Leçons | Acquis |
|---|---|---|
| [1. Fondations](01-fondations.md) | 1.1 – 1.3 | ☐ |
| [2. Bases des requêtes](02-bases-des-requetes.md) | 2.1 – 2.3 | ☐ |
| [3. Expressions et fonctions](03-expressions-et-fonctions.md) | 3.1 – 3.3 | ☐ |
| [4. Agrégation](04-agregation.md) | 4.1 – 4.3 | ☐ |
| [5. Jointures et opérations ensemblistes](05-jointures-et-ensembles.md) | 5.1 – 5.3 | ☐ |
| [6. Sous-requêtes et CTE](06-sous-requetes-et-cte.md) | 6.1 – 6.3 | ☐ |
| [7. Définition des données (DDL)](07-definition-des-donnees.md) | 7.1 – 7.3 | ☐ |
| [8. Manipulation des données (DML)](08-manipulation-des-donnees.md) | 8.1 – 8.3 | ☐ |
| [9. Modélisation des données](09-modelisation.md) | 9.1 – 9.3 | ☐ |
| [10. Transactions et concurrence](10-transactions-et-concurrence.md) | 10.1 – 10.3 | ☐ |
| [11. Index et performance](11-index-et-performance.md) | 11.1 – 11.3 | ☐ |
| [12. SQL avancé](12-sql-avance.md) | 12.1 – 12.3 | ☐ |
| [13. Sécurité et fiabilité](13-securite-et-fiabilite.md) | 13.1 – 13.3 | ☐ |
| [14. Workflow de développement SQL](14-workflow-developpement.md) | 14.1 – 14.3 | ☐ |

Les sources qui ont servi à vérifier le guide sont dans [Sources et vérifications](sources.md).

---

## Préparer l'environnement

**Option recommandée :** installer PostgreSQL (version 15 ou plus récente) et un client (`psql`, DBeaver ou pgAdmin).
**Option rapide :** un bac à sable PostgreSQL en ligne (cherchez « PostgreSQL online playground »). Limite : les données disparaissent à la fermeture, donc gardez le script ci-dessous à portée de main.

### Script de la mini-banque

Le script qui crée les tables et les données utilisées dans **tous** les exemples et exercices se trouve dans [`sql/01_mini_banque.sql`](../sql/01_mini_banque.sql). Exécutez-le une fois :

```
psql "<chaîne de connexion>" -f sql/01_mini_banque.sql
```

Vous pouvez aussi ouvrir le fichier et coller son contenu dans l'éditeur SQL de votre outil (pgAdmin, DBeaver, éditeur SQL de Neon…). Ne cherchez pas à tout comprendre maintenant : chaque instruction sera expliquée au fil des modules (vous le relirez avec un œil neuf au module 7).

Le script est rejouable, mais il **efface et recrée** le schéma `banque` à chaque exécution.

**Vérification :** `SELECT COUNT(*) FROM clients;` doit renvoyer **8**. Si vous ouvrez une nouvelle session, relancez `SET search_path TO banque;` pour retrouver les tables.

**Remarques volontaires dans les données** (vous les rencontrerez) : deux clients s'appellent « Kouassi Koffi », un client n'a pas d'email, un autre pas de ville, une cliente pas de date de naissance, un virement n'a pas de libellé, un compte est en EUR, un compte est inactif, une agence n'a encore aucun client.

---

[Module 1 — Fondations →](01-fondations.md)
