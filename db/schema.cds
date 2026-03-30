// db/schema.cds

// 'namespace' is like a package — keeps things organized
namespace hr.db;

// Import SAP's built-in types (like UUID, Date, etc.)
using { cuid, managed, sap.common.CodeList } from '@sap/cds/common';

// ─────────────────────────────────────────
// ENTITY: Department
// 'Entity' = a database table
// ─────────────────────────────────────────
entity Departments : cuid, managed {
    // 'cuid' auto-generates a UUID as the primary key (ID field)
    // 'managed' auto-adds: createdAt, createdBy, modifiedAt, modifiedBy

    name        : String(100) not null;   // Department name
    location    : String(100);            // Office location
    budget      : Decimal(15, 2);         // Budget in USD
    costCenter  : String(20);             // Cost center code

    // ASSOCIATION: One Department has many Employees
    // This is a "back-link" — defined for navigation
    employees   : Composition of many Employees on employees.department = $self;
}

// ─────────────────────────────────────────
// ENTITY: Employees
// ─────────────────────────────────────────
entity Employees : cuid, managed {
    firstName   : String(50) not null;
    lastName    : String(50) not null;
    email       : String(100) not null;
    phone       : String(20);
    jobTitle    : String(100);
    salary      : Decimal(12, 2);
    hireDate    : Date;
    status      : String(20) default 'Active'; // Active, Inactive, OnLeave

    // ASSOCIATION: Many Employees belong to one Department
    // 'department_ID' is the foreign key (auto-created by CAP)
    department  : Association to Departments;

    // ASSOCIATION: Manager is also an Employee (self-reference!)
    manager     : Association to Employees;

    // COMPOSITION: Employee "owns" their leave requests
    // Composition = child cannot exist without parent
    leaveRequests : Composition of many LeaveRequests on leaveRequests.employee = $self;
}

// ─────────────────────────────────────────
// ENTITY: LeaveRequests
// ─────────────────────────────────────────
entity LeaveRequests : cuid, managed {
    leaveType   : String(20);       // Annual, Sick, Maternity, etc.
    startDate   : Date not null;
    endDate     : Date not null;
    totalDays   : Integer;
    reason      : String(500);
    status      : String(20) default 'Pending'; // Pending, Approved, Rejected
    approvedBy  : String(100);      // Manager who approved

    // Association back to the Employee
    employee    : Association to Employees;
}

// ─────────────────────────────────────────
// VIEW: A virtual "computed" entity
// Like a SQL view — no separate table created
// ─────────────────────────────────────────
define view EmployeeSummary as
    select from Employees {
        ID,
        firstName || ' ' || lastName as fullName : String,
        email,
        jobTitle,
        department.name as departmentName,
        status
    };