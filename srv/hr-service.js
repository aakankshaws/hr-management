// srv/hr-service.js

// 'cds' is the main CAP framework object
const cds = require('@sap/cds');

// This module EXTENDS the HRService defined in .cds file
module.exports = class HRService extends cds.ApplicationService {

    async init() {

        // Get references to our DB entities
        const { Employees, LeaveRequests, Departments } = this.entities;

        // ─────────────────────────────────────────
        // HOOK: Before INSERT on Employees
        // 'before' hooks run BEFORE the DB operation
        // ─────────────────────────────────────────
        this.before('CREATE', Employees, async (req) => {
            const { email, firstName, lastName } = req.data;

            // Validation: Email must be unique
            const existing = await SELECT.one.from(Employees)
                .where({ email });

            if (existing) {
                // req.error() stops the operation and returns HTTP 400
                return req.error(400, `Email ${email} is already registered`);
            }

            // Auto-set the full audit info
            console.log(`Creating employee: ${firstName} ${lastName}`);
        });

        // ─────────────────────────────────────────
        // HOOK: After READ on Employees
        // 'after' hooks run AFTER the DB operation
        // Great for enriching response data
        // ─────────────────────────────────────────
        this.after('READ', Employees, (employees) => {
            // Make sure we handle both single item and arrays
            const list = Array.isArray(employees) ? employees : [employees];

            list.forEach(emp => {
                if (emp) {
                    // Add a computed field to the response
                    emp.displayName = `${emp.firstName} ${emp.lastName}`;

                    // Mask salary for privacy (will refine with auth later)
                    // emp.salary = undefined;
                }
            });
        });

        // ─────────────────────────────────────────
        // HOOK: Before DELETE on Employees
        // Prevent deletion of active employees
        // ─────────────────────────────────────────
        this.before('DELETE', Employees, async (req) => {
            const id = req.params[0]?.ID || req.params[0];

            const employee = await SELECT.one.from(Employees)
                .where({ ID: id });

            if (employee?.status === 'Active') {
                return req.error(409,
                    'Cannot delete an active employee. Set status to Inactive first.'
                );
            }
        });

        // ─────────────────────────────────────────
        // CUSTOM ACTION: approveLeave
        // Triggered via POST /hr/approveLeave
        // ─────────────────────────────────────────
        this.on('approveLeave', async (req) => {
            const { leaveID, comments } = req.data;

            // Find the leave request
            const leave = await SELECT.one.from(LeaveRequests)
                .where({ ID: leaveID });

            if (!leave) {
                return req.error(404, `Leave request ${leaveID} not found`);
            }

            if (leave.status !== 'Pending') {
                return req.error(400, `Leave is already ${leave.status}`);
            }

            // Update the leave status
            await UPDATE(LeaveRequests)
                .set({
                    status: 'Approved',
                    approvedBy: req.user?.id || 'System'  // req.user from auth
                })
                .where({ ID: leaveID });

            // Update employee status
            await UPDATE(Employees)
                .set({ status: 'OnLeave' })
                .where({ ID: leave.employee_ID });

            return `Leave request approved successfully. ${comments ? 'Comments: ' + comments : ''}`;
        });

        // ─────────────────────────────────────────
        // CUSTOM FUNCTION: getEmployeesByDept
        // Triggered via GET /hr/getEmployeesByDept(deptID=...)
        // ─────────────────────────────────────────
        this.on('getEmployeesByDept', async (req) => {
            const { deptID } = req.data;

            const employees = await SELECT.from(Employees)
                .where({ department_ID: deptID, status: 'Active' })
                .orderBy('lastName');

            return employees;
        });

        // ─────────────────────────────────────────
        // COMPUTED: Auto-calculate leave days before save
        // ─────────────────────────────────────────
        this.before('CREATE', LeaveRequests, (req) => {
            const { startDate, endDate } = req.data;

            if (startDate && endDate) {
                const start = new Date(startDate);
                const end = new Date(endDate);
                const diffTime = Math.abs(end - start);
                const diffDays = Math.ceil(diffTime / (1000 * 60 * 60 * 24)) + 1;
                req.data.totalDays = diffDays;
            }
        });

        // Always call super.init() at the end!
        await super.init();
    }
}