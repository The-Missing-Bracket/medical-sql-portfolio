CREATE SCHEMA IF NOT EXISTS raw;
DROP TABLE IF EXISTS raw.allergies CASCADE;
CREATE TABLE raw.allergies ("start" text, "stop" text, "patient" text, "encounter" text, "code" text, "system" text, "description" text, "type" text, "category" text, "reaction1" text, "description1" text, "severity1" text, "reaction2" text, "description2" text, "severity2" text);
\copy raw.allergies FROM 'C:/Users/ASUS/Desktop/medical-sql-portfolio/synthea/output/csv/allergies.csv' WITH (FORMAT csv, HEADER true, NULL '', ENCODING 'UTF8')
ANALYZE raw.allergies;
DROP TABLE IF EXISTS raw.careplans CASCADE;
CREATE TABLE raw.careplans ("id" text, "start" text, "stop" text, "patient" text, "encounter" text, "code" text, "description" text, "reasoncode" text, "reasondescription" text);
\copy raw.careplans FROM 'C:/Users/ASUS/Desktop/medical-sql-portfolio/synthea/output/csv/careplans.csv' WITH (FORMAT csv, HEADER true, NULL '', ENCODING 'UTF8')
ANALYZE raw.careplans;
DROP TABLE IF EXISTS raw.claims CASCADE;
CREATE TABLE raw.claims ("id" text, "patientid" text, "providerid" text, "primarypatientinsuranceid" text, "secondarypatientinsuranceid" text, "departmentid" text, "patientdepartmentid" text, "diagnosis1" text, "diagnosis2" text, "diagnosis3" text, "diagnosis4" text, "diagnosis5" text, "diagnosis6" text, "diagnosis7" text, "diagnosis8" text, "referringproviderid" text, "appointmentid" text, "currentillnessdate" text, "servicedate" text, "supervisingproviderid" text, "status1" text, "status2" text, "statusp" text, "outstanding1" text, "outstanding2" text, "outstandingp" text, "lastbilleddate1" text, "lastbilleddate2" text, "lastbilleddatep" text, "healthcareclaimtypeid1" text, "healthcareclaimtypeid2" text);
\copy raw.claims FROM 'C:/Users/ASUS/Desktop/medical-sql-portfolio/synthea/output/csv/claims.csv' WITH (FORMAT csv, HEADER true, NULL '', ENCODING 'UTF8')
ANALYZE raw.claims;
DROP TABLE IF EXISTS raw.claims_transactions CASCADE;
CREATE TABLE raw.claims_transactions ("id" text, "claimid" text, "chargeid" text, "patientid" text, "type" text, "amount" text, "method" text, "fromdate" text, "todate" text, "placeofservice" text, "procedurecode" text, "modifier1" text, "modifier2" text, "diagnosisref1" text, "diagnosisref2" text, "diagnosisref3" text, "diagnosisref4" text, "units" text, "departmentid" text, "notes" text, "unitamount" text, "transferoutid" text, "transfertype" text, "payments" text, "adjustments" text, "transfers" text, "outstanding" text, "appointmentid" text, "linenote" text, "patientinsuranceid" text, "feescheduleid" text, "providerid" text, "supervisingproviderid" text);
\copy raw.claims_transactions FROM 'C:/Users/ASUS/Desktop/medical-sql-portfolio/synthea/output/csv/claims_transactions.csv' WITH (FORMAT csv, HEADER true, NULL '', ENCODING 'UTF8')
ANALYZE raw.claims_transactions;
DROP TABLE IF EXISTS raw.conditions CASCADE;
CREATE TABLE raw.conditions ("start" text, "stop" text, "patient" text, "encounter" text, "system" text, "code" text, "description" text);
\copy raw.conditions FROM 'C:/Users/ASUS/Desktop/medical-sql-portfolio/synthea/output/csv/conditions.csv' WITH (FORMAT csv, HEADER true, NULL '', ENCODING 'UTF8')
ANALYZE raw.conditions;
DROP TABLE IF EXISTS raw.devices CASCADE;
CREATE TABLE raw.devices ("start" text, "stop" text, "patient" text, "encounter" text, "code" text, "description" text, "udi" text);
\copy raw.devices FROM 'C:/Users/ASUS/Desktop/medical-sql-portfolio/synthea/output/csv/devices.csv' WITH (FORMAT csv, HEADER true, NULL '', ENCODING 'UTF8')
ANALYZE raw.devices;
DROP TABLE IF EXISTS raw.encounters CASCADE;
CREATE TABLE raw.encounters ("id" text, "start" text, "stop" text, "patient" text, "organization" text, "provider" text, "payer" text, "encounterclass" text, "code" text, "description" text, "base_encounter_cost" text, "total_claim_cost" text, "payer_coverage" text, "reasoncode" text, "reasondescription" text);
\copy raw.encounters FROM 'C:/Users/ASUS/Desktop/medical-sql-portfolio/synthea/output/csv/encounters.csv' WITH (FORMAT csv, HEADER true, NULL '', ENCODING 'UTF8')
ANALYZE raw.encounters;
DROP TABLE IF EXISTS raw.imaging_studies CASCADE;
CREATE TABLE raw.imaging_studies ("id" text, "date" text, "patient" text, "encounter" text, "series_uid" text, "bodysite_code" text, "bodysite_description" text, "modality_code" text, "modality_description" text, "instance_uid" text, "sop_code" text, "sop_description" text, "procedure_code" text);
\copy raw.imaging_studies FROM 'C:/Users/ASUS/Desktop/medical-sql-portfolio/synthea/output/csv/imaging_studies.csv' WITH (FORMAT csv, HEADER true, NULL '', ENCODING 'UTF8')
ANALYZE raw.imaging_studies;
DROP TABLE IF EXISTS raw.immunizations CASCADE;
CREATE TABLE raw.immunizations ("date" text, "patient" text, "encounter" text, "code" text, "description" text, "base_cost" text);
\copy raw.immunizations FROM 'C:/Users/ASUS/Desktop/medical-sql-portfolio/synthea/output/csv/immunizations.csv' WITH (FORMAT csv, HEADER true, NULL '', ENCODING 'UTF8')
ANALYZE raw.immunizations;
DROP TABLE IF EXISTS raw.medications CASCADE;
CREATE TABLE raw.medications ("start" text, "stop" text, "patient" text, "payer" text, "encounter" text, "code" text, "description" text, "base_cost" text, "payer_coverage" text, "dispenses" text, "totalcost" text, "reasoncode" text, "reasondescription" text);
\copy raw.medications FROM 'C:/Users/ASUS/Desktop/medical-sql-portfolio/synthea/output/csv/medications.csv' WITH (FORMAT csv, HEADER true, NULL '', ENCODING 'UTF8')
ANALYZE raw.medications;
DROP TABLE IF EXISTS raw.observations CASCADE;
CREATE TABLE raw.observations ("date" text, "patient" text, "encounter" text, "category" text, "code" text, "description" text, "value" text, "units" text, "type" text);
\copy raw.observations FROM 'C:/Users/ASUS/Desktop/medical-sql-portfolio/synthea/output/csv/observations.csv' WITH (FORMAT csv, HEADER true, NULL '', ENCODING 'UTF8')
ANALYZE raw.observations;
DROP TABLE IF EXISTS raw.organizations CASCADE;
CREATE TABLE raw.organizations ("id" text, "name" text, "address" text, "city" text, "state" text, "zip" text, "lat" text, "lon" text, "phone" text, "revenue" text, "utilization" text, "npi" text);
\copy raw.organizations FROM 'C:/Users/ASUS/Desktop/medical-sql-portfolio/synthea/output/csv/organizations.csv' WITH (FORMAT csv, HEADER true, NULL '', ENCODING 'UTF8')
ANALYZE raw.organizations;
DROP TABLE IF EXISTS raw.patients CASCADE;
CREATE TABLE raw.patients ("id" text, "birthdate" text, "deathdate" text, "ssn" text, "drivers" text, "passport" text, "prefix" text, "first" text, "middle" text, "last" text, "suffix" text, "maiden" text, "marital" text, "race" text, "ethnicity" text, "gender" text, "birthplace" text, "address" text, "city" text, "state" text, "county" text, "fips" text, "zip" text, "lat" text, "lon" text, "healthcare_expenses" text, "healthcare_coverage" text, "income" text);
\copy raw.patients FROM 'C:/Users/ASUS/Desktop/medical-sql-portfolio/synthea/output/csv/patients.csv' WITH (FORMAT csv, HEADER true, NULL '', ENCODING 'UTF8')
ANALYZE raw.patients;
DROP TABLE IF EXISTS raw.payer_transitions CASCADE;
CREATE TABLE raw.payer_transitions ("patient" text, "memberid" text, "start_date" text, "end_date" text, "payer" text, "secondary_payer" text, "plan_ownership" text, "owner_name" text);
\copy raw.payer_transitions FROM 'C:/Users/ASUS/Desktop/medical-sql-portfolio/synthea/output/csv/payer_transitions.csv' WITH (FORMAT csv, HEADER true, NULL '', ENCODING 'UTF8')
ANALYZE raw.payer_transitions;
DROP TABLE IF EXISTS raw.payers CASCADE;
CREATE TABLE raw.payers ("id" text, "name" text, "ownership" text, "address" text, "city" text, "state_headquartered" text, "zip" text, "phone" text, "amount_covered" text, "amount_uncovered" text, "revenue" text, "covered_encounters" text, "uncovered_encounters" text, "covered_medications" text, "uncovered_medications" text, "covered_procedures" text, "uncovered_procedures" text, "covered_immunizations" text, "uncovered_immunizations" text, "unique_customers" text, "qols_avg" text, "member_months" text);
\copy raw.payers FROM 'C:/Users/ASUS/Desktop/medical-sql-portfolio/synthea/output/csv/payers.csv' WITH (FORMAT csv, HEADER true, NULL '', ENCODING 'UTF8')
ANALYZE raw.payers;
DROP TABLE IF EXISTS raw.procedures CASCADE;
CREATE TABLE raw.procedures ("start" text, "stop" text, "patient" text, "encounter" text, "system" text, "code" text, "description" text, "base_cost" text, "reasoncode" text, "reasondescription" text);
\copy raw.procedures FROM 'C:/Users/ASUS/Desktop/medical-sql-portfolio/synthea/output/csv/procedures.csv' WITH (FORMAT csv, HEADER true, NULL '', ENCODING 'UTF8')
ANALYZE raw.procedures;
DROP TABLE IF EXISTS raw.providers CASCADE;
CREATE TABLE raw.providers ("id" text, "organization" text, "name" text, "gender" text, "speciality" text, "address" text, "city" text, "state" text, "zip" text, "lat" text, "lon" text, "encounters" text, "procedures" text, "npi" text);
\copy raw.providers FROM 'C:/Users/ASUS/Desktop/medical-sql-portfolio/synthea/output/csv/providers.csv' WITH (FORMAT csv, HEADER true, NULL '', ENCODING 'UTF8')
ANALYZE raw.providers;
DROP TABLE IF EXISTS raw.supplies CASCADE;
CREATE TABLE raw.supplies ("date" text, "patient" text, "encounter" text, "code" text, "description" text, "quantity" text);
\copy raw.supplies FROM 'C:/Users/ASUS/Desktop/medical-sql-portfolio/synthea/output/csv/supplies.csv' WITH (FORMAT csv, HEADER true, NULL '', ENCODING 'UTF8')
ANALYZE raw.supplies;
