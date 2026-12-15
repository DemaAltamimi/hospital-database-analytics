USE HospitalTrainingDB;
GO

SELECT *
FROM Appointments;
SELECT
    P.PatientID,
    P.FirstName,
    P.LastName,
    A.DoctorID
FROM Patients P
JOIN Appointments A
    ON P.PatientID = A.PatientID;


    
-- Q1: Find patients who visited more than one doctor

SELECT
    P.PatientID,
    P.FirstName,
    P.LastName,
    COUNT(DISTINCT A.DoctorID) AS NumberOfDoctors
FROM Patients P
JOIN Appointments A
    ON P.PatientID = A.PatientID
GROUP BY
    P.PatientID,
    P.FirstName,
    P.LastName
HAVING COUNT(DISTINCT A.DoctorID) > 1;


-- Q2: Doctor with the highest average treatment cost

SELECT TOP 1
    D.DoctorID,
    D.FirstName,
    D.LastName,
    AVG(T.Cost) AS AverageTreatmentCost
FROM Doctors D
JOIN Appointments A
    ON D.DoctorID = A.DoctorID
JOIN Treatments T
    ON A.AppointmentID = T.AppointmentID
GROUP BY
    D.DoctorID,
    D.FirstName,
    D.LastName
ORDER BY AverageTreatmentCost DESC;


-- Q3: Patients whose total treatment cost
-- exceeds the average spending of all patients

SELECT
    P.PatientID,
    P.FirstName,
    P.LastName,
    SUM(T.Cost) AS TotalSpending
FROM Patients P
JOIN Appointments A
    ON P.PatientID = A.PatientID
JOIN Treatments T
    ON A.AppointmentID = T.AppointmentID
GROUP BY
    P.PatientID,
    P.FirstName,
    P.LastName
HAVING SUM(T.Cost) >
(
    SELECT AVG(PatientSpending)
    FROM
    (
        SELECT
            A.PatientID,
            SUM(T.Cost) AS PatientSpending
        FROM Appointments A
        JOIN Treatments T
            ON A.AppointmentID = T.AppointmentID
        GROUP BY A.PatientID
    ) AS PatientTotals
);

-- Q4: Doctors who have more appointments
-- than the average doctor

SELECT
    D.DoctorID,
    D.FirstName,
    D.LastName,
    COUNT(A.AppointmentID) AS NumberOfAppointments
FROM Doctors D
JOIN Appointments A
    ON D.DoctorID = A.DoctorID
GROUP BY
    D.DoctorID,
    D.FirstName,
    D.LastName
HAVING COUNT(A.AppointmentID) >
(
    SELECT AVG(AppointmentCount * 1.0)
    FROM
    (
        SELECT
            D.DoctorID,
            COUNT(A.AppointmentID) AS AppointmentCount
        FROM Doctors D
        LEFT JOIN Appointments A
            ON D.DoctorID = A.DoctorID
        GROUP BY D.DoctorID
    ) AS DoctorTotals
);

-- Q5: Identify the busiest month

WITH MonthlyAppointments AS
(
    SELECT
        YEAR(AppointmentDate) AS AppointmentYear,
        MONTH(AppointmentDate) AS AppointmentMonth,
        COUNT(*) AS TotalAppointments
    FROM Appointments
    GROUP BY
        YEAR(AppointmentDate),
        MONTH(AppointmentDate)
)
SELECT TOP 1
    AppointmentYear,
    AppointmentMonth,
    TotalAppointments
FROM MonthlyAppointments
ORDER BY TotalAppointments DESC;

-- Q6: Treatment cost and patient average cost

SELECT
    A.PatientID,
    T.TreatmentID,
    T.TreatmentName,
    T.Cost AS TreatmentCost,

    AVG(T.Cost) OVER
    (
        PARTITION BY A.PatientID
    ) AS AveragePatientTreatmentCost

FROM Appointments A
JOIN Treatments T
    ON A.AppointmentID = T.AppointmentID;

    
-- Q7: Previous appointment date for each patient

SELECT
    PatientID,
    AppointmentID,
    AppointmentDate,

    LAG(AppointmentDate) OVER
    (
        PARTITION BY PatientID
        ORDER BY AppointmentDate
    ) AS PreviousAppointmentDate

FROM Appointments;

-- Q8: Next appointment date for each patient

SELECT
    PatientID,
    AppointmentID,
    AppointmentDate,

    LEAD(AppointmentDate) OVER
    (
        PARTITION BY PatientID
        ORDER BY AppointmentDate
    ) AS NextAppointmentDate

FROM Appointments;

-- Q9: Identify the first appointment for every patient

WITH PatientAppointments AS
(
    SELECT
        PatientID,
        AppointmentID,
        AppointmentDate,

        ROW_NUMBER() OVER
        (
            PARTITION BY PatientID
            ORDER BY AppointmentDate ASC
        ) AS RowNum

    FROM Appointments
)

SELECT
    PatientID,
    AppointmentID,
    AppointmentDate
FROM PatientAppointments
WHERE RowNum = 1;

-- Q10: Percentage contribution of each patient's spending

WITH PatientSpending AS
(
    SELECT
        P.PatientID,
        P.FirstName,
        P.LastName,
        SUM(T.Cost) AS TotalSpending

    FROM Patients P
    LEFT JOIN Appointments A
        ON P.PatientID = A.PatientID
    LEFT JOIN Treatments T
        ON A.AppointmentID = T.AppointmentID

    GROUP BY
        P.PatientID,
        P.FirstName,
        P.LastName
)

SELECT
    PatientID,
    FirstName,
    LastName,
    TotalSpending,

    CAST(
        TotalSpending * 100.0 /
        NULLIF(SUM(TotalSpending) OVER(), 0)
        AS DECIMAL(10,2)
    ) AS SpendingPercentage

FROM PatientSpending
ORDER BY TotalSpending DESC;

-- Q11: Patient Spending Leaderboard

WITH PatientSpending AS
(
    SELECT
        P.PatientID,
        P.FirstName,
        P.LastName,
        COALESCE(SUM(T.Cost), 0) AS TotalSpending

    FROM Patients P
    LEFT JOIN Appointments A
        ON P.PatientID = A.PatientID
    LEFT JOIN Treatments T
        ON A.AppointmentID = T.AppointmentID

    GROUP BY
        P.PatientID,
        P.FirstName,
        P.LastName
)

SELECT
    DENSE_RANK() OVER
    (
        ORDER BY TotalSpending DESC
    ) AS SpendingRank,

    FirstName + ' ' + LastName AS PatientName,
    TotalSpending,

    CAST(
        TotalSpending * 100.0 /
        NULLIF(SUM(TotalSpending) OVER(), 0)
        AS DECIMAL(10,2)
    ) AS RevenuePercentage

FROM PatientSpending
ORDER BY TotalSpending DESC;

-- Q12: Identify loyal patients

WITH PatientStats AS
(
    SELECT
        P.PatientID,
        P.FirstName,
        P.LastName,
        COUNT(DISTINCT A.AppointmentID) AS TotalVisits,
        COALESCE(SUM(T.Cost), 0) AS TotalSpending

    FROM Patients P
    LEFT JOIN Appointments A
        ON P.PatientID = A.PatientID
    LEFT JOIN Treatments T
        ON A.AppointmentID = T.AppointmentID

    GROUP BY
        P.PatientID,
        P.FirstName,
        P.LastName
)

SELECT
    PatientID,
    FirstName,
    LastName,
    TotalVisits,
    TotalSpending
FROM PatientStats
WHERE TotalVisits >= 3
AND TotalSpending >
(
    SELECT AVG(TotalSpending * 1.0)
    FROM PatientStats
);

-- Q13: Doctor Performance Report

WITH DoctorStats AS
(
    SELECT
        D.DoctorID,
        D.FirstName,
        D.LastName,

        COUNT(DISTINCT A.PatientID) AS NumberOfPatients,

        COUNT(DISTINCT A.AppointmentID) AS NumberOfAppointments,

        COALESCE(SUM(T.Cost), 0) AS RevenueGenerated

    FROM Doctors D
    LEFT JOIN Appointments A
        ON D.DoctorID = A.DoctorID
    LEFT JOIN Treatments T
        ON A.AppointmentID = T.AppointmentID

    GROUP BY
        D.DoctorID,
        D.FirstName,
        D.LastName
),

DoctorRanking AS
(
    SELECT
        *,
        DENSE_RANK() OVER
        (
            ORDER BY RevenueGenerated DESC
        ) AS RevenueRank
    FROM DoctorStats
)

SELECT
    DoctorID,
    FirstName + ' ' + LastName AS DoctorName,
    NumberOfPatients,
    NumberOfAppointments,
    RevenueGenerated,
    RevenueRank
FROM DoctorRanking
ORDER BY RevenueRank;

-- Q14: Top Doctor by Revenue in Each Department

WITH DoctorRevenue AS
(
    SELECT
        Dep.DepartmentID,
        Dep.DepartmentName,
        D.DoctorID,
        D.FirstName,
        D.LastName,
        COALESCE(SUM(T.Cost), 0) AS Revenue

    FROM Departments Dep
    JOIN Doctors D
        ON Dep.DepartmentID = D.DepartmentID
    LEFT JOIN Appointments A
        ON D.DoctorID = A.DoctorID
    LEFT JOIN Treatments T
        ON A.AppointmentID = T.AppointmentID

    GROUP BY
        Dep.DepartmentID,
        Dep.DepartmentName,
        D.DoctorID,
        D.FirstName,
        D.LastName
),

RankedDoctors AS
(
    SELECT
        *,
        ROW_NUMBER() OVER
        (
            PARTITION BY DepartmentID
            ORDER BY Revenue DESC
        ) AS RowNum
    FROM DoctorRevenue
)

SELECT
    DepartmentName,
    FirstName + ' ' + LastName AS TopDoctor,
    Revenue
FROM RankedDoctors
WHERE RowNum = 1;

-- Q15: Patient Lifetime Value (LTV)

WITH PatientVisits AS
(
    SELECT
        PatientID,
        COUNT(AppointmentID) AS TotalVisits
    FROM Appointments
    GROUP BY PatientID
),

PatientTreatments AS
(
    SELECT
        A.PatientID,
        COUNT(T.TreatmentID) AS TotalTreatments,
        SUM(T.Cost) AS TotalSpending
    FROM Appointments A
    JOIN Treatments T
        ON A.AppointmentID = T.AppointmentID
    GROUP BY A.PatientID
),

PatientPrescriptions AS
(
    SELECT
        A.PatientID,
        COUNT(Pres.PrescriptionID) AS TotalPrescriptions
    FROM Appointments A
    JOIN Prescriptions Pres
        ON A.AppointmentID = Pres.AppointmentID
    GROUP BY A.PatientID
)

SELECT
    P.PatientID,
    P.FirstName,
    P.LastName,

    COALESCE(V.TotalVisits, 0) AS TotalVisits,

    COALESCE(T.TotalTreatments, 0) AS TotalTreatments,

    COALESCE(Pr.TotalPrescriptions, 0) AS TotalPrescriptions,

    COALESCE(T.TotalSpending, 0) AS TotalSpending

FROM Patients P

LEFT JOIN PatientVisits V
    ON P.PatientID = V.PatientID

LEFT JOIN PatientTreatments T
    ON P.PatientID = T.PatientID

LEFT JOIN PatientPrescriptions Pr
    ON P.PatientID = Pr.PatientID

ORDER BY P.PatientID;

-- Q16: Executive Dashboard

SELECT

    (SELECT COUNT(*)
     FROM Patients) AS TotalPatients,

    (SELECT COUNT(*)
     FROM Doctors) AS TotalDoctors,

    (SELECT COUNT(*)
     FROM Appointments) AS TotalAppointments,

    (SELECT COUNT(*)
     FROM Treatments) AS TotalTreatments,

    (SELECT COALESCE(SUM(Cost), 0)
     FROM Treatments) AS TotalRevenue,

    CAST(
        (SELECT COALESCE(SUM(Cost), 0)
         FROM Treatments) * 1.0
        /
        NULLIF(
            (SELECT COUNT(*)
             FROM Patients), 0
        )
        AS DECIMAL(10,2)
    ) AS AverageRevenuePerPatient;
