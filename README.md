# Formation SQL pas à pas — PostgreSQL

Un guide gratuit en français pour **acquérir de vraies compétences SQL**,
pas seulement finir un cours. Chaque notion est expliquée par le problème
qu'elle résout, ses pièges, puis mise en pratique.

## Ce que vous trouverez

- 14 modules, 42 leçons : des fondations (tables, NULL, jointures)
  jusqu'aux transactions, index, fonctions de fenêtrage, sécurité
  (injection SQL) et workflow (tests, migrations Flyway)
- Un fil rouge : une **mini-banque** (agences, clients, comptes, virements,
  employés), avec un script PostgreSQL prêt à exécuter
- Un exercice par leçon, sans corrigé à côté, pour vous obliger à chercher

## Démarrer

1. Installez PostgreSQL 15 ou plus récent, ou créez une base gratuite en ligne
   (Neon, Supabase…). Sur Neon, utilisez la chaîne de connexion **directe**
   (sans `-pooler`).
2. Créez la base d'exercice :
   ```
   psql "<chaîne de connexion>" -f sql/01_mini_banque.sql
   ```
3. Ouvrez [`guide/00-introduction.md`](guide/00-introduction.md) et commencez
   par la leçon 1.1.

## Sommaire

| # | Module |
|---|---|
| 0 | [Introduction et mode d'emploi](guide/00-introduction.md) |
| 1 | [Fondations](guide/01-fondations.md) |
| 2 | [Bases des requêtes](guide/02-bases-des-requetes.md) |
| 3 | [Expressions et fonctions](guide/03-expressions-et-fonctions.md) |
| 4 | [Agrégation](guide/04-agregation.md) |
| 5 | [Jointures et opérations ensemblistes](guide/05-jointures-et-ensembles.md) |
| 6 | [Sous-requêtes et CTE](guide/06-sous-requetes-et-cte.md) |
| 7 | [Définition des données (DDL)](guide/07-definition-des-donnees.md) |
| 8 | [Manipulation des données (DML)](guide/08-manipulation-des-donnees.md) |
| 9 | [Modélisation des données](guide/09-modelisation.md) |
| 10 | [Transactions et concurrence](guide/10-transactions-et-concurrence.md) |
| 11 | [Index et performance](guide/11-index-et-performance.md) |
| 12 | [SQL avancé](guide/12-sql-avance.md) |
| 13 | [Sécurité et fiabilité](guide/13-securite-et-fiabilite.md) |
| 14 | [Workflow de développement SQL](guide/14-workflow-developpement.md) |
| — | [Sources et vérifications](guide/sources.md) |

## Organisation du dépôt

```
guide/       les 14 modules, l'introduction et les sources
sql/         01_mini_banque.sql   : base d'exercice (schéma + données)
             02_table_test_1M.sql : table d'un million de lignes (module 11)
solutions/   les solutions de l'auteur, leçon par leçon
```

## Progression de l'auteur

Je suis moi-même cette formation. Mes solutions sont publiées au fur et à
mesure dans `solutions/` (essayez avant de regarder).

## Crédits

- Structure inspirée du roadmap SQL de [roadmap.sh](https://roadmap.sh)
- Rédigé avec l'assistance d'une IA, puis vérifié contre la documentation
  officielle de PostgreSQL et testé sur PostgreSQL 16
  (détails dans [Sources et vérifications](guide/sources.md))

## Licence

- **Texte du guide** : [CC BY 4.0](LICENSE-DOCS) — vous pouvez le réutiliser
  et l'adapter en citant l'auteur.
- **Code** (fichiers des dossiers `sql/` et `solutions/`, et exemples SQL contenus
  dans le guide) : [MIT](LICENSE).

**Auteur :** Belvinard Pouadjeu — Développeur Java / Spring Boot
[Portfolio](https://belvinard-resume.netlify.app/)
