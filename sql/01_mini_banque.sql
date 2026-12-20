-- =====================================================================
-- Formation SQL pas à pas — PostgreSQL
-- Fichier : 01_mini_banque.sql
-- Rôle    : crée le schéma "banque" (agences, clients, comptes,
--           virements, employés) et ses données de test.
-- Usage   : psql "<chaîne de connexion>" -f sql/01_mini_banque.sql
-- Note    : le script est rejouable ; il supprime puis recrée le schéma
--           "banque" (DROP SCHEMA ... CASCADE). Toutes les données de
--           ce schéma sont donc effacées à chaque exécution.
-- Après   : dans chaque nouvelle session, exécutez
--           SET search_path TO banque;
-- Licence : MIT
-- =====================================================================

DROP SCHEMA IF EXISTS banque CASCADE;
CREATE SCHEMA banque;
SET search_path TO banque;

CREATE TABLE agences (
    id    SERIAL PRIMARY KEY,
    nom   VARCHAR(100) NOT NULL,
    ville VARCHAR(100) NOT NULL
);

CREATE TABLE clients (
    id             SERIAL PRIMARY KEY,
    nom            VARCHAR(100) NOT NULL,
    prenom         VARCHAR(100) NOT NULL,
    email          VARCHAR(150) UNIQUE,
    ville          VARCHAR(100),
    date_naissance DATE,
    agence_id      INT NOT NULL REFERENCES agences(id),
    date_creation  DATE NOT NULL DEFAULT CURRENT_DATE
);

CREATE TABLE comptes (
    id             SERIAL PRIMARY KEY,
    numero         VARCHAR(20) NOT NULL UNIQUE,
    client_id      INT NOT NULL REFERENCES clients(id),
    type           VARCHAR(10) NOT NULL CHECK (type IN ('COURANT', 'EPARGNE')),
    solde          NUMERIC(15,2) NOT NULL DEFAULT 0,
    devise         CHAR(3) NOT NULL DEFAULT 'XOF',
    date_ouverture DATE NOT NULL,
    actif          BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE virements (
    id               SERIAL PRIMARY KEY,
    compte_source_id INT NOT NULL REFERENCES comptes(id),
    compte_dest_id   INT NOT NULL REFERENCES comptes(id),
    montant          NUMERIC(15,2) NOT NULL CHECK (montant > 0),
    date_virement    TIMESTAMP NOT NULL,
    statut           VARCHAR(10) NOT NULL CHECK (statut IN ('VALIDE', 'REJETE', 'EN_ATTENTE')),
    libelle          VARCHAR(200),
    CHECK (compte_source_id <> compte_dest_id)
);

CREATE TABLE employes (
    id         SERIAL PRIMARY KEY,
    nom        VARCHAR(100) NOT NULL,
    poste      VARCHAR(100) NOT NULL,
    salaire    NUMERIC(12,2) NOT NULL,
    manager_id INT REFERENCES employes(id),
    agence_id  INT REFERENCES agences(id)
);

INSERT INTO agences (nom, ville) VALUES
('Agence Plateau',   'Abidjan'),
('Agence Cocody',    'Abidjan'),
('Agence Bouaké',    'Bouaké'),
('Agence San-Pédro', 'San-Pédro'),
('Agence Yamoussoukro', 'Yamoussoukro');

INSERT INTO clients (nom, prenom, email, ville, date_naissance, agence_id, date_creation) VALUES
('Kouassi',  'Koffi',    'koffi.kouassi@mail.ci',  'Abidjan',   '1985-03-12', 1, '2019-01-15'),
('Traoré',   'Aminata',  'aminata.traore@mail.ci', 'Abidjan',   '1990-07-25', 2, '2020-06-01'),
('Kouassi',  'Koffi',    'k.kouassi2@mail.ci',     'Bouaké',    '1978-11-02', 3, '2018-09-20'),
('Diallo',   'Moussa',   NULL,                     'Bouaké',    '2000-01-30', 3, '2022-02-14'),
('Yao',      'Akissi',   'akissi.yao@mail.ci',     NULL,        '1995-05-18', 2, '2021-11-03'),
('Bamba',    'Ibrahim',  'ibrahim.bamba@mail.ci',  'San-Pédro', '1982-12-09', 4, '2017-04-22'),
('N''Guessan','Marie',   'marie.nguessan@mail.ci', 'Abidjan',   NULL,         1, '2023-03-10'),
('Koné',     'Seydou',   'seydou.kone@mail.ci',    'Abidjan',   '1988-08-08', 1, '2024-07-01');

INSERT INTO comptes (numero, client_id, type, solde, devise, date_ouverture, actif) VALUES
('CI-0001', 1, 'COURANT', 1250000.00, 'XOF', '2019-01-15', TRUE),
('CI-0002', 1, 'EPARGNE', 5000000.00, 'XOF', '2019-02-01', TRUE),
('CI-0003', 2, 'COURANT',  320000.50, 'XOF', '2020-06-01', TRUE),
('CI-0004', 3, 'COURANT',   45000.00, 'XOF', '2018-09-20', TRUE),
('CI-0005', 3, 'EPARGNE',  800000.00, 'XOF', '2018-10-01', FALSE),
('CI-0006', 4, 'COURANT',       0.00, 'XOF', '2022-02-14', TRUE),
('CI-0007', 5, 'COURANT',  760000.00, 'XOF', '2021-11-03', TRUE),
('CI-0008', 5, 'EPARGNE',    2500.00, 'EUR', '2022-01-10', TRUE),
('CI-0009', 6, 'COURANT', 3100000.00, 'XOF', '2017-04-22', TRUE),
('CI-0010', 6, 'EPARGNE',12000000.00, 'XOF', '2017-05-01', TRUE),
('CI-0011', 7, 'COURANT',  150000.00, 'XOF', '2023-03-10', TRUE),
('CI-0012', 8, 'COURANT',   98000.00, 'XOF', '2024-07-01', TRUE);

INSERT INTO virements (compte_source_id, compte_dest_id, montant, date_virement, statut, libelle) VALUES
(1,  3,   50000.00, '2025-01-05 09:15', 'VALIDE',     'Loyer janvier'),
(1,  2,  200000.00, '2025-01-10 14:00', 'VALIDE',     'Épargne mensuelle'),
(9,  1,  150000.00, '2025-01-12 11:30', 'VALIDE',     'Remboursement'),
(3,  7,   25000.00, '2025-01-20 16:45', 'REJETE',     'Achat'),
(7,  3,   30000.00, '2025-02-02 08:00', 'VALIDE',     NULL),
(1,  3,   50000.00, '2025-02-05 09:15', 'VALIDE',     'Loyer février'),
(4,  6,   10000.00, '2025-02-14 10:20', 'VALIDE',     'Cadeau'),
(9, 10, 1000000.00, '2025-02-28 17:00', 'VALIDE',     'Épargne trimestrielle'),
(11, 12,  20000.00, '2025-03-01 12:00', 'EN_ATTENTE', 'Facture'),
(1,  3,   50000.00, '2025-03-05 09:15', 'VALIDE',     'Loyer mars'),
(12, 11,   5000.00, '2025-03-08 19:30', 'REJETE',     NULL),
(7,  9,  300000.00, '2025-03-15 15:10', 'VALIDE',     'Prestation'),
(3,  1,   15000.00, '2025-03-20 10:00', 'VALIDE',     'Remboursement'),
(1,  2,  200000.00, '2025-03-25 14:00', 'VALIDE',     'Épargne mensuelle'),
(9,  4,   75000.00, '2025-04-02 09:45', 'EN_ATTENTE', 'Avance');

INSERT INTO employes (nom, poste, salaire, manager_id, agence_id) VALUES
('Kacou Bernard',   'Directeur général',      5000000, NULL, NULL),
('Aka Pauline',     'Directrice des agences', 3200000, 1,    NULL),
('Coulibaly Jean',  'Chef d''agence',         1800000, 2,    1),
('Konan Sarah',     'Chef d''agence',         1750000, 2,    3),
('Tanoh Eric',      'Conseiller clientèle',    650000, 3,    1),
('Fofana Awa',      'Conseillère clientèle',   680000, 3,    1),
('Brou Michel',     'Conseiller clientèle',    600000, 4,    3),
('Gnamien Lucie',   'Directrice IT',          3000000, 1,    NULL),
('Sylla Karim',     'Développeur',            1200000, 8,    NULL);

-- Vérification : doit renvoyer 8
SELECT COUNT(*) AS nb_clients FROM clients;
