// srv/hr-service.cds

using hr.db as db from '../db/schema';

// ─────────────────────────────────────────
// SERVICE: HRService
// Everything inside becomes an OData endpoint
// ─────────────────────────────────────────
// Only logged-in users can access this service
@requires: 'authenticated-user'
service HRService @(path: '/hr') {

// HR Admins can do everything with Departments
    @restrict: [
        { grant: '*',    to: 'HR_Admin'   },
        { grant: 'READ', to: 'HR_Viewer'  },
        { grant: 'READ', to: 'Employee'   }
    ]
    // Expose Departments — full CRUD for HR Admins
    entity Departments as projection on db.Departments;

// Tell CAP: "use THIS entity when navigating to Employees"
    
    // Expose Employees — full CRUD
    // Employees: Admins manage all, employees see own record
    @restrict: [
        { grant: '*',    to: 'HR_Admin'  },
        { grant: 'READ', to: 'HR_Viewer' },
        // Employee can READ only their OWN record
        { grant: 'READ', to: 'Employee', where: 'email = $user' }
    ]
    @cds.redirection.target: true
    entity Employees   as projection on db.Employees;

    // Expose LeaveRequests — full CRUD
    // Leave: Employees can create/read own requests; Admin approves
    @restrict: [
        { grant: '*',                  to: 'HR_Admin'  },
        { grant: ['READ','CREATE'],    to: 'Employee',
          where: 'employee.email = $user' }
    ]
    entity LeaveRequests as projection on db.LeaveRequests;

// EmployeeSummary is also based on Employees but is just a view
    // Since Employees is marked above, CAP knows NOT to use this one
    // Expose the View (read-only — no insert/update/delete)
    @readonly
    @cds.redirection.target: false
    entity EmployeeSummary as projection on db.EmployeeSummary;

    // CUSTOM ACTION: Approve a leave request
    // Actions = POST endpoints with custom logic
    // Only HR Admins can approve leave
    @requires: 'HR_Admin'
    action approveLeave(leaveID: UUID, comments: String) returns String;

    // CUSTOM FUNCTION: Get employees by department
    // Functions = GET endpoints (read-only)
    function getEmployeesByDept(deptID: UUID) returns array of Employees;

    
}

// Add these annotations to hr-service.cds

// ─── LIST PAGE for Employees ───
annotate HRService.Employees with @(
    UI: {
        // Columns shown in the list table
        LineItem: [
            { Value: firstName,             Label: 'First Name'  },
            { Value: lastName,              Label: 'Last Name'   },
            { Value: email,                 Label: 'Email'       },
            { Value: jobTitle,              Label: 'Job Title'   },
            { Value: department.name,       Label: 'Department'  },
            { Value: status,                Label: 'Status'      }
        ],

        // Header on the detail page
        HeaderInfo: {
            TypeName: 'Employee',
            TypeNamePlural: 'Employees',
            Title: { Value: firstName },
            Description: { Value: jobTitle }
        },

        // Sections on the detail/edit page
        FieldGroup#PersonalInfo: {
            Label: 'Personal Information',
            Data: [
                { Value: firstName  },
                { Value: lastName   },
                { Value: email      },
                { Value: phone      }
            ]
        },
        FieldGroup#JobInfo: {
            Label: 'Job Information',
            Data: [
                { Value: jobTitle   },
                { Value: department_ID, Label: 'Department' },
                { Value: hireDate   },
                { Value: salary     },
                { Value: status     }
            ]
        },
        Facets: [
            { $Type: 'UI.ReferenceFacet', Target: '@UI.FieldGroup#PersonalInfo', Label: 'Personal Info' },
            { $Type: 'UI.ReferenceFacet', Target: '@UI.FieldGroup#JobInfo',      Label: 'Job Info'      },
            { $Type: 'UI.ReferenceFacet', Target: 'leaveRequests/@UI.LineItem',  Label: 'Leave Requests'}
        ]
    }
);

