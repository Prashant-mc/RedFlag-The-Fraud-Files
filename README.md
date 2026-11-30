# 🔴 RedFlag – The Fraud Files
### SQL-Based Financial Transaction Fraud Detection & Analysis

**A MySQL project focused on identifying suspicious financial transaction patterns through data analysis and rule-based fraud detection.**

---

## 📌 Project Overview

RedFlag – The Fraud Files is a SQL-based financial fraud detection project developed using **MySQL 8.0+**.

The project analyzes transaction data to identify potentially suspicious activities by applying SQL queries, aggregation techniques, filtering conditions, and analytical logic.

It examines transaction behaviour and highlights unusual patterns that may indicate fraudulent activity, helping demonstrate how SQL can be used for practical financial data analysis.

> **Important:** The project identifies suspicious transactions for further investigation. A flagged transaction is not necessarily confirmed fraud.

---

## 🎯 Project Objectives

- Analyze financial transaction data using MySQL.
- Identify unusual transaction behaviour and suspicious patterns.
- Apply SQL techniques to investigate potential fraud indicators.
- Generate analytical results that support fraud investigation.
- Demonstrate practical SQL skills through a real-world-style use case.

---

## 🛠️ Technology Stack

| Technology | Purpose |
|---|---|
| MySQL 8.0+ | Database management and analysis |
| SQL | Data querying and fraud-pattern detection |
| MySQL Workbench | Query execution and result inspection |

---

## 📂 Repository Structure

```text
RedFlag-The-Fraud-Files/
│
├── README.md
│
├── RedFlag_Prashanth_Chakrasali.sql
│
└── redflag_transactions.sql
```

---

## 🔍 Fraud Detection Analysis

The project contains 12 SQL-based fraud-pattern analysis sections covering suspicious transaction behaviour.

These analyses investigate patterns such as:

- High-frequency transaction activity
- Unusual transaction amounts
- Potential card-testing behaviour
- Failed transactions followed by successful transactions
- Unusual transaction timings
- Suspicious account activity
- Refund-related irregularities
- Merchant-related transaction patterns
- High-value transactions
- Dormant account reactivation
- Sudden transaction-velocity changes
- Geographic transaction anomalies

Each analysis uses SQL queries to identify transactions or accounts that may require further investigation.

---

## 🗄️ Database Information

| Property | Details |
|---|---|
| Database Name | `redflag` |
| Main Table | `transactions` |
| Dataset | Synthetic PayFast transaction data |
| Approximate Records | 200,594 |
| Database System | MySQL 8.0+ |

---

## ⚙️ How to Run the Project

### Prerequisites

- MySQL Server 8.0 or later
- MySQL Workbench
- The original dataset setup SQL script

### Execution Steps

**1. Set up the database**

Run the original dataset setup SQL script to create and populate the database and transaction table.

**2. Select the database**

```sql
USE redflag;
```

**3. Open the project SQL file**

Open `RedFlag_Prashanth_Chakrasali.sql` in MySQL Workbench.

**4. Execute the queries**

Run the analysis queries and inspect the individual result sets.

**5. Review the results**

Examine the flagged transactions and suspicious patterns identified by the queries.

---

## 📊 Project Outcomes

- Applied SQL to analyze a large transaction dataset.
- Explored multiple suspicious transaction patterns.
- Practiced data aggregation, filtering, grouping, and analytical querying.
- Demonstrated how database queries can support preliminary fraud investigation.

---

## ⚠️ Disclaimer

This project is developed for educational and analytical purposes using synthetic transaction data.

The detection rules identify potentially suspicious patterns and should not be treated as definitive proof of financial fraud.

---

## 👨‍💻 Author

**Prashanth Chakrasali**

- **Batch:** DA-DS-1
- **Project:** RedFlag – The Fraud Files
- **Domain:** Data Analytics | SQL | Financial Fraud Detection

---

⭐ *Developed as a practical SQL project to explore financial transaction analysis and suspicious activity detection.*
