/************************************************************************************
 * File Name   		: 
 * Author	  		: sj.Kang
 * Date				: 2025-07-04
 * Tester	  		: 
 * Description 		: 
 * Modification Log
 * ===================================================================================
 * Ver      Date            Author          Modification
 * ===================================================================================
   1.0      2025-07-04        sj.Kang            Create
*************************************************************************************/
({
    fnInit : function(component, event, helper) {
        component.set("v.showSpinner", true);
        component.set("v.radioMandateOptions", [
            {'label': '신용카드_현대_정기', 'value': 'option1'},
            {'label': '자동이체_국민_정기', 'value': 'option2'},
            {'label': '네이버페이_정기', 'value': 'option3'},
            {'label': '자동이체 수기입력', 'value': 'option4'},
            {'label': '신용카드 수기입력', 'value': 'option5'}
        ]);


        component.set("v.listColumn", [
            {'label' : '원청구일', 'fieldName' : 'CloseDate', 'type': 'date', sortable: true},
            {'label' : '결제일', 'fieldName' : 'GiftDate', 'type': 'date', sortable: true},
            {'label' : '후원금명', 'fieldName' : 'Name', 'type': 'text', sortable: true},
            {'label' : '후원명', 'fieldName' : 'PledgeName', 'type': 'text', sortable: true},
            {'label' : '후원금 금액', 'fieldName' : 'Amount', 'type': 'currency', sortable: true},
            {'label' : '후원금 상태', 'fieldName' : 'StageNameLabel', 'type': 'text', sortable: true},
            {'label' : '청구 결과 코드', 'fieldName' : 'BillingResultCode', 'type': 'text', sortable: true},
            {'label' : '청구 결과 설명', 'fieldName' : 'BillingResultDescription', 'type': 'text', sortable: true},
            {'label' : '캠페인 이름', 'fieldName' : 'CampaignName', 'type': 'text', sortable: true}
        ]);
        this.getDatatable(component, event, helper);

    },

    getMandateList : function(component, event, helper) {
        component.set("v.showSpinner", true);
        console.log('start getMandateList');

        var action = component.get("c.getMandateList");
        action.setParams({
            "contactId" : component.get("v.contactId")
        });
        action.setCallback(this, function(response) {
            var state = response.getState();
            if(state === "SUCCESS") {
                var mandateList = response.getReturnValue();
                var optionsArray = [];
                var  BankOrCardNameId;
                var  BankOrCardName;
                for(var i = 0; i < mandateList.length; i++) {
                    var item = mandateList[i];
                    if (mandateList[i].MandateLabel != '일시 카드 정보 등록') { //todo 임의로 카드 정보 set
                        if(mandateList[i].AccountOrCardNumber != undefined) {
                            var AccountOrCardNumber = mandateList[i].AccountOrCardNumber;
                                console.log('AccountOrCardNumber > ' ,AccountOrCardNumber);
                                //mandateList[i].MandateLabel = mandateList[i].MandateLabel + '_' + AccountOrCardNumber.slice(-4);
                                //console.log('mandateList[i].MandateLabel > ' , mandateList[i].MandateLabel);
                                mandateList[i].EncrypteAccountOrCardNumber = "*".repeat(AccountOrCardNumber.length - 4) + AccountOrCardNumber.slice(-4);
                                console.log('mandateList[i].EncrypteAccountOrCardNumber > ' , mandateList[i].EncrypteAccountOrCardNumber);
                            var item = mandateList[i];
                        } else {

                        }

                        optionsArray.push({
                            label: item.MandateLabel,
                            value: JSON.stringify(item)
                        });
                    } else if (mandateList[i].MandateLabel == '일시 카드 정보 등록') {
                        BankOrCardNameId = mandateList[i].BankOrCardNameId;
                        BankOrCardName = mandateList[i].BankOrCardName;
                    }
                }
                console.log('BankOrCardNameId > ', BankOrCardNameId);
                console.log('BankOrCardName > ', BankOrCardName);

                optionsArray.push({
                    label: "일시 카드 정보 등록",
                    value: JSON.stringify({"MandateLabel":"일시 카드 정보 등록","isNew":"true","PaymentMethod":"Card"})
                });
                optionsArray.push({
                    label: "일시 계좌 정보 등록",
                    value: JSON.stringify({"MandateLabel":"일시 계좌 정보 등록","isNew":"true","PaymentMethod":"CMS"})
                });

                component.set("v.radioMandateOptions", optionsArray);
            }

            component.set("v.showSpinner", false);
        });
        $A.enqueueAction(action);
    },
    getDatatable : function(component, event, helper) {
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
                component.set("v.accountId" , result.accountId);
                component.set("v.campaignId" , result.campaignId);
                component.set("v.sponsorshipTypeId" , result.sponsorshipTypeId);
                component.set("v.recurringAmount" , result.recurringAmount);
                component.set("v.dateFrom" , result.dateFrom);
                component.set("v.dateTo" , result.dateTo);

                this.getDonationList(component, event);
                this.getMandateList(component, event, helper);
            }
        });
        $A.enqueueAction(action);
    },
    getDonationList : function(component, event) {
        component.set("v.showSpinner", true);
        console.log('start getDatatable >');
        var action = component.get("c.getDonationList");
        action.setParams({
            "contactId" : component.get("v.contactId"),
            "targetObject" : component.get("v.sObjectName"),
            "recordId" : component.get("v.recordId"),
            "dateFrom" : component.get("v.dateFrom"),
            "dateTo" : component.get("v.dateTo"),
            "strType" : "Pay"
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

                component.set('v.listData', []);
                if(result.length > 0) {
                    component.set('v.listData', result);
                }
                else {
                    component.set('v.listData', []);
                    this.showToast('info', '검색된 결과가 없습니다.');
                }
            } else {
                component.set('v.listData', []);
                this.showToast('info', '검색된 결과가 없습니다.');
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
    doPayment : function(component, event, helper) {
        component.set("v.showSpinner", true);
        console.log('start doPayment >');
        var listSelectedRows = JSON.stringify(component.get("v.listSelected"));
        var selectedMandate = JSON.stringify(component.get("v.selectedMandate"));
        console.log('component.get("v.contactId") >> ' , component.get("v.contactId"));
        var action = component.get("c.doPayment");
        action.setParams({
            "contactId" : component.get("v.contactId"),
            "listSelected" : listSelectedRows,
            "selectedMandate" : selectedMandate,
            "totalAmount" : component.get("v.totalAmount"),
            "commonCodeId" : component.get("v.commonCodeId")
        });
        action.setCallback(this, function(response) {
            component.set("v.showSpinner", false);
            var state = response.getState();
            console.log('state >> ' + state);
            if(state === "SUCCESS") {
                var result = response.getReturnValue();
                console.log('result > ', result);
                var statusMsg = result.split('^||^');
                console.log(statusMsg[0]);
                console.log(statusMsg[1]);
                this.showToast(statusMsg[0], statusMsg[1]);
                if(statusMsg[0] == 'Success') {
                    $A.get('e.force:refreshView').fire();
                    $A.get('e.force:closeQuickAction').fire();
                } else {
                    //$A.get('e.force:refreshView').fire();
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
     },

     handleActiveInstantPayment : function(component, helper) {
        component.set("v.showSpinner", true);
		var action = component.get("c.activeInstantPayment");
        let selectedMandate = component.get("v.selectedMandate");
        action.setParams({
            "recordId" : selectedMandate.Id
        });
        action.setCallback(this, function(response){
            var state = response.getState();
            if (state === "SUCCESS" ) {
                if (response.getReturnValue().isSuccess) {
                    helper.handleRegistInstantPayment(component);
                    //$A.get('e.force:refreshView').fire()
                } else {
                    var toastEvent = $A.get("e.force:showToast");
                    toastEvent.setParams({
                        title: "Error",
                        message: response.getReturnValue().message ?  response.getReturnValue().message : 'Unknown error',
                        type: "error"
                    });
                    toastEvent.fire();
                    component.set("v.showSpinner", false);
                }
            } else {
                var errors = response.getError();
                var message = "Unknown error"; // Default error message
                if (errors && Array.isArray(errors) && errors.length > 0 && errors[0].message) {
                    message = errors[0].message;
                }
                var toastEvent = $A.get("e.force:showToast");
                toastEvent.setParams({
                    title: "Error",
                    message: message,
                    type: "error"
                });
                toastEvent.fire();
                component.set("v.showSpinner", false);
            }
        });
        $A.enqueueAction(action);
	},

    handleRegistInstantPayment : function(component) {
		var action = component.get("c.registInstantPayment");
        let selectedMandate = component.get("v.selectedMandate");
        action.setParams({
            "recordId" : selectedMandate.Id
        });
        action.setCallback(this, function(response){
            var state = response.getState();
            if (state === "SUCCESS" ) {
                if (response.getReturnValue().isSuccess) {
                    var toastEvent = $A.get("e.force:showToast");
                    toastEvent.setParams({
                        title: "Success",
                        message: 'Successed!',
                        type: "success"
                    });
                    toastEvent.fire();
                    //$A.get('e.force:refreshView').fire();
                } else {
                    var toastEvent = $A.get("e.force:showToast");
                    toastEvent.setParams({
                        title: "Error",
                        message: response.getReturnValue().message ?  response.getReturnValue().message : 'Unknown error',
                        type: "error"
                    });
                    toastEvent.fire();
                }
            } else {
                var errors = response.getError();
                var message = "Unknown error"; // Default error message
                if (errors && Array.isArray(errors) && errors.length > 0 && errors[0].message) {
                    message = errors[0].message;
                }
                var toastEvent = $A.get("e.force:showToast");
                toastEvent.setParams({
                    title: "Error",
                    message: message,
                    type: "error"
                });
                toastEvent.fire();
            }
            component.set("v.showSpinner", false);
        });
        $A.enqueueAction(action);
	},


    handleActiveInstantTempPayment : function(component, helper) {
        component.set("v.showSpinner", true);
		var action = component.get("c.activeInstantTempPayment");
        let selectedMandate = component.get("v.selectedMandate");
        let commonCode = component.get("v.commonCode");
        action.setParams({
            "contactId" : component.get("v.contactId"),
            "cardHolderName" : selectedMandate.HolderName,
            "holderMobile" : selectedMandate.HolderMobile,
            "code" : commonCode.KOR_Code__c,
            "residentRegistrationNumber" : selectedMandate.ResidentRegistrationNumber,
            "cardNumber" : selectedMandate.EncrypteAccountOrCardNumber,
        });
        action.setCallback(this, function(response){
            var state = response.getState();
            if (state === "SUCCESS" ) {
                if (response.getReturnValue().isSuccess) {
                    helper.handleRegistInstantTempPayment(component, response.getReturnValue());
                } else {
                    var toastEvent = $A.get("e.force:showToast");
                    toastEvent.setParams({
                        title: "Error",
                        message: response.getReturnValue().message ?  response.getReturnValue().message : 'Unknown error',
                        type: "error"
                    });
                    toastEvent.fire();
                    component.set("v.showSpinner", false);
                }
            } else {
                var errors = response.getError();
                var message = "Unknown error"; // Default error message
                if (errors && Array.isArray(errors) && errors.length > 0 && errors[0].message) {
                    message = errors[0].message;
                }
                var toastEvent = $A.get("e.force:showToast");
                toastEvent.setParams({
                    title: "Error",
                    message: message,
                    type: "error"
                });
                toastEvent.fire();
                component.set("v.showSpinner", false);
            }
        });
        $A.enqueueAction(action);
	},

    handleRegistInstantTempPayment : function(component, req) {
		var action = component.get("c.registInstantTempPayment");
        let selectedMandate = component.get("v.selectedMandate");
        req.evidencePath = selectedMandate.EvidencePath;
        req.encrypteAccountOrCardNumber = selectedMandate.EncrypteAccountOrCardNumber;
        req.residentRegistrationNumber = selectedMandate.ResidentRegistrationNumber;
        req.yyyymm = selectedMandate.yyyymm;
        action.setParams({
            "reqDto" : req
        });
        action.setCallback(this, function(response){
            var state = response.getState();
            if (state === "SUCCESS" ) {
                if (response.getReturnValue().isSuccess) {
                    console.log(response.getReturnValue());
                    var toastEvent = $A.get("e.force:showToast");
                    toastEvent.setParams({
                        title: "Success",
                        message: 'Successed!',
                        type: "success"
                    });
                    toastEvent.fire();
                    selectedMandate.Id = response.getReturnValue().recordId;
                    component.set("v.selectedMandate", selectedMandate);
                    var message = {
                        type: "SET_MANDATE_ID",
                        mandateId: selectedMandate.Id,
                    };
                    component.find("softPhoneMessageChannel").publish(message);
                } else {
                    var toastEvent = $A.get("e.force:showToast");
                    toastEvent.setParams({
                        title: "Error",
                        message: response.getReturnValue().message ?  response.getReturnValue().message : 'Unknown error',
                        type: "error"
                    });
                    toastEvent.fire();
                }
            } else {
                var errors = response.getError();
                var message = "Unknown error"; // Default error message
                if (errors && Array.isArray(errors) && errors.length > 0 && errors[0].message) {
                    message = errors[0].message;
                }
                var toastEvent = $A.get("e.force:showToast");
                toastEvent.setParams({
                    title: "Error",
                    message: message,
                    type: "error"
                });
                toastEvent.fire();
            }
            component.set("v.showSpinner", false);
        });
        $A.enqueueAction(action);
	}
});