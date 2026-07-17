/************************************************************************************
 * File Name   		: 
 * Author	  		: sj.Kang
 * Date				: 2025-06-20
 * Tester	  		: 
 * Description 		: 
 * Modification Log
 * ===================================================================================
 * Ver      Date            Author          Modification
 * ===================================================================================
   1.0      2025-06-20        sj.Kang            Create
*************************************************************************************/
({
    gFnInit: function(component) {
        console.log('gFnInit start');
        component.set('v.isShowSpinner', true);
        var action = component.get("c.doInit");
        action.setParams({
            'recordId' : component.get("v.recordId"),
        });
        action.setCallback(this, function(response) {
            var state = response.getState();
            component.set("v.isShowSpinner", false);
            if(state === "SUCCESS") {
                var result = response.getReturnValue();
                component.set('v.objMandates', result);
                this.maskExceptLast4(component, result.KOR_Account_Card_Number__c);
                if(!(result.sescore__Payment_Method__c == 'Card')) {
                    this.showToast("error", "결제 구분이 카드가 아닙니다.");
                } else if(result.sescore__Contact__c == null){
                    this.showToast("error","후원자가 빈값입니다.");
                } else if(result.KOR_Resident_Registration_Number__c == null){
                     this.showToast("error","주민등록번호가 빈값입니다.");
                } else if(result.KOR_Account_Card_Number__c == null) {
                    this.showToast("error","카드번호가 빈값입니다.");
                } else if(result.sescore__Is_Active__c == true) {
                    this.showToast("error","이미 활성화된 결제수단 입니다.");
                } else if(result.KOR_Mandate_Status__c != 'New') {
                    this.showToast("error","신규 결제수단 인 경우 검증이 가능합니다.");
                } else if(result.KOR_Card_Expiry__c == null) {
                    this.showToast("error","유효기간이 빈값입니다.");
                } else if(result.KOR_Resident_Registration_Number__c.length != '6' && result.KOR_Resident_Registration_Number__c.length != '10' && result.KOR_Resident_Registration_Number__c.length != '13') {
                    this.showToast('error', '주민등록번호/사업자번호를 확인해주세요.');
                } else {
                    component.set('v.isIssuanceButton', false);
                }
            } else {
                this.showToast("error", "관리자에게 문의하세요.");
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
    gFnIssuance: function(component) {
        component.set("v.isShowSpinner", true);
        var action = component.get("c.getBatchKey");
        action.setParams({
            'recordId' : component.get("v.recordId"),
            'objMandates': component.get("v.objMandates")
        });
        action.setCallback(this, function(response) {
            var state = response.getState();
            component.set("v.isShowSpinner", false);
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
        // $A.get("e.force:closeQuickAction").fire();
        // $A.get("e.force:refreshView").fire();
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
                // console.log('response:'+JSON.stringify(response));
                // console.log('parentTabId:'+parentTabId);
                // console.log('focusedTabId:'+focusedTabId);
                // console.log('refreshTabId:'+refreshTabId);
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
        }
    },

    showToast: function(type, message) {
        var evt = $A.get("e.force:showToast");
        evt.setParams({
            key     : "info_alt",
            type    : type,
            message : message
        });
        evt.fire();
    }
});