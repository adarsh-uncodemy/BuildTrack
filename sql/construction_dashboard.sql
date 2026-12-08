-- Construction Project Tracking Dashboard (Power BI) - SQL
-- Part 1: schema + sample data (fictional).  Part 2: analysis queries used by the dashboard.
-- Written for SQL Server (T-SQL). Schema, inserts and queries Q1, Q2, Q4, Q5 were also run on SQLite to verify the logic;
-- Q3 uses DATEDIFF (SQL Server syntax; MySQL: DATEDIFF(end, start)) and has not been run on a live SQL Server here.
-- Column names match the Excel sample file and the DAX measures in the Power BI guide.

DROP TABLE IF EXISTS Resources;
DROP TABLE IF EXISTS Monthly_Progress;
DROP TABLE IF EXISTS Tasks;
DROP TABLE IF EXISTS Contractors;
DROP TABLE IF EXISTS Projects;

CREATE TABLE Projects (
  ProjectID      VARCHAR(10) PRIMARY KEY,
  ProjectName    VARCHAR(100) NOT NULL,
  Location       VARCHAR(60),
  TotalBudget    DECIMAL(15,2) NOT NULL,
  StartDate      DATE NOT NULL,
  EndDate        DATE NOT NULL,
  ProjectManager VARCHAR(60),
  Latitude       DECIMAL(9,6),
  Longitude      DECIMAL(9,6)
);
CREATE TABLE Contractors (
  ContractorID   VARCHAR(10) PRIMARY KEY,
  ContractorName VARCHAR(100) NOT NULL,
  Trade          VARCHAR(40),
  QualityRating  DECIMAL(3,1)
);
CREATE TABLE Tasks (
  TaskID          VARCHAR(10) PRIMARY KEY,
  ProjectID       VARCHAR(10) NOT NULL REFERENCES Projects(ProjectID),
  TaskName        VARCHAR(120) NOT NULL,
  Phase           VARCHAR(40),
  ContractorID    VARCHAR(10) NOT NULL REFERENCES Contractors(ContractorID),
  PlannedStart    DATE NOT NULL,
  PlannedFinish   DATE NOT NULL,
  ActualStart     DATE NULL,
  ActualFinish    DATE NULL,
  PercentComplete DECIMAL(5,2) NOT NULL,   -- 0 to 1
  PlannedCost     DECIMAL(15,2) NOT NULL,
  ActualCost      DECIMAL(15,2) NOT NULL,
  Status          VARCHAR(20) NOT NULL     -- Not Started / In Progress / Delayed / Completed
);
CREATE TABLE Monthly_Progress (
  ProjectID       VARCHAR(10) NOT NULL REFERENCES Projects(ProjectID),
  MonthEnd        DATE NOT NULL,
  PlannedCumPct   DECIMAL(6,4) NOT NULL,
  ActualCumPct    DECIMAL(6,4) NULL,
  PRIMARY KEY (ProjectID, MonthEnd)
);
CREATE TABLE Resources (
  ProjectID    VARCHAR(10) PRIMARY KEY REFERENCES Projects(ProjectID),
  LabourPct    INT, EquipmentPct INT, MachinesPct INT
);

-- ---------- Sample data ----------
INSERT INTO Projects (ProjectID, ProjectName, Location, TotalBudget, StartDate, EndDate, ProjectManager, Latitude, Longitude) VALUES ('P01', 'Skyline Residential Tower', 'Noida', 180000000, '2026-01-05', '2027-06-30', 'Rohit Verma', 28.5355, 77.391);
INSERT INTO Projects (ProjectID, ProjectName, Location, TotalBudget, StartDate, EndDate, ProjectManager, Latitude, Longitude) VALUES ('P02', 'Metro Mall Phase-2', 'Gurugram', 120000000, '2026-02-02', '2027-03-31', 'Neha Kapoor', 28.4595, 77.0266);
INSERT INTO Projects (ProjectID, ProjectName, Location, TotalBudget, StartDate, EndDate, ProjectManager, Latitude, Longitude) VALUES ('P03', 'Greenfield Warehouse Hub', 'Ghaziabad', 65000000, '2026-03-02', '2026-12-31', 'Amit Sharma', 28.6692, 77.4538);
INSERT INTO Projects (ProjectID, ProjectName, Location, TotalBudget, StartDate, EndDate, ProjectManager, Latitude, Longitude) VALUES ('P04', 'City Hospital Annexe', 'Lucknow', 90000000, '2026-04-06', '2027-05-15', 'Priya Singh', 26.8467, 80.9462);
INSERT INTO Projects (ProjectID, ProjectName, Location, TotalBudget, StartDate, EndDate, ProjectManager, Latitude, Longitude) VALUES ('P05', 'Highway Link Road', 'Meerut', 150000000, '2025-11-03', '2026-09-15', 'Sanjay Gupta', 28.9845, 77.7064);
INSERT INTO Projects (ProjectID, ProjectName, Location, TotalBudget, StartDate, EndDate, ProjectManager, Latitude, Longitude) VALUES ('P06', 'Riverside Bridge', 'Agra', 85000000, '2025-12-01', '2026-08-31', 'Kavita Rao', 27.1767, 78.0081);
INSERT INTO Projects (ProjectID, ProjectName, Location, TotalBudget, StartDate, EndDate, ProjectManager, Latitude, Longitude) VALUES ('P07', 'Tech Park Block-B', 'Noida', 110000000, '2026-05-04', '2027-08-31', 'Vikram Joshi', 28.57, 77.32);
INSERT INTO Projects (ProjectID, ProjectName, Location, TotalBudget, StartDate, EndDate, ProjectManager, Latitude, Longitude) VALUES ('P08', 'Community School Complex', 'Kanpur', 45000000, '2026-06-01', '2027-02-28', 'Anita Desai', 26.4499, 80.3319);
INSERT INTO Contractors (ContractorID, ContractorName, Trade, QualityRating) VALUES ('C01', 'Shakti Civil Works', 'Civil', 4.2);
INSERT INTO Contractors (ContractorID, ContractorName, Trade, QualityRating) VALUES ('C02', 'BuildRight Infra', 'Civil', 3.6);
INSERT INTO Contractors (ContractorID, ContractorName, Trade, QualityRating) VALUES ('C03', 'PowerGrid Electricals', 'Electrical', 4.5);
INSERT INTO Contractors (ContractorID, ContractorName, Trade, QualityRating) VALUES ('C04', 'AquaFlow Plumbing', 'Plumbing', 3.8);
INSERT INTO Contractors (ContractorID, ContractorName, Trade, QualityRating) VALUES ('C05', 'SteelCraft Structures', 'Structural', 3.3);
INSERT INTO Contractors (ContractorID, ContractorName, Trade, QualityRating) VALUES ('C06', 'FinishPro Interiors', 'Finishing', 4.0);
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T001', 'P01', 'Site Prep - Part 1', 'Site Prep', 'C01', '2026-01-05', '2026-01-18', '2026-01-05', '2026-01-23', 1.0, 4140000, 4196000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T002', 'P01', 'Site Prep - Part 2', 'Site Prep', 'C01', '2026-01-18', '2026-02-01', '2026-01-18', '2026-01-29', 1.0, 4140000, 4436000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T003', 'P01', 'Foundation - Part 1', 'Foundation', 'C02', '2026-02-01', '2026-03-13', '2026-02-01', '2026-03-23', 1.0, 12420000, 13259000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T004', 'P01', 'Foundation - Part 2', 'Foundation', 'C02', '2026-03-13', '2026-04-23', '2026-03-14', '2026-05-13', 1.0, 12420000, 13671000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T005', 'P01', 'Structure - Part 1', 'Structure', 'C05', '2026-04-23', '2026-07-13', '2026-04-24', '2026-08-07', 1.0, 24840000, 29329000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T006', 'P01', 'Structure - Part 2', 'Structure', 'C05', '2026-07-13', '2026-10-02', '2026-07-16', '2026-10-18', 1.0, 24840000, 28821000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T007', 'P01', 'Electrical - Part 1', 'Electrical', 'C03', '2026-10-02', '2026-11-12', '2026-10-08', NULL, 0.96, 12420000, 12116000, 'Delayed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T008', 'P01', 'Electrical - Part 2', 'Electrical', 'C03', '2026-11-12', '2026-12-22', '2026-11-13', NULL, 0.37, 12420000, 4593000, 'In Progress');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T009', 'P01', 'Plumbing - Part 1', 'Plumbing', 'C04', '2026-12-22', '2027-01-18', NULL, NULL, 0.0, 8280000, 0, 'Not Started');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T010', 'P01', 'Plumbing - Part 2', 'Plumbing', 'C04', '2027-01-18', '2027-02-14', NULL, NULL, 0.0, 8280000, 0, 'Not Started');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T011', 'P01', 'Finishing - Part 1', 'Finishing', 'C06', '2027-02-14', '2027-04-23', NULL, NULL, 0.0, 20700000, 0, 'Not Started');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T012', 'P01', 'Finishing - Part 2', 'Finishing', 'C06', '2027-04-23', '2027-06-30', NULL, NULL, 0.0, 20700000, 0, 'Not Started');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T013', 'P02', 'Site Prep - Part 1', 'Site Prep', 'C01', '2026-02-02', '2026-02-12', '2026-02-07', '2026-02-23', 1.0, 2760000, 2881000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T014', 'P02', 'Site Prep - Part 2', 'Site Prep', 'C01', '2026-02-12', '2026-02-23', '2026-02-15', '2026-02-22', 1.0, 2760000, 2885000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T015', 'P02', 'Foundation - Part 1', 'Foundation', 'C02', '2026-02-23', '2026-03-26', '2026-02-27', '2026-04-03', 1.0, 8280000, 9345000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T016', 'P02', 'Foundation - Part 2', 'Foundation', 'C02', '2026-03-26', '2026-04-27', '2026-03-26', '2026-05-01', 1.0, 8280000, 9527000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T017', 'P02', 'Structure - Part 1', 'Structure', 'C05', '2026-04-27', '2026-06-29', '2026-05-03', '2026-08-06', 1.0, 16560000, 19088000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T018', 'P02', 'Structure - Part 2', 'Structure', 'C05', '2026-06-29', '2026-09-01', '2026-07-01', '2026-10-10', 1.0, 16560000, 19527000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T019', 'P02', 'Electrical - Part 1', 'Electrical', 'C03', '2026-09-01', '2026-10-02', '2026-09-02', '2026-10-10', 1.0, 8280000, 7997000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T020', 'P02', 'Electrical - Part 2', 'Electrical', 'C03', '2026-10-02', '2026-11-03', '2026-10-07', '2026-11-02', 1.0, 8280000, 8203000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T021', 'P02', 'Plumbing - Part 1', 'Plumbing', 'C04', '2026-11-03', '2026-11-24', '2026-11-08', NULL, 0.83, 5520000, 4733000, 'Delayed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T022', 'P02', 'Plumbing - Part 2', 'Plumbing', 'C04', '2026-11-24', '2026-12-15', '2026-11-26', NULL, 0.12, 5520000, 737000, 'In Progress');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T023', 'P02', 'Finishing - Part 1', 'Finishing', 'C06', '2026-12-15', '2027-02-06', NULL, NULL, 0.0, 13800000, 0, 'Not Started');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T024', 'P02', 'Finishing - Part 2', 'Finishing', 'C06', '2027-02-06', '2027-03-31', NULL, NULL, 0.0, 13800000, 0, 'Not Started');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T025', 'P03', 'Site Prep - Part 1', 'Site Prep', 'C01', '2026-03-02', '2026-03-09', '2026-03-03', '2026-03-07', 1.0, 1495000, 1602000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T026', 'P03', 'Site Prep - Part 2', 'Site Prep', 'C01', '2026-03-09', '2026-03-17', '2026-03-09', '2026-03-21', 1.0, 1495000, 1609000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T027', 'P03', 'Foundation - Part 1', 'Foundation', 'C02', '2026-03-17', '2026-04-09', '2026-03-22', '2026-04-16', 1.0, 4485000, 4879000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T028', 'P03', 'Foundation - Part 2', 'Foundation', 'C02', '2026-04-09', '2026-05-01', '2026-04-14', '2026-05-12', 1.0, 4485000, 4844000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T029', 'P03', 'Structure - Part 1', 'Structure', 'C05', '2026-05-01', '2026-06-16', '2026-05-06', '2026-06-19', 1.0, 8970000, 10678000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T030', 'P03', 'Structure - Part 2', 'Structure', 'C05', '2026-06-16', '2026-08-01', '2026-06-20', '2026-08-06', 1.0, 8970000, 10121000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T031', 'P03', 'Electrical - Part 1', 'Electrical', 'C03', '2026-08-01', '2026-08-23', '2026-08-03', '2026-08-21', 1.0, 4485000, 4481000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T032', 'P03', 'Electrical - Part 2', 'Electrical', 'C03', '2026-08-23', '2026-09-15', '2026-08-27', '2026-09-27', 1.0, 4485000, 4215000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T033', 'P03', 'Plumbing - Part 1', 'Plumbing', 'C04', '2026-09-15', '2026-09-30', '2026-09-15', '2026-10-06', 1.0, 2990000, 3112000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T034', 'P03', 'Plumbing - Part 2', 'Plumbing', 'C04', '2026-09-30', '2026-10-16', '2026-10-05', NULL, 0.83, 2990000, 2610000, 'Delayed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T035', 'P03', 'Finishing - Part 1', 'Finishing', 'C06', '2026-10-16', '2026-11-23', '2026-10-19', NULL, 0.88, 7475000, 6707000, 'Delayed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T036', 'P03', 'Finishing - Part 2', 'Finishing', 'C06', '2026-11-23', '2026-12-31', '2026-11-25', NULL, 0.1, 7475000, 791000, 'In Progress');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T037', 'P04', 'Site Prep - Part 1', 'Site Prep', 'C01', '2026-04-06', '2026-04-16', '2026-04-06', '2026-04-16', 1.0, 2070000, 2192000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T038', 'P04', 'Site Prep - Part 2', 'Site Prep', 'C01', '2026-04-16', '2026-04-26', '2026-04-18', '2026-04-27', 1.0, 2070000, 2190000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T039', 'P04', 'Foundation - Part 1', 'Foundation', 'C02', '2026-04-26', '2026-05-26', '2026-04-28', '2026-06-05', 1.0, 6210000, 7060000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T040', 'P04', 'Foundation - Part 2', 'Foundation', 'C02', '2026-05-26', '2026-06-25', '2026-05-31', '2026-06-30', 1.0, 6210000, 7283000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T041', 'P04', 'Structure - Part 1', 'Structure', 'C05', '2026-06-25', '2026-08-25', '2026-06-29', '2026-09-07', 1.0, 12420000, 14289000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T042', 'P04', 'Structure - Part 2', 'Structure', 'C05', '2026-08-25', '2026-10-25', '2026-08-27', NULL, 0.85, 12420000, 12555000, 'Delayed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T043', 'P04', 'Electrical - Part 1', 'Electrical', 'C03', '2026-10-25', '2026-11-24', '2026-10-26', NULL, 0.95, 6210000, 5581000, 'Delayed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T044', 'P04', 'Electrical - Part 2', 'Electrical', 'C03', '2026-11-24', '2026-12-24', '2026-11-28', NULL, 0.1, 6210000, 636000, 'In Progress');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T045', 'P04', 'Plumbing - Part 1', 'Plumbing', 'C04', '2026-12-24', '2027-01-13', NULL, NULL, 0.0, 4140000, 0, 'Not Started');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T046', 'P04', 'Plumbing - Part 2', 'Plumbing', 'C04', '2027-01-13', '2027-02-03', NULL, NULL, 0.0, 4140000, 0, 'Not Started');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T047', 'P04', 'Finishing - Part 1', 'Finishing', 'C06', '2027-02-03', '2027-03-25', NULL, NULL, 0.0, 10350000, 0, 'Not Started');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T048', 'P04', 'Finishing - Part 2', 'Finishing', 'C06', '2027-03-25', '2027-05-15', NULL, NULL, 0.0, 10350000, 0, 'Not Started');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T049', 'P05', 'Site Prep - Part 1', 'Site Prep', 'C01', '2025-11-03', '2025-11-10', '2025-11-04', '2025-11-13', 1.0, 3450000, 3704000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T050', 'P05', 'Site Prep - Part 2', 'Site Prep', 'C01', '2025-11-10', '2025-11-18', '2025-11-10', '2025-11-30', 1.0, 3450000, 3701000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T051', 'P05', 'Foundation - Part 1', 'Foundation', 'C02', '2025-11-18', '2025-12-12', '2025-11-22', '2025-12-13', 1.0, 10350000, 11161000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T052', 'P05', 'Foundation - Part 2', 'Foundation', 'C02', '2025-12-12', '2026-01-05', '2025-12-16', '2026-01-07', 1.0, 10350000, 11320000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T053', 'P05', 'Structure - Part 1', 'Structure', 'C05', '2026-01-05', '2026-02-21', '2026-01-08', '2026-02-21', 1.0, 20700000, 23029000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T054', 'P05', 'Structure - Part 2', 'Structure', 'C05', '2026-02-21', '2026-04-10', '2026-02-27', '2026-05-04', 1.0, 20700000, 24432000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T055', 'P05', 'Electrical - Part 1', 'Electrical', 'C03', '2026-04-10', '2026-05-03', '2026-04-12', '2026-04-29', 1.0, 10350000, 9740000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T056', 'P05', 'Electrical - Part 2', 'Electrical', 'C03', '2026-05-03', '2026-05-27', '2026-05-05', '2026-06-07', 1.0, 10350000, 10548000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T057', 'P05', 'Plumbing - Part 1', 'Plumbing', 'C04', '2026-05-27', '2026-06-12', '2026-05-28', '2026-06-17', 1.0, 6900000, 7394000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T058', 'P05', 'Plumbing - Part 2', 'Plumbing', 'C04', '2026-06-12', '2026-06-28', '2026-06-16', '2026-07-11', 1.0, 6900000, 7116000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T059', 'P05', 'Finishing - Part 1', 'Finishing', 'C06', '2026-06-28', '2026-08-06', '2026-06-28', '2026-08-15', 1.0, 17250000, 17495000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T060', 'P05', 'Finishing - Part 2', 'Finishing', 'C06', '2026-08-06', '2026-09-15', '2026-08-07', '2026-09-23', 1.0, 17250000, 17507000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T061', 'P06', 'Site Prep - Part 1', 'Site Prep', 'C01', '2025-12-01', '2025-12-07', '2025-12-03', '2025-12-05', 1.0, 1955000, 1964000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T062', 'P06', 'Site Prep - Part 2', 'Site Prep', 'C01', '2025-12-07', '2025-12-14', '2025-12-12', '2025-12-13', 1.0, 1955000, 2041000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T063', 'P06', 'Foundation - Part 1', 'Foundation', 'C02', '2025-12-14', '2026-01-04', '2025-12-19', '2026-01-16', 1.0, 5865000, 6400000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T064', 'P06', 'Foundation - Part 2', 'Foundation', 'C02', '2026-01-04', '2026-01-24', '2026-01-07', '2026-01-27', 1.0, 5865000, 6302000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T065', 'P06', 'Structure - Part 1', 'Structure', 'C05', '2026-01-24', '2026-03-06', '2026-01-26', '2026-03-26', 1.0, 11730000, 13579000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T066', 'P06', 'Structure - Part 2', 'Structure', 'C05', '2026-03-06', '2026-04-16', '2026-03-11', '2026-04-22', 1.0, 11730000, 13414000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T067', 'P06', 'Electrical - Part 1', 'Electrical', 'C03', '2026-04-16', '2026-05-06', '2026-04-21', '2026-05-06', 1.0, 5865000, 5495000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T068', 'P06', 'Electrical - Part 2', 'Electrical', 'C03', '2026-05-06', '2026-05-27', '2026-05-12', '2026-05-27', 1.0, 5865000, 5603000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T069', 'P06', 'Plumbing - Part 1', 'Plumbing', 'C04', '2026-05-27', '2026-06-10', '2026-05-30', '2026-06-09', 1.0, 3910000, 4081000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T070', 'P06', 'Plumbing - Part 2', 'Plumbing', 'C04', '2026-06-10', '2026-06-23', '2026-06-13', '2026-06-22', 1.0, 3910000, 4277000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T071', 'P06', 'Finishing - Part 1', 'Finishing', 'C06', '2026-06-23', '2026-07-27', '2026-06-26', '2026-07-27', 1.0, 9775000, 9429000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T072', 'P06', 'Finishing - Part 2', 'Finishing', 'C06', '2026-07-27', '2026-08-31', '2026-08-02', '2026-08-28', 1.0, 9775000, 10336000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T073', 'P07', 'Site Prep - Part 1', 'Site Prep', 'C01', '2026-05-04', '2026-05-16', '2026-05-10', '2026-05-20', 1.0, 2530000, 2543000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T074', 'P07', 'Site Prep - Part 2', 'Site Prep', 'C01', '2026-05-16', '2026-05-28', '2026-05-17', '2026-05-29', 1.0, 2530000, 2670000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T075', 'P07', 'Foundation - Part 1', 'Foundation', 'C02', '2026-05-28', '2026-07-03', '2026-05-29', '2026-07-12', 1.0, 7590000, 8078000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T076', 'P07', 'Foundation - Part 2', 'Foundation', 'C02', '2026-07-03', '2026-08-08', '2026-07-09', '2026-09-16', 1.0, 7590000, 8231000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T077', 'P07', 'Structure - Part 1', 'Structure', 'C05', '2026-08-08', '2026-10-20', '2026-08-13', NULL, 0.77, 15180000, 14057000, 'Delayed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T078', 'P07', 'Structure - Part 2', 'Structure', 'C05', '2026-10-20', '2027-01-01', '2026-10-24', NULL, 0.45, 15180000, 7983000, 'In Progress');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T079', 'P07', 'Electrical - Part 1', 'Electrical', 'C03', '2027-01-01', '2027-02-06', NULL, NULL, 0.0, 7590000, 0, 'Not Started');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T080', 'P07', 'Electrical - Part 2', 'Electrical', 'C03', '2027-02-06', '2027-03-14', NULL, NULL, 0.0, 7590000, 0, 'Not Started');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T081', 'P07', 'Plumbing - Part 1', 'Plumbing', 'C04', '2027-03-14', '2027-04-07', NULL, NULL, 0.0, 5060000, 0, 'Not Started');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T082', 'P07', 'Plumbing - Part 2', 'Plumbing', 'C04', '2027-04-07', '2027-05-02', NULL, NULL, 0.0, 5060000, 0, 'Not Started');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T083', 'P07', 'Finishing - Part 1', 'Finishing', 'C06', '2027-05-02', '2027-07-01', NULL, NULL, 0.0, 12650000, 0, 'Not Started');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T084', 'P07', 'Finishing - Part 2', 'Finishing', 'C06', '2027-07-01', '2027-08-31', NULL, NULL, 0.0, 12650000, 0, 'Not Started');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T085', 'P08', 'Site Prep - Part 1', 'Site Prep', 'C01', '2026-06-01', '2026-06-07', '2026-06-07', '2026-06-19', 1.0, 1035000, 1109000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T086', 'P08', 'Site Prep - Part 2', 'Site Prep', 'C01', '2026-06-07', '2026-06-14', '2026-06-12', '2026-06-22', 1.0, 1035000, 1117000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T087', 'P08', 'Foundation - Part 1', 'Foundation', 'C02', '2026-06-14', '2026-07-05', '2026-06-18', '2026-07-11', 1.0, 3105000, 3596000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T088', 'P08', 'Foundation - Part 2', 'Foundation', 'C02', '2026-07-05', '2026-07-25', '2026-07-09', '2026-07-24', 1.0, 3105000, 3450000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T089', 'P08', 'Structure - Part 1', 'Structure', 'C05', '2026-07-25', '2026-09-04', '2026-07-29', '2026-09-16', 1.0, 6210000, 7350000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T090', 'P08', 'Structure - Part 2', 'Structure', 'C05', '2026-09-04', '2026-10-15', '2026-09-09', NULL, 0.77, 6210000, 5618000, 'Delayed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T091', 'P08', 'Electrical - Part 1', 'Electrical', 'C03', '2026-10-15', '2026-11-04', '2026-10-18', NULL, 0.91, 3105000, 2667000, 'Delayed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T092', 'P08', 'Electrical - Part 2', 'Electrical', 'C03', '2026-11-04', '2026-11-24', '2026-11-07', '2026-12-01', 1.0, 3105000, 3173000, 'Completed');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T093', 'P08', 'Plumbing - Part 1', 'Plumbing', 'C04', '2026-11-24', '2026-12-08', '2026-11-24', NULL, 0.2, 2070000, 437000, 'In Progress');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T094', 'P08', 'Plumbing - Part 2', 'Plumbing', 'C04', '2026-12-08', '2026-12-22', NULL, NULL, 0.0, 2070000, 0, 'Not Started');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T095', 'P08', 'Finishing - Part 1', 'Finishing', 'C06', '2026-12-22', '2027-01-25', NULL, NULL, 0.0, 5175000, 0, 'Not Started');
INSERT INTO Tasks (TaskID, ProjectID, TaskName, Phase, ContractorID, PlannedStart, PlannedFinish, ActualStart, ActualFinish, PercentComplete, PlannedCost, ActualCost, Status) VALUES ('T096', 'P08', 'Finishing - Part 2', 'Finishing', 'C06', '2027-01-25', '2027-02-28', NULL, NULL, 0.0, 5175000, 0, 'Not Started');
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P01', '2026-01-31', 0.0041, 0.0039);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P01', '2026-02-28', 0.0114, 0.0107);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P01', '2026-03-31', 0.025, 0.0237);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P01', '2026-04-30', 0.0474, 0.0432);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P01', '2026-05-31', 0.0855, 0.0802);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P01', '2026-06-30', 0.1437, 0.1327);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P01', '2026-07-31', 0.2326, 0.22);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P01', '2026-08-31', 0.3522, 0.3315);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P01', '2026-09-30', 0.4883, 0.4607);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P01', '2026-10-31', 0.6305, 0.5936);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P01', '2026-11-30', 0.7501, 0.6911);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P01', '2026-12-31', 0.8441, NULL);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P01', '2027-01-31', 0.9081, NULL);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P01', '2027-02-28', 0.9456, NULL);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P01', '2027-03-31', 0.9713, NULL);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P01', '2027-04-30', 0.9861, NULL);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P01', '2027-05-31', 0.995, NULL);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P01', '2027-06-30', 1.0, NULL);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P02', '2026-02-28', 0.0057, 0.0051);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P02', '2026-03-31', 0.0189, 0.0164);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P02', '2026-04-30', 0.0442, 0.0395);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P02', '2026-05-31', 0.094, 0.0839);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P02', '2026-06-30', 0.1792, 0.1559);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P02', '2026-07-31', 0.3166, 0.2821);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P02', '2026-08-31', 0.494, 0.434);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P02', '2026-09-30', 0.6676, 0.5829);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P02', '2026-10-31', 0.8098, 0.721);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P02', '2026-11-30', 0.8994, 0.7828);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P02', '2026-12-31', 0.9523, NULL);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P02', '2027-01-31', 0.9799, NULL);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P02', '2027-02-28', 0.9927, NULL);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P02', '2027-03-31', 1.0, NULL);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P03', '2026-03-31', 0.0106, 0.01);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P03', '2026-04-30', 0.0386, 0.0366);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P03', '2026-05-31', 0.1099, 0.1048);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P03', '2026-06-30', 0.2554, 0.2488);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P03', '2026-07-31', 0.4917, 0.4808);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P03', '2026-08-31', 0.7316, 0.6961);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P03', '2026-09-30', 0.8831, 0.8526);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P03', '2026-10-31', 0.9584, 0.9164);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P03', '2026-11-30', 0.9882, 0.9669);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P03', '2026-12-31', 1.0, NULL);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P04', '2026-04-30', 0.0054, 0.0049);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P04', '2026-05-31', 0.0192, 0.0176);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P04', '2026-06-30', 0.0463, 0.041);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P04', '2026-07-31', 0.101, 0.0926);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P04', '2026-08-31', 0.2, 0.1777);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P04', '2026-09-30', 0.348, 0.319);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P04', '2026-10-31', 0.5376, 0.4793);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P04', '2026-11-30', 0.712, 0.6307);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P04', '2026-12-31', 0.8446, NULL);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P04', '2027-01-31', 0.9245, NULL);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P04', '2027-02-28', 0.9639, NULL);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P04', '2027-03-31', 0.9864, NULL);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P04', '2027-04-30', 0.997, NULL);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P04', '2027-05-31', 1.0, NULL);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P05', '2025-11-30', 0.009, 0.0086);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P05', '2025-12-31', 0.0343, 0.0326);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P05', '2026-01-31', 0.0958, 0.091);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P05', '2026-02-28', 0.2107, 0.2002);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P05', '2026-03-31', 0.4205, 0.3995);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P05', '2026-04-30', 0.6552, 0.6225);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P05', '2026-05-31', 0.8385, 0.803);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P05', '2026-06-30', 0.9343, 0.9058);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P05', '2026-07-31', 0.9783, 0.9605);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P05', '2026-08-31', 0.9959, 0.99);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P05', '2026-09-30', 1.0, 1.0);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P06', '2025-12-31', 0.0133, 0.0124);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P06', '2026-01-31', 0.0532, 0.0495);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P06', '2026-02-28', 0.1446, 0.1344);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P06', '2026-03-31', 0.3513, 0.3268);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P06', '2026-04-30', 0.6228, 0.5792);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P06', '2026-05-31', 0.8407, 0.7912);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P06', '2026-06-30', 0.9447, 0.9071);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P06', '2026-07-31', 0.986, 0.9664);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P06', '2026-08-31', 1.0, 1.0);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P07', '2026-05-31', 0.005, 0.0049);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P07', '2026-06-30', 0.0149, 0.0146);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P07', '2026-07-31', 0.0336, 0.0323);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P07', '2026-08-31', 0.0672, 0.0647);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P07', '2026-09-30', 0.1226, 0.1185);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P07', '2026-10-31', 0.2135, 0.2063);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P07', '2026-11-30', 0.3383, 0.3255);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P07', '2026-12-31', 0.4948, NULL);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P07', '2027-01-31', 0.6522, NULL);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P07', '2027-02-28', 0.7719, NULL);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P07', '2027-03-31', 0.8677, NULL);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P07', '2027-04-30', 0.9269, NULL);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P07', '2027-05-31', 0.9631, NULL);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P07', '2027-06-30', 0.9828, NULL);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P07', '2027-07-31', 0.994, NULL);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P07', '2027-08-31', 1.0, NULL);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P08', '2026-06-30', 0.0127, 0.0117);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P08', '2026-07-31', 0.0516, 0.0484);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P08', '2026-08-31', 0.1559, 0.1491);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P08', '2026-09-30', 0.3637, 0.3443);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P08', '2026-10-31', 0.6449, 0.616);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P08', '2026-11-30', 0.8491, 0.8018);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P08', '2026-12-31', 0.9504, NULL);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P08', '2027-01-31', 0.988, NULL);
INSERT INTO Monthly_Progress (ProjectID, MonthEnd, PlannedCumPct, ActualCumPct) VALUES ('P08', '2027-02-28', 1.0, NULL);
INSERT INTO Resources (ProjectID, LabourPct, EquipmentPct, MachinesPct) VALUES ('P01', 71, 80, 83);
INSERT INTO Resources (ProjectID, LabourPct, EquipmentPct, MachinesPct) VALUES ('P02', 88, 55, 67);
INSERT INTO Resources (ProjectID, LabourPct, EquipmentPct, MachinesPct) VALUES ('P03', 71, 68, 75);
INSERT INTO Resources (ProjectID, LabourPct, EquipmentPct, MachinesPct) VALUES ('P04', 87, 75, 77);
INSERT INTO Resources (ProjectID, LabourPct, EquipmentPct, MachinesPct) VALUES ('P07', 76, 83, 61);
INSERT INTO Resources (ProjectID, LabourPct, EquipmentPct, MachinesPct) VALUES ('P08', 78, 85, 58);

-- =====================================================================
-- Part 2: analysis queries
-- =====================================================================

-- Q1. Budget vs Actual cost per project (Earned Value, CPI, cost variance)
SELECT p.ProjectID, p.ProjectName,
       p.TotalBudget,
       SUM(t.PlannedCost)                         AS PlannedCost,
       SUM(t.ActualCost)                          AS ActualCost,
       SUM(t.PlannedCost * t.PercentComplete)     AS EarnedValue,
       SUM(t.PlannedCost * t.PercentComplete) - SUM(t.ActualCost)                 AS CostVariance,   -- negative = over cost
       CASE WHEN SUM(t.ActualCost) = 0 THEN NULL
            ELSE SUM(t.PlannedCost * t.PercentComplete) * 1.0 / SUM(t.ActualCost) END AS CPI,
       SUM(t.ActualCost) * 1.0 / p.TotalBudget    AS BudgetUsedPct
FROM Projects p
JOIN Tasks t ON t.ProjectID = p.ProjectID
GROUP BY p.ProjectID, p.ProjectName, p.TotalBudget
ORDER BY p.ProjectID;

-- Q2. Budget vs Actual by phase
SELECT Phase,
       SUM(PlannedCost) AS PlannedCost,
       SUM(ActualCost)  AS ActualCost
FROM Tasks
GROUP BY Phase
ORDER BY SUM(PlannedCost) DESC;

-- Q3. Delayed tasks with delay days (status date 2026-11-27; use GETDATE() for live data)   [T-SQL]
SELECT t.TaskID, t.TaskName, p.ProjectName, c.ContractorName, t.PlannedFinish, t.PercentComplete,
       CASE WHEN DATEDIFF(day, t.PlannedFinish, COALESCE(t.ActualFinish, '2026-11-27')) > 0
            THEN DATEDIFF(day, t.PlannedFinish, COALESCE(t.ActualFinish, '2026-11-27')) ELSE 0 END AS DelayDays
FROM Tasks t
JOIN Projects p    ON p.ProjectID = t.ProjectID
JOIN Contractors c ON c.ContractorID = t.ContractorID
WHERE t.Status = 'Delayed'
ORDER BY DelayDays DESC;

-- Q4. Contractor-wise performance (tasks, delayed %, CPI, on-time %, score)
SELECT c.ContractorName, c.Trade, c.QualityRating,
       COUNT(*)                                                        AS Tasks,
       SUM(CASE WHEN t.Status = 'Delayed' THEN 1 ELSE 0 END)           AS DelayedTasks,
       SUM(t.PlannedCost * t.PercentComplete) * 1.0 / NULLIF(SUM(t.ActualCost), 0) AS CPI,
       SUM(CASE WHEN t.Status = 'Completed' AND t.ActualFinish <= t.PlannedFinish THEN 1 ELSE 0 END) * 1.0
         / NULLIF(SUM(CASE WHEN t.Status = 'Completed' THEN 1 ELSE 0 END), 0) AS OnTimePct
FROM Contractors c
JOIN Tasks t ON t.ContractorID = c.ContractorID
GROUP BY c.ContractorID, c.ContractorName, c.Trade, c.QualityRating
ORDER BY CPI DESC;

-- Q5. S-curve data: budget-weighted portfolio progress by month (planned vs actual)
SELECT m.MonthEnd,
       SUM(m.PlannedCumPct * p.TotalBudget) * 1.0 / SUM(p.TotalBudget) AS PlannedCumPct,
       SUM(m.ActualCumPct  * p.TotalBudget) * 1.0 / SUM(p.TotalBudget) AS ActualCumPct
FROM Monthly_Progress m
JOIN Projects p ON p.ProjectID = m.ProjectID
GROUP BY m.MonthEnd
ORDER BY m.MonthEnd;
-- Note: this simple version only averages projects that have a row for that month. The Node app additionally treats
-- "before start" as 0% and "after end" as 100% planned. For a single project, filter with WHERE m.ProjectID = 'P01'.
