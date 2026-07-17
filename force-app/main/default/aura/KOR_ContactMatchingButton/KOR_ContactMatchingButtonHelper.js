({
    fnInit : function(component, searchText) {
 
        component.set("v.showSpinner", true);
        var action = component.get("c.getFieldsLabel");
        action.setCallback(this, function(response) {
            var state = response.getState();
            if (state === "SUCCESS") {
                component.set("v.fieldMap", response.getReturnValue());
            } else if (state === "ERROR") {
                this.showToast('error', '관리자에게 문의하세요.');
            }
            component.set("v.showSpinner", false);
        });
        $A.enqueueAction(action);
    }, 
    
    fnSearch : function(component, searchText) {
        
        if (!searchText) {
            this.showToast('error', '후원자 정보를 입력해주세요.');
            return;
        }
        
        component.set("v.showSpinner", true);
        var action = component.get("c.doSearch");
        var pageNumber = component.get("v.pageNumber");
        var pageSize = component.get("v.pageSize");
        action.setParams({
            searchText: searchText,
            pageSize: pageSize,
            pageNumber: pageNumber
        });
        action.setCallback(this, function(response) {
            var state = response.getState();
            if (state === "SUCCESS") {
                var result = response.getReturnValue();
                component.set("v.data", result.records);
                component.set("v.totalRecords", result.total);
                component.set("v.maxPage", Math.ceil(result.total / pageSize));
                component.set("v.contactId", '');
            } else if (state === "ERROR") {
                this.showToast('error', '관리자에게 문의하세요.');
            }
            component.set("v.showSpinner", false);
        });
        $A.enqueueAction(action);
    }, 
    
    fnLinkToCase : function(component, searchText) {
        
        let contactId = component.get("v.contactId");
        
        if (!contactId) {
            this.showToast('error', '연락처를 선택해 주세요.');
            return;
        }
 
        component.set("v.showSpinner", true);
        var action = component.get("c.linkCaseToContact");
        action.setParams({
            caseId: component.get("v.recordId"),
            contactId: contactId,
        });
        action.setCallback(this, function(response) {
            var state = response.getState();
            if (state === "SUCCESS") {
                component.set("v.data", []);
                component.set("v.totalRecords", 0);
                component.set("v.maxPage", 0);
                component.set("v.pageNumber", 0);
                component.set("v.searchText", '');
                component.set("v.contactId", '');
                component.set("v.isModalOpen", false);
                component.set("v.showSpinner", false);
                $A.get('e.force:refreshView').fire();
            } else if (state === "ERROR") {
                this.showToast('error', '관리자에게 문의하세요.');
            }
            component.set("v.showSpinner", false);
        });
        $A.enqueueAction(action);
    }, 
    
    openViewDetail: function(component, recordId) {
        var workspaceAPI = component.find("ContactMatching");
        workspaceAPI.getFocusedTabInfo().then(function(response) {
            var focusedTabId = response.tabId;
            workspaceAPI.openSubtab({
                pageReference: {
                    "type": "standard__recordPage",
                    "attributes": {
                        "recordId": recordId,
                        "actionName": "view"
                    },
                    "state": {}
                },
                parentTabId: focusedTabId,
                focus: true
            })
        })
        .catch(function(error) {
            console.log(error);
        });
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