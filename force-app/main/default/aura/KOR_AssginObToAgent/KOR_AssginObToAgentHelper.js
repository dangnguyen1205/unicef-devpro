({
	fnInit : function(component, event, helper) {
        var action = component.get("c.doInit");
        component.set("v.showSpinner", true);
        action.setParams({
            campaignId: component.get("v.recordId"),
        });
        action.setCallback(this, function(response) {
            if (response.getState() === "SUCCESS") {
                var result = response.getReturnValue();
                component.set("v.allCaseFields", result.fieldInfos);
                component.set("v.isCallBack", result.isCallBack);
                component.set("v.allAgents", result.userOptions);
                component.set("v.currentUserOptions", result.currentUserOptions);
                component.set("v.attemptCountOptions", result.attemptCountOptions);
                component.set("v.contactStatusOptions", result.contactStatusOptions);
                component.set("v.contactResultOptions", result.contactResultOptions);
                component.set("v.attemptCountLabel", result.attemptCountLabel);
                component.set("v.contactStatusLabel", result.contactStatusLabel);
                component.set("v.contactResultLabel", result.contactResultLabel);
                component.set("v.completedDateLabel", result.completedDateLabel);
                component.set("v.selectedType", '');
                component.set("v.selectedGroup",'');
                component.set("v.attemptCount",'');
                component.set("v.contactStatus",'');
                component.set("v.selectedOwnerId",'');
                component.set("v.selectedAgents",[]);
                component.set("v.finalAgents",[])
                helper.loadCaseColumns(component, event, helper);
                helper.loadCaseData(component, event, helper);
            }
        });
        $A.enqueueAction(action);
    },

    loadCaseColumns: function(component, event, helper) {

        const selectedFields = component.get("v.selectedCaseFields");
        const allFields = component.get("v.allCaseFields");
        // Build dynamic columns
        const columns = selectedFields.map(field => {
            return allFields.find(f => f.value === field);
		});
        component.set("v.caseColumns", columns);

    },

    loadCaseData: function (component, event, helper) {
        // if (!component.get("v.hasMoreData")) return;
        component.set("v.isLoadingMore", true);
        const offset = component.get("v.rowOffset");
        const limit = component.get("v.rowLimit");
        const selectedFields = component.get("v.selectedCaseFields");
        const sortBy = component.get("v.sortedBy");
        const sortDirection = component.get("v.sortDirection");
        component.set("v.showSpinner", true);
        const action = component.get("c.getCaseData");
        action.setParams({
            fieldApiNames: selectedFields,
            attemptCount : component.get("v.attemptCount"),
            ownerId : component.get("v.selectedOwnerId"),
            campaignId: component.get("v.recordId"),
            searchText: component.get("v.searchText"),
            selectedGroup: component.get("v.selectedGroup"),
            contactStatus: component.get("v.contactStatus"),
            contactResult: component.get("v.contactResult"),
            startDate: component.get("v.startDate"),
            endDate: component.get("v.endDate"),
            sortBy: sortBy,
            sortDirection: sortDirection,
            offsetSize: offset,
            limitSize: limit,
            cursorString: component.get("v.cursor"),
        });

        action.setCallback(this, function(response) {
            if (response.getState() === "SUCCESS") {
                // const currentData = component.get("v.caseData") || [];
                const result = response.getReturnValue();
                const newRows = result.records;
                component.set("v.totalRecords", parseInt(result.totalRecords));
                component.set("v.cursor", result.cursorString);
                // component.set("v.caseData", currentData.concat(newRows));
                component.set("v.caseData", newRows);
                // component.set("v.rowOffset", offset + newRows.length);
                // component.set("v.hasMoreData", newRows.length === limit);
                component.set("v.isCheckAll", false);
                this.handleAssignToAgent(component, event, helper);
            }
            component.set("v.isLoadingMore", false);
            component.set("v.showSpinner", false);
        });

        $A.enqueueAction(action);
    },

    handleAssignToAgent: function(component, event, helper) {
        let caseData = component.get("v.caseData");
        let count = 0;
        caseData.forEach(function (row) {
            if (row.isSelected) {
                count++;
            }
        });

        component.set("v.selectedRecs", count);
        let finalAgents = component.get("v.finalAgents");
        let agentNumber = finalAgents.length;

        if (agentNumber === 0) {
            return;
        };
        console.log('x 2');

        let mod = count % agentNumber;
        let div = Math.floor(count / agentNumber);

        finalAgents.forEach(function (row) {
            row.count = div;
            if (mod > 0) {
                row.count += 1;
                mod -= 1;
            }
        });
        component.set("v.finalAgents", finalAgents);

    },

    assignCasesToAgents: function (component, event, helper, assignments) {
        let action = component.get("c.assignCasesToAgents");
        action.setParams({ assignments: assignments });
        component.set("v.showSpinner", true);
        action.setCallback(this, function (response) {
            let state = response.getState();
            if (state === "SUCCESS") {
                this.showToast("success", "Cases successfully assigned.");
                component.set("v.rowOffset", 0);
                component.set("v.caseData", []);
                component.set("v.hasMoreData", true);
                helper.fnInit(component, event, helper);
                $A.get('e.force:refreshView').fire();
            } else {
                let errors = response.getError();
                let message = (errors && errors[0] && errors[0].message) ? errors[0].message : "Unknown error.";
                this.showToast("error", "Failed to assign cases: " + message);
                component.set("v.showSpinner", false);
            }
            component.set("v.isShowConfirm", false);
        });
        $A.enqueueAction(action);
    },

    showToast : function(type, message) {
        var evt = $A.get("e.force:showToast");
        evt.setParams({
                type : type,
                message : message
        });
        evt.fire();
    }

})