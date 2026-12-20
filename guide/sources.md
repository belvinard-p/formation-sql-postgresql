[← Module 14 — Workflow de développement SQL](14-workflow-developpement.md) · [Sommaire](00-introduction.md)

---

# Sources et vérifications

Le guide a été rédigé puis vérifié le 20 décembre 2026. Le script de la mini-banque et tous les exemples SQL complets ont été exécutés sur **PostgreSQL 16**. Les comportements suivants ont aussi été testés directement : absence d'index automatique sur une colonne de clé étrangère, plusieurs NULL acceptés par une contrainte `UNIQUE`, `ROUND(2.5)` = 3, `2 ^ 3 ^ 2` = 64, imprécision des flottants.

**Documentation officielle PostgreSQL**
- Niveaux d'isolation, lectures sales et fantômes, SQLSTATE 40001 : [Transaction Isolation](https://www.postgresql.org/docs/16/transaction-iso.html)
- CTE, intégration (MATERIALIZED / NOT MATERIALIZED), clause CYCLE : [WITH Queries](https://www.postgresql.org/docs/18/queries-with.html)
- Ordre des NULL dans un tri : [Sorting Rows](https://www.postgresql.org/docs/18/queries-order.html)
- Intégration des CTE (version 12) : [Release 12](https://www.postgresql.org/docs/12/release-12.html)
- Clauses SEARCH et CYCLE (version 14) : [Release 14](https://www.postgresql.org/docs/14/static/release-14.html)
- MERGE et UNIQUE NULLS NOT DISTINCT (version 15) : [Release 15](https://www.postgresql.org/docs/18/release-15.html)

**Sécurité**
- [OWASP Top 10:2025, introduction](https://owasp.org/Top10/2025/0x00_2025-Introduction/) et [A05:2025 Injection](https://owasp.org/Top10/2025/A05%5F2025-Injection/)
- [PortSwigger Web Security Academy](https://portswigger.net/web-security) (gratuite, confirmé sur [le blog PortSwigger](https://portswigger.net/blog/web-security-academy-your-questions-answered))

**Ressources d'entraînement et de performance**
- [PostgreSQL Exercises](https://pgexercises.com/) (site en ligne ; gratuité non précisée sur la page d'accueil)
- [Use The Index, Luke](https://use-the-index-luke.com/) : édition web gratuite de *SQL Performance Explained*
- [explain.dalibo.com](https://explain.dalibo.com/about) et [explain.depesz.com](https://www.depesz.com/tag/explaindepeszcom/) : visualisation des plans d'exécution

**Dialectes SQL et migrations**
- [Comparatif des dialectes SQL](https://civilian7.github.io/sql-tutorial/en/dialect-comparison/) (source secondaire ; le `TOP` de SQL Server et la concaténation Oracle ne sont pas couverts par cette page)
- [Flyway : migrations versionnées](https://documentation.red-gate.com/fd/versioned-migrations-273973333.html)

---

[← Module 14 — Workflow de développement SQL](14-workflow-developpement.md) · [Sommaire](00-introduction.md)
