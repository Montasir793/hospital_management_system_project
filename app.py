from flask import Flask, request, jsonify, send_from_directory
from flask_cors import CORS
import os
import mysql.connector
from mysql.connector import Error
import datetime
import threading
import time


app = Flask(__name__, static_folder='.')
CORS(app)

# Database Configuration
db_config = {
    'host': 'localhost',
    'user': 'root',
    'password': '',
    'database': 'hospital_db'
}

def get_db_connection():
    try:
        connection = mysql.connector.connect(**db_config)
        return connection
    except Error as e:
        print(f"Error connecting to MariaDB: {e}")
        return None

def execute_query(query, params=None, fetch_one=False, is_insert=False):
    conn = get_db_connection()
    if not conn:
        return None, "DB Connection Failed"
    cursor = conn.cursor(dictionary=True)
    try:
        cursor.execute(query, params)
        if is_insert:
            conn.commit()
            return cursor.lastrowid, None
        else:
            result = cursor.fetchone() if fetch_one else cursor.fetchall()
            return result, None
    except Error as e:
        conn.rollback()
        return None, str(e)
    finally:
        cursor.close()
        conn.close()

# API Endpoints

@app.route('/')
def serve_index():
    return send_from_directory(app.static_folder, 'index.html')

@app.route('/api/login', methods=['POST'])
def login():
    data = request.json
    username = data.get('username')
    password = data.get('password') # In a real app, use password hashing
    
    query = "SELECT * FROM Users WHERE username = %s AND password_hash = %s"
    user, error = execute_query(query, (username, password), fetch_one=True)
    
    if error or not user:
        return jsonify({"error": "Invalid username or password"}), 401
        
    return jsonify({
        "message": "Login successful",
        "user": {
            "user_id": user['user_id'],
            "username": user['username'],
            "role": user['role'],
            "doctor_id": user['doctor_id'],
            "staff_id": user['staff_id']
        }
    })

@app.route('/api/patients', methods=['GET'])
def get_patients():
    doctor_id = request.args.get('doctor_id')
    search = request.args.get('search')
    
    where_clauses = []
    params = []
    
    if doctor_id:
        where_clauses.append("(p.patient_id IN (SELECT patient_id FROM Appointments WHERE doctor_id = %s) OR p.patient_id IN (SELECT patient_id FROM Admissions WHERE doctor_id = %s))")
        params.extend([doctor_id, doctor_id])
        
    if search:
        where_clauses.append("(p.first_name LIKE %s OR p.last_name LIKE %s OR p.patient_id LIKE %s OR p.phone_number LIKE %s)")
        search_val = f"%{search}%"
        params.extend([search_val, search_val, search_val, search_val])
        
    where_str = " WHERE " + " AND ".join(where_clauses) if where_clauses else ""
    query = f"SELECT * FROM Patients p {where_str}"
    
    patients, error = execute_query(query, params if params else None)
    if error: return jsonify({"error": error}), 500
    return jsonify(patients)

@app.route('/api/patients', methods=['POST'])
def add_patient():
    data = request.json
    query = """
    INSERT INTO Patients (first_name, last_name, date_of_birth, gender, address, phone_number, email, insurance_provider, policy_number)
    VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s)
    """
    params = (
        data.get('first_name'), data.get('last_name'), data.get('date_of_birth'), data.get('gender'),
        data.get('address', ''), data.get('phone_number', ''), data.get('email', ''),
        data.get('insurance_provider'), data.get('policy_number')
    )
    patient_id, error = execute_query(query, params, is_insert=True)
    if error: return jsonify({"error": error}), 400
    return jsonify({"message": "Patient added successfully", "patient_id": patient_id}), 201

@app.route('/api/medical-records', methods=['GET'])
def get_all_medical_records():
    search = request.args.get('search')
    doctor_id = request.args.get('doctor_id')
    
    where_clauses = []
    params = []
    
    if doctor_id:
        where_clauses.append("mr.doctor_id = %s")
        params.append(doctor_id)
        
    if search:
        where_clauses.append("(p.first_name LIKE %s OR p.last_name LIKE %s OR mr.diagnosis LIKE %s)")
        search_val = f"%{search}%"
        params.extend([search_val, search_val, search_val])
        
    where_str = " WHERE " + " AND ".join(where_clauses) if where_clauses else ""
    
    query = f"""
    SELECT mr.*, 
           CONCAT(p.first_name, ' ', p.last_name) as patient_name,
           CONCAT(d.first_name, ' ', d.last_name) as doctor_name
    FROM Medical_Records mr
    JOIN Patients p ON mr.patient_id = p.patient_id
    JOIN Doctors d ON mr.doctor_id = d.doctor_id
    {where_str}
    ORDER BY mr.record_date DESC
    """
    records, error = execute_query(query, params if params else None)
    if error: return jsonify({"error": error}), 500
    for r in records:
        r['record_date'] = r['record_date'].isoformat()
    return jsonify(records)

@app.route('/api/patients/<int:patient_id>/records', methods=['GET'])
def get_patient_records(patient_id):
    doctor_id = request.args.get('doctor_id')
    search = request.args.get('search')
    
    where_clauses = ["mr.patient_id = %s"]
    params = [patient_id]
    
    if doctor_id:
        where_clauses.append("mr.doctor_id = %s")
        params.append(doctor_id)
        
    if search:
        where_clauses.append("(mr.diagnosis LIKE %s OR mr.treatment LIKE %s OR mr.notes LIKE %s)")
        search_val = f"%{search}%"
        params.extend([search_val, search_val, search_val])
        
    where_str = " WHERE " + " AND ".join(where_clauses)
    
    query = f"""
    SELECT mr.*, 
           CONCAT(d.first_name, ' ', d.last_name) as doctor_name
    FROM Medical_Records mr
    JOIN Doctors d ON mr.doctor_id = d.doctor_id
    {where_str}
    ORDER BY mr.record_date DESC
    """
    records, error = execute_query(query, params)
    if error: return jsonify({"error": error}), 500
    for r in records:
        r['record_date'] = r['record_date'].isoformat()
    return jsonify(records)

@app.route('/api/medical-records', methods=['POST'])
def add_medical_record():
    data = request.json
    query = """
    INSERT INTO Medical_Records (patient_id, doctor_id, diagnosis, treatment, notes, record_date)
    VALUES (%s, %s, %s, %s, %s, %s)
    """
    params = (
        data['patient_id'], data['doctor_id'], data['diagnosis'],
        data['treatment'], data['notes'], datetime.date.today()
    )
    record_id, error = execute_query(query, params, is_insert=True)
    if error: return jsonify({"error": error}), 400
    return jsonify({"message": "Medical record added successfully", "record_id": record_id}), 201

@app.route('/api/doctors', methods=['GET'])
def get_doctors():
    search = request.args.get('search')
    where_str = ""
    params = []
    
    if search:
        where_str = " WHERE d.first_name LIKE %s OR d.last_name LIKE %s OR d.specialization LIKE %s OR dep.department_name LIKE %s"
        search_val = f"%{search}%"
        params.extend([search_val, search_val, search_val, search_val])
        
    query = f"SELECT d.*, dep.department_name FROM Doctors d LEFT JOIN Departments dep ON d.department_id = dep.department_id {where_str}"
    doctors, error = execute_query(query, params if params else None)
    if error: return jsonify({"error": error}), 500
    return jsonify(doctors)

@app.route('/api/doctors', methods=['POST'])
def add_doctor():
    data = request.json
    query = """
    INSERT INTO Doctors (first_name, last_name, specialization, phone_number, email, license_number, department_id)
    VALUES (%s, %s, %s, %s, %s, %s, %s)
    """
    params = (
        data.get('first_name'), data.get('last_name'), data.get('specialization'),
        data.get('phone_number', ''), data.get('email', ''), data.get('license_number'),
        data.get('department_id')
    )
    doctor_id, error = execute_query(query, params, is_insert=True)
    if error: return jsonify({"error": error}), 400
    return jsonify({"message": "Doctor added successfully", "doctor_id": doctor_id}), 201

@app.route('/api/doctors/<int:doctor_id>', methods=['DELETE'])
def remove_doctor(doctor_id):
    _, error = execute_query("DELETE FROM Doctors WHERE doctor_id = %s", (doctor_id,), is_insert=True)
    if error: return jsonify({"error": error}), 400
    return jsonify({"message": "Doctor removed successfully"}), 200

@app.route('/api/departments', methods=['GET'])
def get_departments():
    departments, error = execute_query("SELECT * FROM Departments")
    if error: return jsonify({"error": error}), 500
    return jsonify(departments)

@app.route('/api/appointments', methods=['GET'])
def get_appointments():
    doctor_id = request.args.get('doctor_id')
    status = request.args.get('status') # e.g. 'Scheduled' for due
    search = request.args.get('search')
    
    where_clauses = []
    params = []
    
    if doctor_id:
        where_clauses.append("a.doctor_id = %s")
        params.append(doctor_id)
    if status:
        where_clauses.append("a.status = %s")
        params.append(status)
    if search:
        where_clauses.append("(p.first_name LIKE %s OR p.last_name LIKE %s OR d.first_name LIKE %s OR d.last_name LIKE %s)")
        search_val = f"%{search}%"
        params.extend([search_val, search_val, search_val, search_val])
        
    where_str = " WHERE " + " AND ".join(where_clauses) if where_clauses else ""
    
    query = f"""
    SELECT a.*,
           CONCAT(p.first_name, ' ', p.last_name) as patient_name,
           CONCAT(d.first_name, ' ', d.last_name) as doctor_name
    FROM Appointments a
    JOIN Patients p ON a.patient_id = p.patient_id
    JOIN Doctors d ON a.doctor_id = d.doctor_id
    {where_str}
    ORDER BY a.appointment_date DESC, a.appointment_time DESC
    """
    appointments, error = execute_query(query, params if params else None)
    if error: return jsonify({"error": error}), 500
    
    for appt in appointments:
        appt['appointment_date'] = appt['appointment_date'].isoformat()
        appt['appointment_time'] = str(appt['appointment_time'])
        
    return jsonify(appointments)

@app.route('/api/appointments', methods=['POST'])
def add_appointment():
    data = request.json
    conn = get_db_connection()
    if not conn: return jsonify({"error": "DB Connection Failed"}), 500
    cursor = conn.cursor()
    try:
        cursor.callproc('ScheduleAppointment', (
            data['patient_id'],
            data['doctor_id'],
            data['appointment_date'],
            data['appointment_time'],
            data['reason']
        ))
        conn.commit()
        return jsonify({"message": "Appointment scheduled successfully"}), 201
    except Error as e:
        return jsonify({"error": str(e)}), 400
    finally:
        cursor.close()
        conn.close()

@app.route('/api/appointments/<int:appointment_id>', methods=['PUT'])
def update_appointment_status(appointment_id):
    data = request.json
    new_status = data.get('status')
    if new_status not in ['Scheduled', 'Completed', 'Cancelled', 'No-show']:
        return jsonify({"error": "Invalid status"}), 400
        
    query = "UPDATE Appointments SET status = %s WHERE appointment_id = %s"
    params = (new_status, appointment_id)
    _, error = execute_query(query, params, is_insert=True)
    if error: return jsonify({"error": error}), 400
    
    return jsonify({"message": f"Appointment {appointment_id} updated to {new_status}"}), 200

@app.route('/api/rooms', methods=['GET'])
def get_rooms():
    search = request.args.get('search')
    where_str = ""
    params = []
    
    if search:
        where_str = " WHERE r.room_number LIKE %s OR r.room_type LIKE %s OR d.department_name LIKE %s"
        search_val = f"%{search}%"
        params.extend([search_val, search_val, search_val])
        
    query = f"SELECT r.*, d.department_name FROM Rooms r LEFT JOIN Departments d ON r.department_id = d.department_id {where_str}"
    rooms, error = execute_query(query, params if params else None)
    if error: return jsonify({"error": error}), 500
    return jsonify(rooms)

@app.route('/api/rooms/available', methods=['GET'])
def get_available_rooms():
    rooms, error = execute_query("SELECT r.*, d.department_name FROM Rooms r LEFT JOIN Departments d ON r.department_id = d.department_id WHERE r.status = 'Available' AND r.beds_occupied < r.bed_capacity")
    if error: return jsonify({"error": error}), 500
    return jsonify(rooms)

@app.route('/api/admissions', methods=['GET'])
def get_admissions():
    doctor_id = request.args.get('doctor_id')
    search = request.args.get('search')
    
    where_clauses = []
    params = []
    
    if doctor_id:
        where_clauses.append("adm.doctor_id = %s")
        params.append(doctor_id)
    if search:
        where_clauses.append("(p.first_name LIKE %s OR p.last_name LIKE %s OR r.room_number LIKE %s)")
        search_val = f"%{search}%"
        params.extend([search_val, search_val, search_val])
        
    where_str = " WHERE " + " AND ".join(where_clauses) if where_clauses else ""
    
    query = f"""
    SELECT adm.*, 
           CONCAT(p.first_name, ' ', p.last_name) as patient_name,
           CONCAT(d.first_name, ' ', d.last_name) as doctor_name,
           r.room_number
    FROM Admissions adm
    JOIN Patients p ON adm.patient_id = p.patient_id
    JOIN Doctors d ON adm.doctor_id = d.doctor_id
    JOIN Rooms r ON adm.room_id = r.room_id
    {where_str}
    ORDER BY adm.admission_date DESC
    """
    admissions, error = execute_query(query, params if params else None)
    if error: return jsonify({"error": error}), 500
    for adm in admissions:
        adm['admission_date'] = adm['admission_date'].isoformat()
        if adm['discharge_date']:
            adm['discharge_date'] = adm['discharge_date'].isoformat()
    return jsonify(admissions)

@app.route('/api/admissions', methods=['POST'])
def admit_patient():
    data = request.json
    query = """
    INSERT INTO Admissions (patient_id, doctor_id, room_id, admission_date, status)
    VALUES (%s, %s, %s, %s, %s)
    """
    params = (
        data['patient_id'], data['doctor_id'], data['room_id'],
        datetime.datetime.now(), 'Admitted'
    )
    admission_id, error = execute_query(query, params, is_insert=True)
    if error: return jsonify({"error": error}), 400
    return jsonify({"message": "Patient admitted successfully", "admission_id": admission_id}), 201

@app.route('/api/admissions/<int:admission_id>/discharge', methods=['PUT'])
def discharge_patient(admission_id):
    # First, check if the patient has any pending bills
    admission, error = execute_query("SELECT patient_id FROM Admissions WHERE admission_id = %s", (admission_id,), fetch_one=True)
    if not admission: return jsonify({"error": "Admission not found"}), 404
    
    patient_id = admission['patient_id']
    pending_bills, error = execute_query("SELECT COUNT(*) as count FROM Bills WHERE patient_id = %s AND payment_status != 'Paid'", (patient_id,), fetch_one=True)
    
    if pending_bills['count'] > 0:
        return jsonify({"error": "Cannot discharge patient. There are pending bills that must be cleared first."}), 400
        
    # Proceed with discharge
    query = "UPDATE Admissions SET status = 'Discharged', discharge_date = %s WHERE admission_id = %s"
    _, error = execute_query(query, (datetime.datetime.now(), admission_id), is_insert=True)
    if error: return jsonify({"error": error}), 400
    
    return jsonify({"message": "Patient discharged successfully"}), 200

@app.route('/api/bills', methods=['GET'])
def get_bills():
    search = request.args.get('search')
    where_str = ""
    params = []
    
    if search:
        where_str = " WHERE p.first_name LIKE %s OR p.last_name LIKE %s OR b.bill_id LIKE %s"
        search_val = f"%{search}%"
        params.extend([search_val, search_val, search_val])
        
    query = f"""
    SELECT b.*, 
           CONCAT(p.first_name, ' ', p.last_name) as patient_name
    FROM Bills b
    JOIN Patients p ON b.patient_id = p.patient_id
    {where_str}
    ORDER BY b.bill_date DESC
    """
    bills, error = execute_query(query, params if params else None)
    if error: return jsonify({"error": error}), 500
    for b in bills:
        b['bill_date'] = b['bill_date'].isoformat()
        b['total_amount'] = float(b['total_amount'])
    return jsonify(bills)

@app.route('/api/services', methods=['GET'])
def get_services():
    services, error = execute_query("SELECT * FROM Services")
    if error: return jsonify({"error": error}), 500
    for s in services:
        s['cost'] = float(s['cost'])
    return jsonify(services)

@app.route('/api/bills', methods=['POST'])
def create_bill():
    data = request.json
    query = "INSERT INTO Bills (patient_id, appointment_id, bill_date, total_amount, payment_status) VALUES (%s, %s, %s, %s, %s)"
    params = (data['patient_id'], data.get('appointment_id'), datetime.date.today(), 0, 'Pending')
    bill_id, error = execute_query(query, params, is_insert=True)
    if error: return jsonify({"error": error}), 400
    
    # Add bill details
    for service in data.get('services', []):
        detail_query = "INSERT INTO Bill_Details (bill_id, service_id, quantity, unit_price) VALUES (%s, %s, %s, %s)"
        execute_query(detail_query, (bill_id, service['service_id'], service['quantity'], service['unit_price']), is_insert=True)
    
    # Add manual/others bills
    for other in data.get('others', []):
        detail_query = "INSERT INTO Bill_Details (bill_id, description, quantity, unit_price) VALUES (%s, %s, %s, %s)"
        execute_query(detail_query, (bill_id, other['description'], 1, other['amount']), is_insert=True)
    
    return jsonify({"message": "Bill created successfully", "bill_id": bill_id}), 201

@app.route('/api/bills/sync-room-charges', methods=['POST'])
def sync_room_charges():
    # Find all active admissions
    query = """
    SELECT adm.admission_id, adm.patient_id, adm.admission_date, r.daily_rate, r.room_number
    FROM Admissions adm
    JOIN Rooms r ON adm.room_id = r.room_id
    WHERE adm.status = 'Admitted'
    """
    admissions, error = execute_query(query)
    if error: return jsonify({"error": error}), 500
    
    count = 0
    for adm in admissions:
        # Calculate days stayed (at least 1 day if admitted)
        days = (datetime.datetime.now() - adm['admission_date']).days
        if days < 1: days = 1
        
        # Check if a bill exists for this patient today, or create one
        bill_query = "SELECT bill_id FROM Bills WHERE patient_id = %s AND bill_date = %s LIMIT 1"
        bill, _ = execute_query(bill_query, (adm['patient_id'], datetime.date.today()), fetch_one=True)
        
        if not bill:
            bill_id, _ = execute_query("INSERT INTO Bills (patient_id, bill_date) VALUES (%s, %s)", 
                                      (adm['patient_id'], datetime.date.today()), is_insert=True)
        else:
            bill_id = bill['bill_id']
            
        # Check if room charge for this admission already added to this bill
        check_query = "SELECT 1 FROM Bill_Details WHERE bill_id = %s AND description LIKE %s"
        desc = f"Room Rent (Room {adm['room_number']})%"
        exists, _ = execute_query(check_query, (bill_id, desc), fetch_one=True)
        
        if not exists:
            # Add room charge
            charge_query = "INSERT INTO Bill_Details (bill_id, description, quantity, unit_price) VALUES (%s, %s, %s, %s)"
            execute_query(charge_query, (bill_id, f"Room Rent (Room {adm['room_number']}) - {days} days", 1, adm['daily_rate'] * days), is_insert=True)
            count += 1
            
    return jsonify({"message": f"Synced room charges for {count} patients"}), 200

@app.route('/api/bills/<int:bill_id>', methods=['PUT'])
def update_bill_status(bill_id):
    data = request.json
    new_status = data.get('payment_status')
    if new_status not in ['Paid', 'Pending', 'Partially Paid']:
        return jsonify({"error": "Invalid status"}), 400
        
    query = "UPDATE Bills SET payment_status = %s WHERE bill_id = %s"
    params = (new_status, bill_id)
    _, error = execute_query(query, params, is_insert=True)
    if error: return jsonify({"error": error}), 400
    
    return jsonify({"message": f"Bill {bill_id} updated to {new_status}"}), 200

@app.route('/api/stats', methods=['GET'])
def get_stats():
    stats = {}
    
    total_patients, error = execute_query("SELECT COUNT(*) as count FROM Patients", fetch_one=True)
    if error: return jsonify({"error": error}), 500
    stats['total_patients'] = total_patients['count']
    
    total_doctors, error = execute_query("SELECT COUNT(*) as count FROM Doctors", fetch_one=True)
    if error: return jsonify({"error": error}), 500
    stats['total_doctors'] = total_doctors['count']
    
    pending_appointments, error = execute_query("SELECT COUNT(*) as count FROM Appointments WHERE status = 'Scheduled'", fetch_one=True)
    if error: return jsonify({"error": error}), 500
    stats['pending_appointments'] = pending_appointments['count']
    
    total_revenue, error = execute_query("SELECT SUM(total_amount) as total FROM Bills WHERE payment_status = 'Paid'", fetch_one=True)
    if error: return jsonify({"error": error}), 500
    stats['total_revenue'] = float(total_revenue['total']) if total_revenue and total_revenue['total'] else 0.0

    available_rooms, error = execute_query("SELECT COUNT(*) as count FROM Rooms WHERE status = 'Available' AND beds_occupied < bed_capacity", fetch_one=True)
    if error: return jsonify({"error": error}), 500
    stats['available_rooms'] = available_rooms['count']

    occupied_rooms, error = execute_query("SELECT COUNT(*) as count FROM Rooms WHERE status = 'Occupied' OR beds_occupied = bed_capacity", fetch_one=True)
    if error: return jsonify({"error": error}), 500
    stats['occupied_rooms'] = occupied_rooms['count']
    
    return jsonify(stats)
# Background task to expire appointments
def expire_appointments_task():
    while True:
        try:
            now = datetime.datetime.now()
            current_date = now.date()
            current_time = now.time()
            
            # Update appointments that have passed their time
            query = """
            UPDATE Appointments 
            SET status = 'Expired' 
            WHERE status = 'Scheduled' 
            AND (appointment_date < %s OR (appointment_date = %s AND appointment_time < %s))
            """
            execute_query(query, (current_date, current_date, current_time), is_insert=True)
        except Exception as e:
            print(f"Error in expire_appointments_task: {e}")
        
        time.sleep(60) # Run every minute

# Start the thread
threading.Thread(target=expire_appointments_task, daemon=True).start()

if __name__ == '__main__':
    
    # host='0.0.0.0' allows access from other devices on the same network
    app.run(debug=True, host='0.0.0.0', port=5000)
