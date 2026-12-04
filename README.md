# Patient-readmission-analysis-sql-powerbi
30-day hospital readmission analysis on 101,766 diabetes encounters: SQL Server cleaning views + 2-page Power BI dashboard

## Business Problem

When a patient returns to the hospital within 30 days of being discharged, it is called a
**30-day readmission**. Hospitals track this closely because it can mean the patient was
discharged too early, did not get enough follow-up care, or was high-risk from the start.

In this project, I used records of diabetes patients to answer these questions:

- What share of patients come back within 30 days?
- Which groups have a higher readmission rate: by age, diagnosis, discharge type,
  insurance, and number of previous admissions?
- Can patients be sorted into **Low / Medium / High risk** using simple rules?
- Where should the hospital focus its follow-up care?

> Note: the data covers 130 US hospitals from 1999 to 2008, so it is used here to practice
> analysis only, not to describe today's hospitals.

## Dataset

- **Source:** Diabetes 130-US Hospitals for Years 1999-2008 (UCI Machine Learning Repository)
  - UCI: https://archive.ics.uci.edu/dataset/296/diabetes-130-us-hospitals-for-years-1999-2008
  - Kaggle: https://www.kaggle.com/datasets/abdelazizsami/diabetes-130-us-hospitals-for-years-1999-2008
- **Files used:** `diabetic_data.csv` (main data) and `IDS_mapping.csv` (code meanings)
- **Original study:** Strack et al. (2014), *BioMed Research International*

| Item | Value |
|---|---|
| Encounters (rows) | 101,766 |
| Columns | 50 |
| Unique patients | 71,518 |
| Hospitals | 130 (US) |
| Period | 1999-2008 |
| Target column | `readmitted` (`<30`, `>30`, `NO`) |

## Tools Used

| Tool | Used for |
|---|---|
| **SQL Server (SSMS)** | Importing the raw CSV, cleaning data, building 3 views |
| **T-SQL** | `CASE`, `JOIN`, `NULLIF`, `TRY_CAST`, window function (`COUNT() OVER`), subquery |
| **Power BI Desktop** | Data model, DAX measures, 2-page dashboard |
| **DAX** | KPIs, readmission rate, rate vs overall, dynamic drillthrough title |
| **Power BI features** | Bookmarks (Overview / Detailed), drillthrough, slicers, conditional colours |
| **GitHub** | SQL scripts, DAX list, screenshots, report file |

## Approach

### 1. SQL Server: clean the data in layers

```
diabetic_data.csv ──► stg_diabetic_data          (raw copy, imported as text)
IDS_mapping.csv   ──► 3 lookup tables            (admission type, discharge type, admission source)
                              │
                              ▼
                       v_encounter_clean         (fix values, add names)
                       v_med_summary             (count medicines per encounter)
                              │
                              ▼
                       v_readmission_flat        (final view, 46 columns, used by Power BI)
```

| Layer | What it does |
|---|---|
| `stg_diabetic_data` | Raw table. The file is imported as it is, so nothing is lost. |
| 3 lookup tables | Turn codes into names (for example, 1 → Emergency) using `LEFT JOIN`. |
| `v_encounter_clean` | `?` → Unknown or NULL, 'None' → Not Tested, text → numbers, weight column dropped. |
| `v_med_summary` | Counts how many of the 23 diabetes medicines each patient got, and flags insulin and metformin. |
| `v_readmission_flat` | Adds age band, stay group, previous-admission group, diagnosis group, discharge group, readmission flags, risk score and patient type. |

**Risk segment (rule-based, not a model):**
points for previous inpatient visits (0 to 3), +1 for a facility transfer,
+1 for any emergency visit, +1 for a stay of 8 or more days.
Score 0-1 = Low, 2-3 = Medium, 4 or more = High.
Readmission rate: Low 8.70%, Medium 17.01%, High 26.10%.

### 2. Power BI: model and dashboard

- One table (`v_readmission_flat`) loaded in Import mode. There are no relationships, because
  the data is already flat, and no date table, because the data has no dates.
- All rates use a DAX measure that counts **eligible patients only** (died or hospice excluded).
- **Page 1** has KPI cards, slicers and 2 bookmarks that swap the visuals:
  *Overview* (6 visuals) and *Detailed* (6 visuals).
- **Page 2** is a **drillthrough** page. Right-click a diagnosis, discharge group, risk segment
  or age band on page 1 to see that segment's KPIs and encounter-level table.

## Key Findings

1. **Overall:** 11.39% of eligible patients (11,314 of 99,343) were readmitted within 30 days.
2. **Previous admissions are the strongest signal.** The 30-day readmission rate rises from
   **8.59%** (no previous inpatient stay) to **26.40%** (three or more), about 3 times higher.
3. **Discharge destination matters.** Patients transferred to another facility were readmitted
   at **16.34%**, compared with **9.30%** for those discharged home.
4. **A small group drives a big share.** High and Medium risk patients are about 27% of
   encounters but account for about **44% of all readmissions**
   (High 26.10% rate, Medium 17.01%, Low 8.70%).
5. **Longer stays and untested A1C go with higher rates.** Long stays (8+ days) have
   **13.85%** versus **9.86%** for short stays. Patients with no A1C test (83% of encounters)
   have **11.68%**, compared with about 10% for those tested.

### What I would suggest
Focus follow-up calls and discharge planning on patients with two or more previous inpatient
stays and on those transferred to facilities.

> These are patterns in the data, not proof of cause. For example, patients who were not tested
> may simply have been different from those who were.


## Author

**Rildon Koren** — Data Analyst | Power BI  
🔗 [LinkedIn](https://www.linkedin.com/in/rildon-koren-b11911342/) | ✉️ rildonrk6@gmail.com
