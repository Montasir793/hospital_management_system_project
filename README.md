# Hospital Management System - DBMS Project Setup Instructions

This project is designed to run on a Windows system using **VS Code**, **MariaDB** (via XAMPP or standalone), and **phpMyAdmin**.

## 1. Prerequisites

*   **XAMPP** (Recommended) or standalone **MariaDB**.
*   **Python 3.x** installed on your system.
*   **VS Code** installed.

## 2. Database Setup (MariaDB & phpMyAdmin)

1.  Open **XAMPP Control Panel** and start **Apache** and **MySQL** (MariaDB).
2.  Open your browser and go to `http://localhost/phpmyadmin`.
3.  Click on the **SQL** tab.
4.  Copy the contents of `hms_schema.sql` and paste it into the SQL box, then click **Go**.
    *   This will create the `hospital_db` database and all required tables, constraints, sample data, views, triggers, and stored procedures.
5.  (Optional) You can run the queries in `hms_queries.sql` one by one in the phpMyAdmin SQL tab to verify the data and analysis.

## 3. Backend Setup (Python Flask)

1.  Open the project folder in **VS Code**.
2.  Open a new terminal in VS Code.
3.  Install the required Python libraries:
    ```bash
    pip install flask flask-cors mysql-connector-python
    ```
4.  Run the Flask application:
    ```bash
    python app.py
    ```
    *   The backend will start at `http://localhost:5000`.

## 4. Frontend Setup

1.  The frontend is a single file: `index.html`.
2.  You can open it directly in your browser or use the **Live Server** extension in VS Code.
3.  The dashboard will automatically fetch data from the running Python backend.

## 5. Project Deliverables

*   `hms_schema.sql`: Full database schema, constraints, and sample data.
*   `hms_queries.sql`: 10+ SQL queries covering various DBMS features.
*   `app.py`: Python Flask backend API.
*   `index.html`: Professional frontend dashboard.
*   `hms_er_diagram.png`: Entity-Relationship Diagram.
*   `final_report.pdf`: The comprehensive project report (6 pages).
*   `README.md`: These setup instructions.

## 6. Features Implemented

*   **Database:** 12 tables, normalized to 3NF, with PK/FK/CHECK/UNIQUE constraints.
*   **SQL:** 10+ queries, 2 Views, 3 Triggers, 1 Stored Procedure with Transactions.
*   **Backend:** RESTful API using Python Flask and MariaDB connector.
*   **Frontend:** Modern, responsive dashboard built with Tailwind CSS.
*   **Documentation:** Complete PDF report following the evaluation rubric.
