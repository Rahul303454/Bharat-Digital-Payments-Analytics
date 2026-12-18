# Bharat Digital Payments Analytics (2019–2026)

A FinTech and digital payments data analytics project analyzing the growth and development of India's digital payment ecosystem using genuine payment statistics published by the Reserve Bank of India (RBI) and the National Payments Corporation of India (NPCI).

---

## Project Objectives

1. Understand how digital payments have grown in India across time.
2. Compare major payment systems and instruments such as UPI, NEFT, IMPS, and RTGS.
3. Analyze UPI transaction growth and participating live banks.
4. Study payment infrastructure trends including ATMs/CRMs, PoS terminals, and UPI QR codes.
5. Analyze trends and indicators in reported domestic payment frauds.
6. Build an interactive Power BI dashboard to communicate verified insights.

---

## Technologies Planned

- **Data Processing & Analysis:** Python, Pandas, NumPy, OpenPyXL
- **Interactive Exploration:** Jupyter Notebook (with IPython kernel) and Matplotlib
- **Database & Querying:** SQLite and SQL
- **Business Intelligence:** Power BI (DAX, data modeling, interactive visuals)
- **Version Control:** Git & GitHub

---

## Dataset Sources & Provenance

All original datasets reside unmodified in `data/raw/`:

| File | Description & Coverage | Provenance Notes |
| :--- | :--- | :--- |
| `payments-monthly.csv` | Monthly payment system volume and value indicators (`2019-11-01` to `2026-07-01`, 81 months) | Third-party compilation of RBI payment indicators; exact external provenance will be documented separately and verified against official RBI releases where periods overlap. |
| `PSI0920261A41E53EAAEF41EDA7FCB4049F0055DF.XLSX` | RBI *Payment System Indicators* — September 2026 report (Parts I–IV covering FY 2025–26, Sep 2025, Aug 2026, Sep 2026; Part V domestic frauds Sep 2022–Sep 2026) | Official RBI workbook (`September 2026`). Figures are marked provisional by RBI. |
| `PSI102026A94B6E29544A42288EFDBC9617C96807.XLSX` | RBI *Payment System Indicators* — October 2026 report (Parts I–IV covering FY 2025–26, Oct 2025, Sep 2026, Oct 2026; Part V domestic frauds Sep 2022–Oct 2026) | Official RBI workbook (`October 2026`). Figures are marked provisional by RBI. |
| `Product-Statistics-UPI-Product-statistics-upi-2025-26-Monthly.xlsx` | Monthly UPI Product Statistics (`April-2025` to `March-2026`, FY 2025–26): live banks, volume (Mn), and value (Cr) | NPCI-format UPI monthly statistics workbook; reconciled against RBI UPI figures for overlapping months. |

> **Raw Data Preservation Policy:** All raw datasets in `data/raw/` are preserved strictly in their original form and are never modified, overwritten, or transformed in place. All cleaned datasets and database tables will be written separately to `data/processed/` and `data/database/`.

---

## Planned Analysis Areas

- **A. Digital Payment Growth:** Monthly and fiscal-year volume/value trends, digital vs. paper-based instruments, and cross-system comparisons (UPI, NEFT, IMPS, RTGS).
- **B. UPI Adoption:** Monthly UPI volume and value growth, live banks on UPI (FY 2025–26), and reconciliation between RBI and NPCI statistics.
- **C. Payment Infrastructure:** ATM/CRM counts, PoS terminal deployment, Bharat QR, and UPI QR availability across available reporting snapshots.
- **D. Payment Fraud Analysis:** Monthly reported domestic fraud volume and value, one-in-X fraudulent transaction indicator, and Fraud-to-Payment Value ratio (FTS in bps).

---

## Project Folder Structure

```text
Bharat-Digital-Payments-Analytics/
│
├── data/
│   ├── raw/            # Original immutable datasets (preserved untouched)
│   ├── processed/      # Cleaned and transformed datasets
│   └── database/       # SQLite database files
│
├── notebooks/          # Jupyter notebooks for profiling and EDA
├── sql/                # SQL schema and analytical queries
├── src/                # Python data cleaning and ETL modules
├── powerbi/            # Power BI report files (.pbix)
├── reports/            # Exported charts and analytical reports
├── docs/               # Provenance, data dictionary, and documentation
│
├── README.md
├── requirements.txt
└── .gitignore
```

---

## Project Status

- Workspace structure initialized (Phase 3). Data processing, database loading, EDA, and dashboard development have not yet started.

