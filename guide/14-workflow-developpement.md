[← Module 13 — Sécurité et fiabilité](13-securite-et-fiabilite.md) · [Sommaire](00-introduction.md) · [Sources et vérifications →](sources.md)

---

# Module 14 — Workflow de développement SQL

## Leçon 14.1 — Développer une requête

### Le problème

Une requête complexe écrite d'un seul jet est rarement juste, et quand elle est fausse, on ne sait pas où. Les développeurs SQL expérimentés suivent une méthode qui rend les erreurs **visibles tôt**.

### Les termes

**Décomposition du problème** — reformuler la question métier en sous-questions. « Le top 3 des clients par volume de virements validés du dernier trimestre, avec leur agence » = (1) virements validés du trimestre, (2) total par compte, (3) total par client, (4) classement, (5) ajout de l'agence.

**Construction incrémentale** — écrire et exécuter **étape par étape** (une CTE à la fois), en vérifiant chaque résultat intermédiaire avant d'ajouter la suite.

**Validation du résultat** — contrôles systématiques :
- le nombre de lignes est-il plausible ? (une jointure a-t-elle multiplié les lignes ?)
- les totaux se recoupent-ils ? (la somme par client = la somme globale ?)
- un cas connu, vérifié à la main, donne-t-il le bon résultat ?

**Tests des cas limites** — client sans compte, compte sans virement, valeurs NULL, ex æquo, montant nul, période vide, devise différente.

**Mise en forme lisible** — un mot-clé majeur par ligne, indentation, alias explicites, virgules cohérentes.
```sql
SELECT c.nom,
       c.prenom,
       SUM(v.montant) AS total_emis
FROM clients AS c
JOIN comptes AS co ON co.client_id = c.id
JOIN virements AS v ON v.compte_source_id = co.id
WHERE v.statut = 'VALIDE'
GROUP BY c.id, c.nom, c.prenom
ORDER BY total_emis DESC;
```

**Documentation des requêtes** — un commentaire qui dit **pourquoi** (la règle métier, la source de la demande), pas ce que le code fait déjà.
```sql
-- Encours épargne par agence pour le comité ALM mensuel.
-- Exclut les comptes inactifs (règle de gestion RG-12).
```

### Exercice 14.1

Question métier : « Pour chaque agence, le client qui a émis le plus gros volume de virements validés en 2025, avec ce volume et la part qu'il représente dans le volume total de l'agence. »

1. Décomposez la question en étapes écrites.
2. Construisez la requête étape par étape (CTE), en envoyant le résultat intermédiaire de chaque étape.
3. Listez au moins 4 contrôles de validation et appliquez-les.
4. Listez les cas limites (agence sans virement, ex æquo…) et dites comment votre requête les traite.
5. Mettez en forme et documentez la version finale.

- [ ] Acquis

---

## Leçon 14.2 — Tester une base de données

### Le problème

Le code Java a ses tests unitaires ; le SQL, souvent, aucun. Pourtant, une requête de reporting fausse, une contrainte oubliée ou une migration qui casse les données ont des conséquences directes. Tester le SQL, c'est appliquer la même rigueur.

### Les termes

**Jeux de données de test** (fixtures) — des données connues, minimales et **représentatives des cas limites**, chargées avant chaque test. Notre script de la mini-banque en est un exemple (avec ses NULL, doublons de nom, compte inactif…).

**Tests transactionnels** — chaque test s'exécute dans une transaction **annulée** à la fin : la base revient toujours à son état initial, et les tests ne dépendent pas les uns des autres. (Spring : `@Transactional` sur une classe de test.)

**Tests de contraintes** — vérifier que la base **refuse** ce qu'elle doit refuser (montant négatif, client inexistant…). Votre exercice 7.2 en est la version manuelle.

**Tests de non-régression** — figer le résultat attendu d'une requête importante et vérifier qu'il ne change pas après une modification (de la requête, du schéma, de la version du moteur).

**Tests de performance** — exécuter les requêtes critiques sur un **volume réaliste** et vérifier qu'elles restent sous un seuil (par exemple < 200 ms).

**Contrôles de qualité des données** — des requêtes qui détectent les anomalies dans les données **réelles** : doublons, orphelins, valeurs hors plage, incohérences (solde ≠ somme des mouvements). Elles tournent régulièrement et alertent.

Outils à connaître : **Testcontainers** (vrai PostgreSQL dans Docker pour les tests Java), **pgTAP** (tests unitaires écrits en SQL).

### Exercice 14.2

1. Écrivez 5 requêtes de contrôle qualité sur la mini-banque (ex. : clients sans email, comptes à solde négatif, virements entre comptes de devises différentes, virements « EN_ATTENTE » depuis plus de 7 jours). Chacune doit renvoyer **zéro ligne** quand tout va bien.
2. Écrivez un script de tests de contraintes : chaque test tente une insertion invalide dans un bloc `DO $$ … EXCEPTION … $$` et affiche « OK » si elle est refusée.
3. Dans un projet Spring Boot personnel, mettez en place un test avec Testcontainers qui charge le script de la mini-banque et vérifie le résultat de votre requête de l'exercice 14.1.
4. Ajoutez au script un cas limite qui ferait échouer une requête naïve, et vérifiez que la vôtre y résiste.

- [ ] Acquis

---

## Leçon 14.3 — Versionnement et portabilité

### Le problème

Le schéma de la base évolue avec l'application, sur plusieurs environnements (développement, test, production) et par plusieurs développeurs. Sans méthode, on finit avec trois bases différentes et personne ne sait laquelle est « la bonne ».

### Les termes

**Migrations de schéma** — chaque modification du schéma est un **script numéroté**, appliqué dans l'ordre, une seule fois par environnement. Outils de référence dans l'écosystème Java : **Flyway** (scripts SQL `V1__creation.sql`, `V2__ajout_telephone.sql`) et **Liquibase**. La base garde une table d'historique des migrations appliquées.

**Gestion de versions** — les scripts de migration vivent dans **Git**, avec le code de l'application. Une migration déjà appliquée en production **ne se modifie jamais** : on en écrit une nouvelle.

**Différences entre dialectes SQL** — la norme SQL existe, mais chaque moteur a ses variantes :

| Besoin | PostgreSQL | MySQL | SQL Server | Oracle |
|---|---|---|---|---|
| Limiter | `LIMIT 10` | `LIMIT 10` | `TOP 10` / `OFFSET…FETCH NEXT` | `FETCH FIRST 10 ROWS ONLY` (12c+) |
| Auto-incrément | `IDENTITY` / `SERIAL` | `AUTO_INCREMENT` | `IDENTITY(1,1)` | `IDENTITY` (12c+) / séquence |
| Concaténer | `\|\|` | `CONCAT()` | `+` / `CONCAT()` | `\|\|` |
| Upsert | `ON CONFLICT` (9.5+) / `MERGE` (15+) | `ON DUPLICATE KEY UPDATE` | `MERGE` | `MERGE` |

Ce tableau résume l'essentiel ; vérifiez toujours la documentation de la version précise de votre moteur.

**Tests de compatibilité** — si une application doit tourner sur plusieurs moteurs, chaque migration et chaque requête est testée sur **chacun**.

**Stratégies de déploiement** — appliquer les migrations automatiquement au démarrage ou dans la chaîne CI/CD ; privilégier les migrations **rétrocompatibles** (« expand / contract » : ajouter d'abord, basculer le code, supprimer ensuite) pour déployer sans interruption.

**Revue des changements** — toute migration est relue par un pair, comme le code : verrous, durée, réversibilité, impact sur les données existantes.

### Exercice 14.3

Dans un projet Spring Boot personnel (Kanbanda par exemple) :

1. Ajoutez Flyway et transformez votre modèle (leçon 9.3) en une première migration `V1__schema_initial.sql`.
2. Ajoutez une deuxième migration qui ajoute une colonne obligatoire à une table **qui contient déjà des données**, de façon rétrocompatible.
3. Essayez de modifier `V1` après l'avoir appliquée. Que fait Flyway ? Pourquoi est-ce une protection ?
4. Réécrivez trois requêtes de ce guide (une avec `LIMIT`, une avec `ON CONFLICT`, une avec `||`) pour SQL Server.
5. Rédigez la checklist de revue que vous appliqueriez à une migration avant la production.

- [ ] Acquis

---

# Et après ?

Une fois ces 14 modules acquis, vous avez le niveau attendu d'un développeur backend ou data engineer confirmé sur SQL. Pour le consolider :

- **Pratique régulière :** exercices en ligne (pgexercises.com, LeetCode « Database », HackerRank SQL).
- **Projet de synthèse :** reprenez Kanbanda ou un projet personnel et appliquez tout le cycle : modélisation, migrations, requêtes, index, tests, sécurité.
- **Lecture de référence :** la documentation officielle de PostgreSQL, très bien écrite, et *SQL Performance Explained* de Markus Winand (version gratuite en ligne : use-the-index-luke.com).
- **Cybersécurité :** le module 13 est votre passerelle. Poursuivez avec les labs PortSwigger sur l'injection SQL et l'OWASP Top 10.


Les sources utilisées pour vérifier ce guide sont listées dans [Sources et vérifications](sources.md).

*Bonne formation !*

---

[← Module 13 — Sécurité et fiabilité](13-securite-et-fiabilite.md) · [Sommaire](00-introduction.md) · [Sources et vérifications →](sources.md)
