Use Healthcare_db;

--Stage 1 Creating 3 Lookup tables from IDS_mapping.csv

--1A admission type table
CREATE TABLE	dim_admission_type 
				(
				admission_type_id INT PRIMARY KEY,
				description VARCHAR(150)
				); 

INSERT INTO dim_admission_type (admission_type_id, description)
VALUES
			(1, 'Emergency'),
			(2, 'Urgent'),
			(3, 'Elective'),
			(4, 'Newborn'),
			(5, 'Not Available'),
			(6, 'NULL'),
			(7, 'Trauma Center'),
			(8, 'Not Mapped'); 

--1B discharge table
CREATE TABLE	dim_discharge_disposition (
				discharge_disposition_id INT PRIMARY KEY,
				description VARCHAR(150)
				); 

INSERT INTO		dim_discharge_disposition (discharge_disposition_id, description)
VALUES
			(1, 'Discharged to home'),
			(2, 'Discharged/transferred to another short term hospital'),
			(3, 'Discharged/transferred to SNF'),
			(4, 'Discharged/transferred to ICF'),
			(5, 'Discharged/transferred to another type of inpatient care institution'),
			(6, 'Discharged/transferred to home with home health service'),
			(7, 'Left AMA'),
			(8, 'Discharged/transferred to home under care of Home IV provider'),
			(9, 'Admitted as an inpatient to this hospital'),
			(10, 'Neonate discharged to another hospital for neonatal aftercare'),
			(11, 'Expired'),
			(12, 'Still patient or expected to return for outpatient services'),
			(13, 'Hospice / home'),
			(14, 'Hospice / medical facility'),
			(15, 'Discharged/transferred within this institution to Medicare approved swing bed'),
			(16, 'Discharged/transferred/referred another institution for outpatient services'),
			(17, 'Discharged/transferred/referred to this institution for outpatient services'),
			(18, 'NULL'),
			(19, 'Expired at home. Medicaid only, hospice.'),
			(20, 'Expired in a medical facility. Medicaid only, hospice.'),
			(21, 'Expired, place unknown. Medicaid only, hospice.'),
			(22, 'Discharged/transferred to another rehab fac including rehab units of a hospital .'),
			(23, 'Discharged/transferred to a long term care hospital.'),
			(24, 'Discharged/transferred to a nursing facility certified under Medicaid but not certified under Medicare.'),
			(25, 'Not Mapped'),
			(26, 'Unknown/Invalid'),
			(27, 'Discharged/transferred to a federal health care facility.'),
			(28, 'Discharged/transferred/referred to a psychiatric hospital of psychiatric distinct part unit of a hospital'),
			(29, 'Discharged/transferred to a Critical Access Hospital (CAH).'),
			(30, 'Discharged/transferred to another Type of Health Care Institution not Defined Elsewhere'); 

--1C admission source table
CREATE TABLE dim_admission_source (
			 admission_source_id INT PRIMARY KEY,
			 description VARCHAR(150)
			 ); 

INSERT INTO dim_admission_source (admission_source_id, description)
VALUES
			(1, 'Physician Referral'),
			(2, 'Clinic Referral'),
			(3, 'HMO Referral'),
			(4, 'Transfer from a hospital'),
			(5, 'Transfer from a Skilled Nursing Facility (SNF)'),
			(6, 'Transfer from another health care facility'),
			(7, 'Emergency Room'),
			(8, 'Court/Law Enforcement'),
			(9, 'Not Available'),
			(10, 'Transfer from critial access hospital'),
			(11, 'Normal Delivery'),
			(12, 'Premature Delivery'),
			(13, 'Sick Baby'),
			(14, 'Extramural Birth'),
			(15, 'Not Available'),
			(17, 'NULL'),
			(18, 'Transfer From Another Home Health Agency'),
			(19, 'Readmission to Same Home Health Agency'),
			(20, 'Not Mapped'),
			(21, 'Unknown/Invalid'),
			(22, 'Transfer from hospital inpt/same fac reslt in a sep claim'),
			(23, 'Born inside this hospital'),
			(24, 'Born outside this hospital'),
			(25, 'Transfer from Ambulatory Surgery Center'),
			(26, 'Transfer from Hospice'); 


--Stage 2 Clean Look up table.

--2A dim_admission-Type table.
update		dim_admission_type
set			description = 'Unknown'
where		description in ('null', 'not available', 'not mapped', 'unknown/invalid'); 

--2B dim_discharge_disposition
update		dim_discharge_disposition
set			description = 'unknown'
where		description in ('null', 'not available', 'not mapped', 'unknown/invalid');

--2C dim_admission_source
update		dim_admission_source
set			description = 'unknown'
where		description in ('null', 'not available', 'not mapped', 'unknown/invalid'); 


--Stage 3, creating view table 1
create view		v_encounter_clean as
select
				cast(s.encounter_id as int) as encounter_id,
				cast(s.patient_nbr as int) as patient_nbr,

				-- '?' becomes 'unknown'
				case when s.race = '?' then 'Unknown' else s.race end as race,
				case when s.gender = 'Unknown/Invalid' then 'Unknown' else s.gender end as gender,

				-- '[70-80)' becomes '70-80'
				replace(replace(s.age, '[', ''), ')', '') as age_group,

				-- names from the lookup tables
				isnull(t.description, 'Unknown') as admission_type,
				isnull(src.description, 'Unknown') as admission_source,
				cast(s.discharge_disposition_id as int) as discharge_disposition_id,
				isnull(d.description, 'Unknown') as discharge_type,

				cast(s.time_in_hospital as int) as time_in_hospital,

				case when s.payer_code = '?' then 'Unknown' else s.payer_code end as payer_code,
				case s.payer_code
					when 'MC' then 'Medicare'
					when 'MD' then 'Medicaid'
					when 'SP' then 'Self Pay'
					when 'HM' then 'HMO'
					when 'BC' then 'Blue Cross'
					when '?'  then 'Unknown'
					else 'Other Insurance'
				end as insurance_type,

			case when s.medical_specialty = '?' then 'Unknown' else s.medical_specialty end as medical_specialty,

			cast(s.num_lab_procedures as int) as num_lab_procedures,
			cast(s.num_procedures as int) as num_procedures,
			cast(s.num_medications as int) as num_medications,
			cast(s.number_outpatient as int) as number_outpatient,
			cast(s.number_emergency as int) as number_emergency,
			cast(s.number_inpatient as int) as number_inpatient,
			cast(s.number_diagnoses as int) as number_diagnoses,

			-- diagnosis codes: '?' becomes a real null
			nullif(s.diag_1, '?') as diag_1,
			nullif(s.diag_2, '?') as diag_2,
			nullif(s.diag_3, '?') as diag_3,

			-- 'none' means test not done
			case when s.max_glu_serum = 'None' then 'Not Tested' else s.max_glu_serum end as max_glu_serum,
			case when s.a1cresult = 'None' then 'Not Tested' else s.a1cresult end as a1c_result,

			case s.change when 'Ch' then 'Changed' else 'No Change' end as medication_change,
			s.diabetesmed as on_diabetes_med,

			case s.readmitted
				when '<30' then 'Within 30 days'
				when '>30' then 'After 30 days'
				else 'Not Readmitted'
			end as readmit_status
from		stg_diabetic_data s
left join	dim_admission_type t
			on cast(s.admission_type_id as int) = t.admission_type_id
left join	dim_admission_source src
			on cast(s.admission_source_id as int) = src.admission_source_id
left join	dim_discharge_disposition d
			on cast(s.discharge_disposition_id as int) = d.discharge_disposition_id; 


--Stage 4 view table 2
create view v_med_summary as
select
		cast(encounter_id as int) as encounter_id,
		insulin as insulin_status,
		metformin as metformin_status,
		case when insulin = 'No' then 'No' else 'Yes' end as on_insulin,
		case when metformin = 'No' then 'No' else 'Yes' end as on_metformin,
		case when [metformin] <> 'No' then 1 else 0 end +
			case when [repaglinide] <> 'No' then 1 else 0 end +
			case when [nateglinide] <> 'No' then 1 else 0 end +
			case when [chlorpropamide] <> 'No' then 1 else 0 end +
			case when [glimepiride] <> 'No' then 1 else 0 end +
			case when [acetohexamide] <> 'No' then 1 else 0 end +
			case when [glipizide] <> 'No' then 1 else 0 end +
			case when [glyburide] <> 'No' then 1 else 0 end +
			case when [tolbutamide] <> 'No' then 1 else 0 end +
			case when [pioglitazone] <> 'No' then 1 else 0 end +
			case when [rosiglitazone] <> 'No' then 1 else 0 end +
			case when [acarbose] <> 'No' then 1 else 0 end +
			case when [miglitol] <> 'No' then 1 else 0 end +
			case when [troglitazone] <> 'No' then 1 else 0 end +
			case when [tolazamide] <> 'No' then 1 else 0 end +
			case when [examide] <> 'No' then 1 else 0 end +
			case when [citoglipton] <> 'No' then 1 else 0 end +
			case when [insulin] <> 'No' then 1 else 0 end +
			case when [glyburide_metformin] <> 'No' then 1 else 0 end +
			case when [glipizide_metformin] <> 'No' then 1 else 0 end +
			case when [glimepiride_pioglitazone] <> 'No' then 1 else 0 end +
			case when [metformin_rosiglitazone] <> 'No' then 1 else 0 end +
			case when [metformin_pioglitazone] <> 'No' then 1 else 0 end as drugs_count
from	stg_diabetic_data; 


--Stage 5 view table 3
create view v_readmission_flat as
select
		x.*,

		case
			when x.risk_score <= 1 then 'Low'
			when x.risk_score <= 3 then 'Medium'
			else 'High'
		end as risk_segment,

		case
			when x.patient_encounters > 1 then 'Repeat Patient'
			else 'Single Visit'
		end as patient_type
from (
			select
				c.*, m.insulin_status, m.metformin_status, m.on_insulin, m.on_metformin, m.drugs_count,

					case
						when c.age_group in ('0-10', '10-20', '20-30') then '1. Under 30'
						when c.age_group in ('30-40', '40-50') then '2. 30-49'
						when c.age_group in ('50-60', '60-70') then '3. 50-69'
						else '4. 70 and above'
					end as age_band,

					case
						when c.time_in_hospital <= 3 then '1. Short (1-3 days)'
						when c.time_in_hospital <= 7 then '2. Medium (4-7 days)'
						else '3. Long (8+ days)'
					end as stay_group,

					case
						when c.number_inpatient = 0 then '1. None'
						when c.number_inpatient = 1 then '2. One'
						when c.number_inpatient = 2 then '3. Two'
						else '4. Three or more'
					end as prev_inpatient_group,

				c.number_outpatient + c.number_emergency + c.number_inpatient as total_prior_visits,

					case
						when c.diag_1 is null then 'Unknown'
						when c.diag_1 like 'V%' or c.diag_1 like 'E%' then 'Other'
						when try_cast(c.diag_1 as float) >= 250 and try_cast(c.diag_1 as float) < 251 then 'Diabetes'
						when (try_cast(c.diag_1 as float) >= 390 and try_cast(c.diag_1 as float) < 460) or try_cast(c.diag_1 as float) = 785 then 'Circulatory'
						when (try_cast(c.diag_1 as float) >= 460 and try_cast(c.diag_1 as float) < 520) or try_cast(c.diag_1 as float) = 786 then 'Respiratory'
						when (try_cast(c.diag_1 as float) >= 520 and try_cast(c.diag_1 as float) < 580) or try_cast(c.diag_1 as float) = 787 then 'Digestive'
						when (try_cast(c.diag_1 as float) >= 580 and try_cast(c.diag_1 as float) < 630) or try_cast(c.diag_1 as float) = 788 then 'Genitourinary'
						when try_cast(c.diag_1 as float) >= 140 and try_cast(c.diag_1 as float) < 240 then 'Neoplasms'
						when try_cast(c.diag_1 as float) >= 710 and try_cast(c.diag_1 as float) < 740 then 'Musculoskeletal'
						when try_cast(c.diag_1 as float) >= 800 and try_cast(c.diag_1 as float) < 1000 then 'Injury'
						else 'Other'
					end as diag_group,

					case
						when c.discharge_disposition_id = 1 then 'Home'
						when c.discharge_disposition_id in (6, 8) then 'Home Health'
						when c.discharge_disposition_id in (2, 3, 4, 5, 22, 23, 24, 27, 28, 29, 30) then 'Facility Transfer'
						when c.discharge_disposition_id in (11, 13, 14, 19, 20, 21) then 'Expired/Hospice'
						when c.discharge_disposition_id = 7 then 'Left AMA'
						when c.discharge_disposition_id in (18, 25, 26) then 'Unknown'
						else 'Other'
					end as discharge_group,

					case when c.readmit_status = 'Within 30 days' then 1 else 0 end as readmitted_30,
					case when c.readmit_status = 'Not Readmitted' then 0 else 1 end as readmitted_any,
					case when c.discharge_disposition_id in (11, 13, 14, 19, 20, 21) then 0 else 1 end as readmission_eligible,

					(case when c.number_inpatient >= 3 then 3 else c.number_inpatient end)
						+ (case when c.discharge_disposition_id in (2, 3, 4, 5, 22, 23, 24, 27, 28, 29, 30) then 1 else 0 end)
						+ (case when c.number_emergency >= 1 then 1 else 0 end)
						+ (case when c.time_in_hospital >= 8 then 1 else 0 end) as risk_score,

				count(*) over (partition by c.patient_nbr) as patient_encounters
				from		v_encounter_clean c
				left join	v_med_summary m
							on c.encounter_id = m.encounter_id
				) x;  

--Stage 6 checks
select		count(*)	as stg_rows        from stg_diabetic_data;     
select		count(*)	as clean_rows      from v_encounter_clean;     
select		count(*)	as med_rows        from v_med_summary;         
select		count(*)	as flat_rows       from v_readmission_flat;  

select		count(*) as flat_columns
from		information_schema.columns
where		table_name = 'v_readmission_flat';                      

select		sum(readmitted_30) as readmitted_30_total,
			sum(readmission_eligible) as eligible_total
from		v_readmission_flat;                                      

select		round(100.0 * sum(readmitted_30) / count(*), 2) as overall_rate
from		v_readmission_flat
where		readmission_eligible = 1;                                

select		risk_segment, count(*) as encounters,
			round(100.0 * sum(readmitted_30) / count(*), 2) as readmit_rate
from		v_readmission_flat
where		readmission_eligible = 1
group by	risk_segment
order by	readmit_rate;                                       