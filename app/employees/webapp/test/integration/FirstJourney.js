sap.ui.define([
    "sap/ui/test/opaQunit",
    "./pages/JourneyRunner"
], function (opaTest, runner) {
    "use strict";

    function journey() {
        QUnit.module("First journey");

        opaTest("Start application", function (Given, When, Then) {
            Given.iStartMyApp();

            Then.onTheEmployeesList.iSeeThisPage();
            Then.onTheEmployeesList.onTable().iCheckColumns(6, {"firstName":{"header":"First Name"},"lastName":{"header":"Last Name"},"email":{"header":"Email"},"jobTitle":{"header":"Job Title"},"department/name":{"header":"Department"},"status":{"header":"Status"}});

        });


        opaTest("Navigate to ObjectPage", function (Given, When, Then) {
            // Note: this test will fail if the ListReport page doesn't show any data
            
            When.onTheEmployeesList.onFilterBar().iExecuteSearch();
            
            Then.onTheEmployeesList.onTable().iCheckRows();

            When.onTheEmployeesList.onTable().iPressRow(0);
            Then.onTheEmployeesObjectPage.iSeeThisPage();

        });

        opaTest("Teardown", function (Given, When, Then) { 
            // Cleanup
            Given.iTearDownMyApp();
        });
    }

    runner.run([journey]);
});