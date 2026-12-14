-- Clinical schema: typed, constrained tables built from the raw CSV loads.
CREATE SCHEMA IF NOT EXISTS clinical;

DROP TABLE IF EXISTS clinical.observations CASCADE;
DROP TABLE IF EXISTS clinical.medications CASCADE;
DROP TABLE IF EXISTS clinical.conditions CASCADE;
DROP TABLE IF EXISTS clinical.procedures CASCADE;
DROP TABLE IF EXISTS clinical.immunizations CASCADE;
DROP TABLE IF EXISTS clinical.encounters CASCADE;
DROP TABLE IF EXISTS clinical.patients CASCADE;
DROP TABLE IF EXISTS clinical.providers CASCADE;
DROP TABLE IF EXISTS clinical.organizations CASCADE;
DROP TABLE IF EXISTS clinical.payers CASCADE;

CREATE TABLE clinical.patients (
  id                  uuid PRIMARY KEY,
  birthdate           date,
  deathdate           date,
  gender              text,
  race                text,
  ethnicity           text,
  marital             text,
  city                text,
  state               text,
  zip                 text,
  lat                 double precision,
  lon                 double precision,
  healthcare_expenses numeric(12,2),
  healthcare_coverage numeric(12,2),
  income              numeric(12,2)
);

CREATE TABLE clinical.organizations (
  id          uuid PRIMARY KEY,
  name        text,
  city        text,
  state       text,
  zip         text,
  revenue     numeric(12,2),
  utilization integer
);

CREATE TABLE clinical.providers (
  id             uuid PRIMARY KEY,
  organization_id uuid REFERENCES clinical.organizations(id),
  name           text,
  gender         text,
  speciality     text,
  city           text,
  state          text,
  encounters     integer
);

CREATE TABLE clinical.payers (
  id     uuid PRIMARY KEY,
  name   text,
  ownership text
);

CREATE TABLE clinical.encounters (
  id                 uuid PRIMARY KEY,
  patient_id         uuid NOT NULL REFERENCES clinical.patients(id),
  organization_id    uuid REFERENCES clinical.organizations(id),
  provider_id        uuid REFERENCES clinical.providers(id),
  payer_id           uuid REFERENCES clinical.payers(id),
  start_time         timestamptz NOT NULL,
  stop_time          timestamptz,
  encounterclass     text,
  code               text,
  description        text,
  base_encounter_cost numeric(12,2),
  total_claim_cost   numeric(12,2),
  payer_coverage     numeric(12,2),
  reasoncode         text,
  reasondescription  text
);

CREATE TABLE clinical.conditions (
  id           bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  patient_id   uuid NOT NULL REFERENCES clinical.patients(id),
  encounter_id uuid REFERENCES clinical.encounters(id),
  started_at   timestamptz,
  ended_at     timestamptz,
  system       text,
  code         text,
  description  text
);

CREATE TABLE clinical.medications (
  id           bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  patient_id   uuid NOT NULL REFERENCES clinical.patients(id),
  encounter_id uuid REFERENCES clinical.encounters(id),
  payer_id     uuid REFERENCES clinical.payers(id),
  started_at   timestamptz,
  ended_at     timestamptz,
  code         text,
  description  text,
  base_cost    numeric(12,2),
  payer_coverage numeric(12,2),
  dispenses    integer,
  total_cost   numeric(12,2),
  reasoncode   text,
  reasondescription text
);

CREATE TABLE clinical.observations (
  id           bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  patient_id   uuid NOT NULL REFERENCES clinical.patients(id),
  encounter_id uuid REFERENCES clinical.encounters(id),
  observed_at  timestamptz,
  category     text,
  code         text,
  description  text,
  value        text,
  value_num    numeric,
  units        text,
  type         text
);

CREATE TABLE clinical.procedures (
  id           bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  patient_id   uuid NOT NULL REFERENCES clinical.patients(id),
  encounter_id uuid REFERENCES clinical.encounters(id),
  started_at   timestamptz,
  ended_at     timestamptz,
  system       text,
  code         text,
  description  text,
  base_cost    numeric(12,2),
  reasoncode   text,
  reasondescription text
);

CREATE TABLE clinical.immunizations (
  id           bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  patient_id   uuid NOT NULL REFERENCES clinical.patients(id),
  encounter_id uuid REFERENCES clinical.encounters(id),
  administered_at timestamptz,
  code         text,
  description  text,
  base_cost    numeric(12,2)
);

-- Populate from the raw layer.
INSERT INTO clinical.patients
SELECT id::uuid, NULLIF(birthdate,'')::date, NULLIF(deathdate,'')::date, gender, race, ethnicity,
       marital, city, state, zip, lat::double precision, lon::double precision,
       NULLIF(healthcare_expenses,'')::numeric, NULLIF(healthcare_coverage,'')::numeric,
       NULLIF(income,'')::numeric
FROM raw.patients;

INSERT INTO clinical.organizations
SELECT id::uuid, name, city, state, zip, NULLIF(revenue,'')::numeric, NULLIF(utilization,'')::int
FROM raw.organizations;

INSERT INTO clinical.providers
SELECT id::uuid, NULLIF(organization,'')::uuid, name, gender, speciality, city, state,
       NULLIF(encounters,'')::int
FROM raw.providers;

INSERT INTO clinical.payers
SELECT id::uuid, name, ownership FROM raw.payers;

INSERT INTO clinical.encounters
SELECT id::uuid, patient::uuid, NULLIF(organization,'')::uuid, NULLIF(provider,'')::uuid,
       NULLIF(payer,'')::uuid, start::timestamptz, NULLIF(stop,'')::timestamptz,
       encounterclass, code, description,
       NULLIF(base_encounter_cost,'')::numeric, NULLIF(total_claim_cost,'')::numeric,
       NULLIF(payer_coverage,'')::numeric, reasoncode, reasondescription
FROM raw.encounters;

INSERT INTO clinical.conditions (patient_id, encounter_id, started_at, ended_at, system, code, description)
SELECT patient::uuid, NULLIF(encounter,'')::uuid, NULLIF(start,'')::timestamptz,
       NULLIF(stop,'')::timestamptz, system, code, description
FROM raw.conditions;

INSERT INTO clinical.medications (patient_id, encounter_id, payer_id, started_at, ended_at, code,
       description, base_cost, payer_coverage, dispenses, total_cost, reasoncode, reasondescription)
SELECT patient::uuid, NULLIF(encounter,'')::uuid, NULLIF(payer,'')::uuid,
       NULLIF(start,'')::timestamptz, NULLIF(stop,'')::timestamptz, code, description,
       NULLIF(base_cost,'')::numeric, NULLIF(payer_coverage,'')::numeric,
       NULLIF(dispenses,'')::int, NULLIF(totalcost,'')::numeric, reasoncode, reasondescription
FROM raw.medications;

INSERT INTO clinical.observations (patient_id, encounter_id, observed_at, category, code,
       description, value, value_num, units, type)
SELECT patient::uuid, NULLIF(encounter,'')::uuid, NULLIF(date,'')::timestamptz, category, code,
       description, value,
       CASE WHEN value ~ '^-?[0-9]+(\.[0-9]+)?$' THEN value::numeric END,
       units, type
FROM raw.observations;

INSERT INTO clinical.procedures (patient_id, encounter_id, started_at, ended_at, system, code,
       description, base_cost, reasoncode, reasondescription)
SELECT patient::uuid, NULLIF(encounter,'')::uuid, NULLIF(start,'')::timestamptz,
       NULLIF(stop,'')::timestamptz, system, code, description, NULLIF(base_cost,'')::numeric,
       reasoncode, reasondescription
FROM raw.procedures;

INSERT INTO clinical.immunizations (patient_id, encounter_id, administered_at, code, description, base_cost)
SELECT patient::uuid, NULLIF(encounter,'')::uuid, NULLIF(date,'')::timestamptz, code, description,
       NULLIF(base_cost,'')::numeric
FROM raw.immunizations;

-- Indexes for the analytical queries (joins on patient/encounter, filters on time and code).
CREATE INDEX idx_encounters_patient   ON clinical.encounters (patient_id);
CREATE INDEX idx_encounters_start     ON clinical.encounters (start_time);
CREATE INDEX idx_encounters_class     ON clinical.encounters (encounterclass);
CREATE INDEX idx_conditions_patient   ON clinical.conditions (patient_id);
CREATE INDEX idx_conditions_encounter ON clinical.conditions (encounter_id);
CREATE INDEX idx_conditions_code      ON clinical.conditions (code);
CREATE INDEX idx_medications_patient  ON clinical.medications (patient_id);
CREATE INDEX idx_medications_code     ON clinical.medications (code);
CREATE INDEX idx_observations_patient ON clinical.observations (patient_id);
CREATE INDEX idx_observations_code    ON clinical.observations (code);
CREATE INDEX idx_observations_date    ON clinical.observations (observed_at);
CREATE INDEX idx_procedures_patient   ON clinical.procedures (patient_id);
CREATE INDEX idx_immunizations_patient ON clinical.immunizations (patient_id);
