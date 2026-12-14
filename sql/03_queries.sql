-- ============================================================
-- Clinical Operations & Readmission Analysis
-- 25 analytical queries over the Synthea synthetic EHR data
-- (1,140 patients, 63,720 encounters, 41,767 conditions,
--  54,800 medications, 865,368 observations).
-- ============================================================

-- 1. Patient panel by age band and gender.
WITH p AS (
  SELECT gender,
         date_part('year', age(COALESCE(deathdate, CURRENT_DATE), birthdate))::int AS age
  FROM clinical.patients
)
SELECT CASE WHEN age < 18 THEN '0-17'
            WHEN age < 40 THEN '18-39'
            WHEN age < 65 THEN '40-64'
            ELSE '65+' END AS age_band,
       gender,
       count(*) AS patients
FROM p
GROUP BY 1, 2
ORDER BY 1, 2;

-- 2. Encounter volume and claim cost by year and encounter class.
SELECT date_part('year', start_time)::int AS year,
       encounterclass,
       count(*) AS encounters,
       round(sum(total_claim_cost), 2) AS total_claim_cost
FROM clinical.encounters
GROUP BY 1, 2
ORDER BY 1, 2;

-- 3. Top 10 reasons for an encounter.
SELECT description AS reason,
       encounterclass,
       count(*) AS encounters
FROM clinical.encounters
WHERE description IS NOT NULL
GROUP BY 1, 2
ORDER BY 3 DESC
LIMIT 10;

-- 4. Overall 30-day inpatient readmission rate.
--    A readmission is the next inpatient stay starting within 30 days of discharge.
WITH inpatient AS (
  SELECT patient_id,
         stop_time,
         LEAD(start_time) OVER (PARTITION BY patient_id ORDER BY start_time) AS next_start
  FROM clinical.encounters
  WHERE encounterclass = 'inpatient'
    AND stop_time IS NOT NULL
)
SELECT count(*) AS discharges,
       count(*) FILTER (WHERE next_start <= stop_time + interval '30 days') AS readmissions,
       round(100.0 * count(*) FILTER (WHERE next_start <= stop_time + interval '30 days')
             / count(*), 1) AS readmission_pct
FROM inpatient;

-- 5. 30-day readmission rate by the primary reason of the index stay.
WITH inpatient AS (
  SELECT id, patient_id, stop_time, reasondescription,
         LEAD(start_time) OVER (PARTITION BY patient_id ORDER BY start_time) AS next_start
  FROM clinical.encounters
  WHERE encounterclass = 'inpatient'
    AND stop_time IS NOT NULL
)
SELECT coalesce(reasondescription, '(none recorded)') AS index_reason,
       count(*) AS discharges,
       count(*) FILTER (WHERE next_start <= stop_time + interval '30 days') AS readmitted,
       round(100.0 * count(*) FILTER (WHERE next_start <= stop_time + interval '30 days')
             / count(*), 1) AS readmission_pct
FROM inpatient
GROUP BY 1
HAVING count(*) >= 5
ORDER BY readmission_pct DESC, discharges DESC;

-- 6. Length of stay by encounter class (average and median).
SELECT encounterclass,
       count(*) AS stays,
       round(avg(EXTRACT(epoch FROM stop_time - start_time) / 86400)::numeric, 2) AS avg_days,
       round(percentile_cont(0.5) WITHIN GROUP (
             ORDER BY EXTRACT(epoch FROM stop_time - start_time) / 86400)::numeric, 2) AS median_days
FROM clinical.encounters
WHERE stop_time IS NOT NULL
GROUP BY 1
ORDER BY 2 DESC;

-- 7. Emergency department visits followed by an inpatient admission within 24 hours.
SELECT count(*) AS ed_visits,
       count(*) FILTER (WHERE admitted) AS admitted_within_24h,
       round(100.0 * count(*) FILTER (WHERE admitted) / count(*), 1) AS admitted_pct
FROM (
  SELECT ed.id,
         EXISTS (
           SELECT 1
           FROM clinical.encounters ip
           WHERE ip.patient_id = ed.patient_id
             AND ip.encounterclass = 'inpatient'
             AND ip.start_time BETWEEN ed.start_time AND ed.start_time + interval '24 hours'
         ) AS admitted
  FROM clinical.encounters ed
  WHERE ed.encounterclass = 'emergency'
) t;

-- 8. Cost profile by encounter class.
SELECT encounterclass,
       count(*) AS encounters,
       round(avg(total_claim_cost), 2) AS avg_claim_cost,
       round(avg(payer_coverage), 2) AS avg_payer_coverage,
       round(100.0 * sum(payer_coverage) / nullif(sum(total_claim_cost), 0), 1) AS coverage_pct
FROM clinical.encounters
WHERE total_claim_cost IS NOT NULL
GROUP BY 1
ORDER BY avg_claim_cost DESC;

-- 9. Top 10 most expensive patients (window rank).
SELECT rank() OVER (ORDER BY sum(e.total_claim_cost) DESC) AS cost_rank,
       p.id,
       p.gender,
       date_part('year', age(COALESCE(p.deathdate, CURRENT_DATE), p.birthdate))::int AS age,
       round(sum(e.total_claim_cost), 2) AS lifetime_claim_cost,
       count(*) AS encounters
FROM clinical.patients p
JOIN clinical.encounters e ON e.patient_id = p.id
GROUP BY p.id, p.gender, p.birthdate, p.deathdate
ORDER BY lifetime_claim_cost DESC
LIMIT 10;

-- 10. Payer mix (share of encounters).
SELECT pay.name AS payer,
       count(*) AS encounters,
       round(100.0 * count(*) / sum(count(*)) OVER (), 1) AS pct_of_encounters
FROM clinical.encounters e
JOIN clinical.payers pay ON pay.id = e.payer_id
GROUP BY 1
ORDER BY 2 DESC;

-- 11. Polypharmacy distribution (distinct medications per patient).
WITH meds AS (
  SELECT patient_id, count(DISTINCT description) AS n_meds
  FROM clinical.medications
  GROUP BY 1
)
SELECT CASE WHEN n_meds >= 10 THEN '10+'
            WHEN n_meds >= 5 THEN '5-9'
            WHEN n_meds >= 2 THEN '2-4'
            ELSE '0-1' END AS med_bucket,
       count(*) AS patients,
       round(avg(n_meds), 1) AS avg_distinct_meds
FROM meds
GROUP BY 1
ORDER BY 1;

-- 12. Readmission rate by medication burden bucket.
WITH ip AS (
  SELECT patient_id, stop_time,
         LEAD(start_time) OVER (PARTITION BY patient_id ORDER BY start_time) AS next_start
  FROM clinical.encounters
  WHERE encounterclass = 'inpatient'
),
readm AS (
  SELECT patient_id,
         bool_or(next_start <= stop_time + interval '30 days') AS readmitted
  FROM ip
  GROUP BY 1
),
meds AS (
  SELECT patient_id, count(DISTINCT description) AS n_meds
  FROM clinical.medications
  GROUP BY 1
)
SELECT CASE WHEN n_meds >= 10 THEN '10+'
            WHEN n_meds >= 5 THEN '5-9'
            WHEN n_meds >= 2 THEN '2-4'
            ELSE '0-1' END AS med_bucket,
       count(*) AS patients_with_admission,
       count(*) FILTER (WHERE readmitted) AS readmitted,
       round(100.0 * count(*) FILTER (WHERE readmitted) / count(*), 1) AS readmission_pct
FROM readm
JOIN meds USING (patient_id)
GROUP BY 1
ORDER BY 1;

-- 13. Latest HbA1c per patient, grouped into clinical categories.
WITH latest AS (
  SELECT patient_id, value_num,
         row_number() OVER (PARTITION BY patient_id ORDER BY observed_at DESC) AS rn
  FROM clinical.observations
  WHERE code = '4548-4'
    AND value_num IS NOT NULL
)
SELECT CASE WHEN value_num < 5.7 THEN 'normal (<5.7)'
            WHEN value_num < 6.5 THEN 'prediabetes (5.7-6.4)'
            ELSE 'diabetes range (>=6.5)' END AS a1c_category,
       count(*) AS patients
FROM latest
WHERE rn = 1
GROUP BY 1
ORDER BY 1;

-- 14. Latest BMI per patient, grouped into WHO categories.
WITH latest AS (
  SELECT patient_id, value_num,
         row_number() OVER (PARTITION BY patient_id ORDER BY observed_at DESC) AS rn
  FROM clinical.observations
  WHERE code = '39156-5'
    AND value_num IS NOT NULL
)
SELECT CASE WHEN value_num < 18.5 THEN 'underweight'
            WHEN value_num < 25 THEN 'normal'
            WHEN value_num < 30 THEN 'overweight'
            ELSE 'obese' END AS bmi_category,
       count(*) AS patients,
       round(avg(value_num), 1) AS avg_bmi
FROM latest
WHERE rn = 1
GROUP BY 1
ORDER BY 1;

-- 15. Hypertension prevalence by age band.
WITH p AS (
  SELECT id,
         date_part('year', age(COALESCE(deathdate, CURRENT_DATE), birthdate))::int AS age
  FROM clinical.patients
),
htn AS (
  SELECT DISTINCT patient_id
  FROM clinical.conditions
  WHERE description ILIKE '%hypertension%'
)
SELECT CASE WHEN age < 18 THEN '0-17'
            WHEN age < 40 THEN '18-39'
            WHEN age < 65 THEN '40-64'
            ELSE '65+' END AS age_band,
       count(*) AS patients,
       count(htn.patient_id) AS with_hypertension,
       round(100.0 * count(htn.patient_id) / count(*), 1) AS prevalence_pct
FROM p
LEFT JOIN htn ON htn.patient_id = p.id
GROUP BY 1
ORDER BY 1;

-- 16. Immunization coverage by age band (patients with at least one immunization).
WITH p AS (
  SELECT id,
         date_part('year', age(COALESCE(deathdate, CURRENT_DATE), birthdate))::int AS age
  FROM clinical.patients
),
imm AS (
  SELECT DISTINCT patient_id FROM clinical.immunizations
)
SELECT CASE WHEN age < 18 THEN '0-17'
            WHEN age < 40 THEN '18-39'
            WHEN age < 65 THEN '40-64'
            ELSE '65+' END AS age_band,
       count(*) AS patients,
       count(imm.patient_id) AS immunized,
       round(100.0 * count(imm.patient_id) / count(*), 1) AS coverage_pct
FROM p
LEFT JOIN imm ON imm.patient_id = p.id
GROUP BY 1
ORDER BY 1;

-- 17. Most common chronic condition pairs (co-occurrence per patient).
WITH dx AS (
  SELECT DISTINCT patient_id, description
  FROM clinical.conditions
  WHERE description IS NOT NULL
)
SELECT a.description AS condition_a,
       b.description AS condition_b,
       count(*) AS patients_with_both
FROM dx a
JOIN dx b
  ON b.patient_id = a.patient_id
 AND a.description < b.description
GROUP BY 1, 2
ORDER BY 3 DESC
LIMIT 10;

-- 18. Encounters per patient-year with a running cumulative total (window function).
WITH per_year AS (
  SELECT patient_id,
         date_part('year', start_time)::int AS year,
         count(*) AS encounters
  FROM clinical.encounters
  GROUP BY 1, 2
)
SELECT patient_id,
       year,
       encounters,
       sum(encounters) OVER (PARTITION BY patient_id ORDER BY year) AS cumulative_encounters
FROM per_year
ORDER BY patient_id, year
LIMIT 30;

-- 19. Median gap (days) between consecutive encounters, by encounter class.
WITH gaps AS (
  SELECT encounterclass,
         EXTRACT(epoch FROM start_time
                 - LAG(start_time) OVER (PARTITION BY patient_id ORDER BY start_time)) / 86400 AS days
  FROM clinical.encounters
)
SELECT encounterclass,
       count(*) AS gaps_measured,
       round(percentile_cont(0.5) WITHIN GROUP (ORDER BY days)::numeric, 1) AS median_days_between
FROM gaps
WHERE days IS NOT NULL
GROUP BY 1
ORDER BY 3;

-- 20. Mortality by age band, with days from last encounter to death.
WITH last_enc AS (
  SELECT patient_id, max(start_time) AS last_seen
  FROM clinical.encounters
  GROUP BY 1
)
SELECT CASE WHEN age < 18 THEN '0-17'
            WHEN age < 40 THEN '18-39'
            WHEN age < 65 THEN '40-64'
            ELSE '65+' END AS age_band_at_death,
       count(*) AS deaths,
       round(avg(EXTRACT(epoch FROM p.deathdate - l.last_seen) / 86400)::numeric, 1) AS avg_days_since_last_visit
FROM (
  SELECT id, deathdate,
         date_part('year', age(deathdate, birthdate))::int AS age
  FROM clinical.patients
  WHERE deathdate IS NOT NULL
) p
LEFT JOIN last_enc l ON l.patient_id = p.id
GROUP BY 1
ORDER BY 1;

-- 21. Provider workload ranking (window rank).
SELECT rank() OVER (ORDER BY count(*) DESC) AS workload_rank,
       pr.name AS provider,
       pr.speciality,
       count(*) AS encounters
FROM clinical.encounters e
JOIN clinical.providers pr ON pr.id = e.provider_id
GROUP BY pr.id, pr.name, pr.speciality
ORDER BY encounters DESC
LIMIT 15;

-- 22. Procedures most associated with readmitted patients.
WITH ip AS (
  SELECT patient_id, stop_time,
         LEAD(start_time) OVER (PARTITION BY patient_id ORDER BY start_time) AS next_start
  FROM clinical.encounters
  WHERE encounterclass = 'inpatient'
),
readm AS (
  SELECT patient_id,
         bool_or(next_start <= stop_time + interval '30 days') AS readmitted
  FROM ip
  GROUP BY 1
),
proc AS (
  SELECT DISTINCT patient_id, description
  FROM clinical.procedures
  WHERE description IS NOT NULL
)
SELECT pr.description AS procedure,
       count(*) FILTER (WHERE r.readmitted) AS readmitted_patients,
       count(*) FILTER (WHERE NOT r.readmitted) AS non_readmitted_patients
FROM proc pr
JOIN readm r USING (patient_id)
GROUP BY 1
ORDER BY 2 DESC
LIMIT 10;

-- 23. Observation volume by category and year (operational load trend).
SELECT category,
       date_part('year', observed_at)::int AS year,
       count(*) AS observations
FROM clinical.observations
GROUP BY 1, 2
ORDER BY 1, 2;

-- 24. Cost outliers: top 5% of encounters by claim cost (ntile window).
WITH e AS (
  SELECT encounterclass, total_claim_cost,
         ntile(20) OVER (ORDER BY total_claim_cost) AS cost_bucket
  FROM clinical.encounters
  WHERE total_claim_cost IS NOT NULL
)
SELECT encounterclass,
       count(*) AS encounters,
       count(*) FILTER (WHERE cost_bucket = 20) AS top_5pct_encounters,
       round(avg(total_claim_cost) FILTER (WHERE cost_bucket = 20), 2) AS avg_top5_claim_cost,
       round(avg(total_claim_cost), 2) AS avg_claim_cost
FROM e
GROUP BY 1
ORDER BY avg_top5_claim_cost DESC;

-- 25. Medication spend: top 10 drugs by total cost.
SELECT description AS medication,
       count(*) AS prescriptions,
       round(sum(total_cost), 2) AS total_cost,
       round(avg(total_cost), 2) AS avg_cost
FROM clinical.medications
WHERE description IS NOT NULL
GROUP BY 1
ORDER BY total_cost DESC
LIMIT 10;
