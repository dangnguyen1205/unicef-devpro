/************************************************************************************
 * File Name   		: 
 * Author	  		: sj.Kang
 * Date				: 2025-07-15
 * Tester	  		: 
 * Description 		: 
 * Modification Log
 * ===================================================================================
 * Ver      Date            Author          Modification
 * ===================================================================================
   1.0      2025-07-15        sj.Kang            Create
*************************************************************************************/
({
    fnInit : function(component, event, helper) {
        component.set("v.showSpinner", true);
        component.set("v.listColumn", [
            {'label' : 'Donation 이름', 'fieldName' : 'Name', 'type': 'text', sortable: true},
            {'label' : '후원명', 'fieldName' : 'PledgeName', 'type': 'text', sortable: true},
            {'label' : '결제방식', 'fieldName' : 'PaymentMethodtolabel', 'type': 'text', sortable: true},
            {'label' : '원청구일', 'fieldName' : 'AskDate', 'type': 'date', sortable: true},
            {'label' : '결제일', 'fieldName' : 'CloseDate', 'type': 'date', sortable: true},
            {'label' : '입금금액', 'fieldName' : 'Amount', 'type': 'currency', cellAttributes: { alignment: 'left' }, typeAttributes: { currencyCode: 'KRW' } , sortable: true},
            {'label' : '은행/카드사', 'fieldName' : 'BankCardName', 'type': 'text', sortable: true},
            {'label' : '후원금 유형', 'fieldName' : 'Type', 'Type': 'text', sortable: true},
            {'label' : '주문번호', 'fieldName' : 'Reference', 'type': 'text', sortable: true},
            {'label' : '승인번호', 'fieldName' : 'ApprovalNumber', 'type': 'text', sortable: true},
            {'label' : '상태', 'fieldName' : 'StageName', 'type': 'text', sortable: true}

        ]);
        this.getDatatable(component, event, helper);
    },

    getDatatable : function (component, evnet, helper ) {
        console.log('start getDatatable >');
        component.set("v.showSpinner", true);
        var action = component.get("c.getInitData");
        action.setParams({
            "recordId" : component.get("v.recordId")
        });
        action.setCallback(this, function(response) {
            var state = response.getState();
            console.log('state >> ' + state);
            component.set("v.showSpinner", false);
            if(state === "SUCCESS") {
                var result = response.getReturnValue();
                component.set("v.sObjectName" , result.objectApiName);
                component.set("v.contactId" , result.contactId);
                component.set("v.dateFrom" , result.dateFrom);
                component.set("v.dateTo" , result.dateTo);

                this.getDonationList(component, event);
            }
        });
        $A.enqueueAction(action);
    },
    fnPaymentCancel : function (component, event) {
        component.set("v.showSpinner", true);
        console.log("start fnPaymentCancel");
        var refundPaymentInfoMap = component.get("v.refundPaymentInfoMap");
        var listSelectedRows = JSON.stringify(component.get("v.listSelected"));
        var isFinancialRefund = component.get("v.isFinancialRefund");
        console.log("isFinancialRefund > " + isFinancialRefund);
        var action = component.get("c.requestCancelRefund");
        action.setParams({
            mapRefundPaymentInfo : refundPaymentInfoMap,
            listSelected : listSelectedRows,
            isFinancialRefund : component.get("v.isFinancialRefund")
        });
        action.setCallback(this, function(response) {
            var state = response.getState();
            var result = response.getReturnValue();
            var resultMsg = result['resultMsg'].split('^||^');
            component.set("v.showSpinner", false);

            if (state === "SUCCESS") {
                this.showToast(resultMsg[0], resultMsg[1]);
                var resultBDM = result['resultBDM'];
                if(resultMsg[0] == 'Success') {
                    component.set("v.CancelBDMId" , resultBDM);
                    component.set("v.isCancel", true);
                } else {

                }
            } else {
                this.showToast(resultMsg[0], resultMsg[1]);
                console.error(response.getError());
            }
        });

        $A.enqueueAction(action);
    },
    getDonationList : function (component, event) {
        component.set("v.showSpinner", true);
        console.log('start getDatatable >');
        var action = component.get("c.getDonationList");
        action.setParams({
            "contactId" : component.get("v.contactId"),
            "targetObject" : component.get("v.sObjectName"),
            "recordId" : component.get("v.recordId"),
            "dateFrom" : component.get("v.dateFrom"),
            "dateTo" : component.get("v.dateTo"),
            "strType" : "Cancel"
        });
        action.setCallback(this, function(response) {
            component.set("v.showSpinner", false);
            var state = response.getState();
            console.log('state >> ' + state);
            component.set("v.showSpinner", false);
            if(state === "SUCCESS") {
                var result = response.getReturnValue();
                component.set('v.listSelected', []);
                component.set('v.selectedRows', []);
                if(result.length > 0) {
                    component.set('v.listData', result);
                }
                else {
                    component.set('v.listData', []);
                    this.showToast('info', '검색된 결과가 없습니다.');
                }
            }
        });
        $A.enqueueAction(action);
    },

    fnSortData : function(component, fieldName, sortDirection) {
        var listData = component.get("v.listData");
        var reverse = sortDirection !== "asc";
        listData.sort(this.fnSortBy(fieldName, reverse))
        component.set("v.listData", listData);
    },

    fnSortBy : function(field, reverse, primer) {
        var key = primer ? function(x) {return primer(x[field])} : function(x) {return x[field]};
        reverse = !reverse ? 1 : -1;
        return function (a, b) {
            return a = key(a) == undefined ? "" :  key(a)
            , b = key(b) == undefined ? "" :  key(b)
            , reverse * ((a > b) - (b > a));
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
    },

     // Null , Undefined , '' 체크
     isNullCheck : function(value){
         if(value == null || value == undefined || value == ""){
             return true;
         }
         else{
             return false;
         }
     }
});