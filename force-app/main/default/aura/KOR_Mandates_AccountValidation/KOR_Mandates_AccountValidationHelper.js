/************************************************************************************
 * File Name   		: 
 * Author	  		: sj.Kang
 * Date				: 2025-06-12
 * Tester	  		: 
 * Description 		: 
 * Modification Log
 * ===================================================================================
 * Ver      Date            Author          Modification
 * ===================================================================================
   1.0      2025-06-12        sj.Kang            Create
*************************************************************************************/
({
    doInit : function(component, event, helper) {
        console.log('test' + component.get('v.recordId'));
        var action = component.get("c.doInit");
        action.setParams({
            "recordId" : component.get('v.recordId')
        });
        action.setCallback(this, function(response) {
            var state = response.getState();
            component.set('v.showSpinner', false);
            if(state === "SUCCESS") {
                var result = response.getReturnValue();
                component.set('v.objMandates' , result);
                this.maskExceptLast4(component, result.KOR_Account_Card_Number__c);
                if(!(result.sescore__Payment_Method__c == 'CMS')) {
                    this.showToast("error", "결제 구분이 계좌가 아닙니다.");
                } else if(result.sescore__Contact__c == null){
                    this.showToast("error","후원자가 빈값입니다.");
                } else if(result.KOR_Resident_Registration_Number__c == null){
                     this.showToast("error","주민등록번호가 빈값입니다.");
                } else if(result.KOR_Account_Card_Number__c == null) {
                    this.showToast("error","계좌번호가 빈값입니다.");
                } else if(result.sescore__Is_Active__c == true) {
                    this.showToast("error","이미 활성화된 결제수단 입니다.");
                } else if(result.KOR_Mandate_Status__c != 'New') {
                    this.showToast("error","신규 결제수단 인 경우 검증이 가능합니다.");
                } else {
                    component.set('v.isDisableValidation', false);
                }
            }
        });

        $A.enqueueAction(action);
    },
    maskExceptLast4 : function(component, input) {
        console.log('input ? ' + input);
        if (!input || input.length < 4) {
            component.set("v.maskedCardNumber", input);
            return;
        }
        var maskLength = input.length - 4;
        var masked = '*'.repeat(maskLength);
        var last4 = input.slice(-4);
        component.set("v.maskedCardNumber", masked + last4);
        console.log('maskedCardNumber ? ' + masked + last4);
    },

    doValidation : function(component, event, helper) {
        component.set('v.showSpinner', true);
        console.log('component.get("v.objMandates) >>' + component.get("v.objMandates"));
        var action = component.get("c.doValidation");
        action.setParams({
            "objMandate" : component.get("v.objMandates"),
            "recordId" : component.get("v.recordId")
        });
        action.setCallback(this, function(response) {
            component.set('v.showSpinner', false);
            var state = response.getState();
            if(state === "SUCCESS") {
                var result = response.getReturnValue();
                var statusMsg = result.split('^||^');
                helper.showToast(statusMsg[0], statusMsg[1]);
                console.log(statusMsg[0]);
                if(statusMsg[0] == 'Success') {
                    $A.get('e.force:refreshView').fire();
                    $A.get('e.force:closeQuickAction').fire();
                } else {
                    $A.get('e.force:refreshView').fire();
                    helper.showToast(statusMsg[0], statusMsg[1]);
                }
            } else if (state === "ERROR"){
                var errors = response.getError();
                var message = errors[0].message;
                this.showToast("error", message);
            } else {
                this.showToast("error", "관리자에게 문의하세요.");
            }
        });
        $A.enqueueAction(action);
    },
    gFnCloseModal: function(component) {
        this.gFnRefresh(component, true);
    },
    gFnRefresh: function(component, isClose) {
        var workspaceAPI = component.find("workspace");
        console.log('workspaceAPI > ' + workspaceAPI);

        // Check if the workspace API is supported
        if (workspaceAPI) {
            workspaceAPI.getFocusedTabInfo().then(function(response) {
                var focusedTabId = response.tabId;
                var parentTabId = response.parentTabId;
                var refreshTabId = parentTabId != null ? parentTabId : focusedTabId;
                workspaceAPI.refreshTab({
                    tabId: refreshTabId,
                    includeAllSubtabs: true
                });
                if(isClose) {
                    $A.get('e.force:refreshView').fire();
                    $A.get("e.force:closeQuickAction").fire();
                }
            }).catch(function(error) {
                console.log(error);
                $A.get('e.force:refreshView').fire();
                $A.get("e.force:closeQuickAction").fire();
            });
        } else {
            console.log("Workspace API is not supported");
            $A.get('e.force:refreshView').fire();
            $A.get("e.force:closeQuickAction").fire();
        }
    },
    showToast : function(type, message) {
        var evt = $A.get("e.force:showToast");
        evt.setParams({
            key     : "info_alt",
            type    : type,
            message : message
        });
        evt.fire();
    }
});