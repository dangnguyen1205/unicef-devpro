({
    fnInit : function(component, event, helper) {
        helper.fnInit(component, event, helper);
    },

    handleSettings: function(component, event, helper) {
        var selected = component.get("v.selectedCaseFields") || [];
        component.set("v.selectedTempCaseFields", selected);
        component.set("v.isSettingsOpen", true);
    },

    loadMoreCases: function(component, event, helper) {
        helper.loadCaseData(component);
    },

    // thanhdang.nguyen Add Start 2026/01/08 [pagination]
    handlePageChange: function(component, event, helper) {
        const page = event.getParam('page');
        const batchSize = component.get("v.rowLimit");
        const offset = (page - 1) * batchSize;
        component.set("v.rowOffset", offset);
        component.set("v.currentPage", page);
        helper.loadCaseData(component);
    },
    // thanhdang.nguyen Add End 2026/01/08 [pagination]

    closeSettings: function(component, event, helper) {
        component.set("v.isSettingsOpen", false);
    },

    closeConfirm: function(component, event, helper) {
        component.set("v.isShowConfirm", false);
    },

    handleChangeType: function(component, event, helper) {
        component.set("v.attemptCount", "");
        component.set("v.selectedOwnerId", "");
        //component.set("v.selectedGroup", "");
        component.set("v.contactStatus", "");
    },

    handleSelectionChange: function(component, event, helper) {
        var selectedOptionsList = event.getParam("value");
        console.log("Options selected: '" + selectedOptionsList + "'");
    },

    fnCancel: function(component, event, helper) {
        $A.get("e.force:closeQuickAction").fire();
    },

    handleSettingsSave: function(component, event, helper) {

        let allFields = component.get("v.allCaseFields");
        //let selected = allFields.filter(f => f.checked).map(f => f.apiName);
        component.set("v.selectedCaseFields", component.get("v.selectedTempCaseFields"));

        component.set("v.rowOffset", 0);
        component.set("v.caseData", []);
        component.set("v.hasMoreData", true);
        component.set("v.cursor", null);
        component.set("v.currentPage", 1);

        helper.loadCaseColumns(component, event, helper);
        helper.loadCaseData(component, event, helper);

        component.set("v.isSettingsOpen", false);
    },

    handleNext: function(component, event, helper) {
        let selectedIds = component.get("v.selectedAgents") || [];
        let allAgents = component.get("v.allAgents") || [];

        // Build map: userId → userName
        let idToName = {};
        allAgents.forEach(opt => {
            idToName[opt.value] = opt.label;
        });

        // Build finalAgents [{ name, count }]
        let finalAgents = selectedIds.map(id => ({
            name: idToName[id],
            userId: id,
            count: 0 // default count
        }));

        component.set("v.finalAgents", finalAgents);
        helper.handleAssignToAgent(component, event, helper);
    },

    handleSelectAll: function (component, event, helper) {
        let selected = event.getSource().get("v.checked");
        let caseData = component.get("v.caseData");

        caseData.forEach(function (row) {
            row.isSelected = selected;
        });
        helper.handleAssignToAgent(component, event, helper);
        component.set("v.caseData", caseData);
    },

    handleRowSelection: function (component, event, helper) {
        let index = event.getSource().get("v.name");
        let caseData = component.get("v.caseData");
        caseData[index].isSelected = event.getSource().get("v.checked");

        // Check if all rows are selected
        let isAllSelected = caseData.every(row => row.isSelected === true);
        component.set("v.isCheckAll", isAllSelected);

        helper.handleAssignToAgent(component, event, helper);
        component.set("v.caseData", caseData);
    },



    handleSort: function (component, event, helper) {

        const field = event.currentTarget.getAttribute('data-field');
        const currentDir = component.get("v.sortDirection");
        const newDir = currentDir === 'asc' ? 'desc' : 'asc';

        component.set("v.sortedBy", field);
        component.set("v.sortDirection", newDir);

        component.set("v.rowOffset", 0);
        component.set("v.caseData", []);
        component.set("v.hasMoreData", true);
        component.set("v.cursor", null);
        component.set("v.currentPage", 1);
        // Re-fetch from Apex with sorting
        helper.loadCaseData(component, event, helper);
    },

    handleSearch: function (component, event, helper) {

        var startDate = component.get("v.startDate");
        var endDate = component.get("v.endDate");

        // Validate dates if both are not null
        if (startDate && endDate) {
            var start = new Date(startDate);
            var end = new Date(endDate);

            if (start > end) {
                return; // Stop execution
            }
        }

        component.set("v.rowOffset", 0);
        component.set("v.caseData", []);
        component.set("v.hasMoreData", true);
        component.set("v.cursor", null);
        component.set("v.currentPage", 1);
        // Re-fetch from Apex with sorting
        helper.loadCaseData(component, event, helper);
    },

    handleDelete: function (component, event, helper) {
        let recId = event.getSource().get("v.name");
        let selectedIds = component.get("v.selectedAgents") || [];
        let updatedAgents = selectedIds.filter(agentId => agentId != recId);
        component.set("v.selectedAgents", updatedAgents)
        let allAgents = component.get("v.allAgents") || [];

        // Build map: userId → userName
        let idToName = {};
        allAgents.forEach(opt => {
            idToName[opt.value] = opt.label;
        });

        // Build finalAgents [{ name, count }]
        let finalAgents = updatedAgents.map(id => ({
            name: idToName[id],
            userId: id,
            count: 0 // default count
        }));

        component.set("v.finalAgents", finalAgents);
        helper.handleAssignToAgent(component, event, helper);
    },


    handleSave: function (component, event, helper) {
        let caseData = component.get("v.caseData");
        let finalAgents = component.get("v.finalAgents");

        let selectedCases = caseData.filter(row => row.isSelected);
        let totalCases = selectedCases.length;
        let agentCount = finalAgents.length;

        if (agentCount === 0 || totalCases === 0) {
            helper.showToast("error", "No agents or no selected cases.");
            return;
        }

        let assignedTotal = 0;
        finalAgents.forEach(agent => assignedTotal +=  parseInt(agent.count));
        let isShowConfirm = component.get("v.isShowConfirm");
        if (assignedTotal > totalCases) {
            helper.showToast("error", "Total assigned cases exceed selected cases.");
            return;
        } else if (assignedTotal < totalCases && !isShowConfirm) {
            component.set("v.isShowConfirm", true);
            return;
        }

        // Distribute cases based on agent.count
        let assignments = [];
        let caseIndex = 0;

        finalAgents.forEach(agent => {
            for (let i = 0; i < agent.count; i++) {
                if (caseIndex < selectedCases.length) {
                    assignments.push({
                        caseId: selectedCases[caseIndex].Id,
                        agentId: agent.userId
                    });
                    caseIndex++;
                }
            }
        });

        // Call helper to invoke Apex
        helper.assignCasesToAgents(component, event, helper, assignments);

    }
})