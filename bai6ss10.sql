DROP DATABASE IF EXISTS er_monitoring;
CREATE DATABASE er_monitoring;
USE er_monitoring;

DROP TABLE IF EXISTS Vitals_Logs;
DROP TABLE IF EXISTS Patients;

CREATE TABLE Patients (
    patient_id CHAR(5) PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    admission_time DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE Vitals_Logs (
    log_id INT AUTO_INCREMENT PRIMARY KEY,
    patient_id CHAR(5),
    heart_rate INT CHECK (heart_rate > 0),
    blood_pressure VARCHAR(20),
    record_time DATETIME DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (patient_id)
    REFERENCES Patients(patient_id)
);

INSERT INTO Patients(patient_id, full_name)
VALUES
('BN001', 'Nguyen Van A'),
('BN002', 'Tran Thi B'),
('BN003', 'Le Van C'),
('BN004', 'Pham Thi D');

INSERT INTO Vitals_Logs(patient_id, heart_rate, blood_pressure, record_time)
VALUES
('BN001', 80, '120/80', '2026-05-12 08:00:00'),
('BN001', 130, '150/100', '2026-05-12 08:10:00'),
('BN002', 45, '90/60', '2026-05-12 08:05:00'),
('BN003', 75, '118/79', '2026-05-12 08:15:00');

CREATE INDEX idx_patient_record
ON Vitals_Logs(patient_id, record_time);

CREATE VIEW ER_Dashboard_View AS

SELECT
    p.patient_id,
    p.full_name,
    p.admission_time,

    COALESCE(v.heart_rate, 'Pending') AS heart_rate,

    COALESCE(v.blood_pressure, 'Pending') AS blood_pressure,

    v.record_time,

    CASE
        WHEN v.heart_rate > 120 OR v.heart_rate < 50
        THEN 'CRITICAL'

        WHEN v.heart_rate IS NULL
        THEN 'Pending'

        ELSE 'STABLE'
    END AS urgency_level

FROM Patients p

LEFT JOIN (

    SELECT v1.*
    FROM Vitals_Logs v1

    JOIN (
        SELECT
            patient_id,
            MAX(record_time) AS latest_time
        FROM Vitals_Logs
        GROUP BY patient_id
    ) v2

    ON v1.patient_id = v2.patient_id
    AND v1.record_time = v2.latest_time

) v

ON p.patient_id = v.patient_id;

SELECT *
FROM ER_Dashboard_View;

EXPLAIN
SELECT *
FROM Vitals_Logs
WHERE patient_id = 'BN001'
ORDER BY record_time DESC;

UPDATE ER_Dashboard_View
SET urgency_level = 'STABLE'
WHERE patient_id = 'BN001';

INSERT INTO ER_Dashboard_View
VALUES
(
    'BN999',
    'Test',
    NOW(),
    70,
    '120/80',
    NOW(),
    'STABLE'
);

-- LEFT JOIN:
-- Giúp bệnh nhân chưa có dữ liệu nhịp tim vẫn hiển thị trên dashboard

-- COALESCE:
-- Nếu chưa có dữ liệu sẽ hiển thị Pending thay vì NULL

-- CASE WHEN:
-- Heart_Rate > 120 hoặc < 50 => CRITICAL
-- còn lại => STABLE

-- Composite Index:
-- đặt trên (patient_id, record_time)
-- giúp tăng tốc tìm dữ liệu mới nhất theo từng bệnh nhân

-- View dashboard:
-- chỉ dùng để đọc dữ liệu tổng hợp
-- không nên cho phép sửa trực tiếp

-- UPDATE hoặc INSERT vào View:
-- thường sẽ bị MySQL chặn
-- vì View chứa JOIN và subquery