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
        console.log('fnInit start > ' );
        helper.fnInit(component, event);
    },
    fnSearch : function(component, event, helper){
        console.log('fnSearch dateFrom> ' + component.get('v.dateFrom'));
        console.log('fnSearch dateTo> ' + component.get('v.dateTo'));
        var dateFrom = component.get('v.dateFrom');
        var dateTo = component.get('v.dateTo');

        if(helper.isNullCheck(dateFrom)) {
            helper.showToast('info', '시작날짜를 입력해주세요.');
            return;
        }
        else if(helper.isNullCheck(dateTo)) {
            helper.showToast('info', '종료날짜를 입력해주세요.');
            return;
        }
        helper.getDonationList(component, event);
    },
    fnSelected : function(component, event, helper){
        var totalAmount = 0;
        var selectedRows = event.getParam("selectedRows");
        if(selectedRows.length > 0) {
            for(var i=0 ; i<selectedRows.length; i++) {
                totalAmount += selectedRows[i].Amount;
            }
        }

        component.set('v.totalAmount', totalAmount);

        component.set('v.listSelected', event.getParam("selectedRows"));
    },

    // DataTable Sort 기능
    fnColumnSorting : function(component, event, helper) {
        var fieldName = event.getParam("fieldName");
        var sortDirection = event.getParam("sortDirection");
        component.set("v.sortedBy", fieldName);
        component.set("v.sortedDirection", sortDirection);
        helper.fnSortData(component, fieldName, sortDirection);
    },
    fnRefundModal : function(component, event, helper) {
        var listSelected = component.get("v.listSelected");
        if (!listSelected || listSelected.length === 0) {
            helper.showToast('error', '선택된 데이터가 없습니다.');
            return;
        }
        var action = component.get("c.getAccountMandateInfo");
        action.setParams({
            "contactId" : component.get("v.contactId")
        });
        action.setCallback(this, function(response) {
            component.set("v.showSpinner", false);
            var state = response.getState();
            console.log('state >> ' + state);
            component.set("v.showSpinner", false);
            if(state === "SUCCESS") {
                var result = response.getReturnValue();
                component.set("v.listAccountMandateInfo", result);
                console.log('서버 반환값 : ', result);
            }
        });
        $A.enqueueAction(action);
        var refundPaymentInfoMap = {      //
            totalCount: listSelected.length, //총 건수
            contactId: listSelected[0].ContactId,
            totalCancelAmount: component.get("v.totalAmount"),
            /*bankCardId: listSelected[0].BankCardId,
            reference: listSelected[0].Reference,
            bankCardHolderName: listSelected[0].BankCardHolderName,
            accountCardNumber: listSelected[0].AccountCardNumber,
            residentRegistrationNumber: listSelected[0].ResidentRegistrationNumber,
            cardToken: listSelected[0].CardToken,
            approvalNumber: listSelected[0].ApprovalNumber,
            paymentMethod: listSelected[0].PaymentMethod,*/
            todayDate: $A.localizationService.formatDate(new Date(), "YYYY-MM-DD"),
            cancelReason: "",
            financeAccountNumber : "",
            financeBankName : "",
            financeBankHolderName : ""
        };
        component.set("v.refundPaymentInfoMap", refundPaymentInfoMap);
        component.set("v.isModal", true);
        component.set("v.isFinancialRefund", true);
    },
    fnPaymentMethodChange : function(component, event, helper) {
        var selectedValue = component.get("v.PaymentMethod");
        var listMandateInfo = component.get("v.listAccountMandateInfo");

        if(selectedValue === 'manual') {
            component.set("v.financeBankName", "");
            component.set("v.financeAccountNumber", "");
            component.set("v.financeBankHolderName", "");
        } else {
            // 선택한 결제방법에 해당하는 정보를 찾아 세팅
            var matched = listMandateInfo.find(function(item) {
                return item.financeInfo === selectedValue;
            });
            if(matched) {
                component.set("v.financeBankName", matched.financeBankName || "");
                component.set("v.financeAccountNumber", matched.financeAccountNumber || "");
                component.set("v.financeBankHolderName", matched.financeBankHolderName || "");
            } else {
                component.set("v.financeBankName", "");
                component.set("v.financeAccountNumber", "");
                component.set("v.financeBankHolderName", "");
            }
        }
        component.set("v.CancelRefundModalBtnName", "재무 환불 요청");
    },



    fnModal : function(component, event, helper) {
        var listSelected = component.get("v.listSelected");
        if (!listSelected || listSelected.length === 0) {
            helper.showToast('error', '선택된 데이터가 없습니다.');
            return;
        }
        var paymentMethods = new Set();
        var referenceNumber = null;
        var firstMethod = null;
        var invalidSelection = false;

        listSelected.forEach(function(row) {
            paymentMethods.add(row.PaymentMethodtolabel);
            if (!firstMethod) {
                firstMethod = row.PaymentMethodtolabel;
            }
            if (firstMethod === '신용카드' || firstMethod === '네이버페이') {
                if (referenceNumber === null) {
                    referenceNumber = row.Reference;
                } else if (referenceNumber !== row.Reference) {
                    invalidSelection = true;
                }
            }
        });
        if (paymentMethods.size > 1) {
            helper.showToast('error', '동일한 결제방식끼리만 선택할 수 있습니다.');
            return;
        }
        if (invalidSelection) {
            helper.showToast('error', '신용카드 또는 네이버페이는 같은 주문번호만 선택할 수 있습니다.');
            return;
        }
        var refundPaymentInfoMap = {      //
            totalCount: listSelected.length, //총 건수
            contactId: listSelected[0].ContactId,
            totalCancelAmount: component.get("v.totalAmount"),
            paymentMethod: listSelected[0].PaymentMethodtolabel,
            bankCardId: listSelected[0].BankCardId,
            reference: listSelected[0].Reference,
            bankCardName:listSelected[0].BankCardName,
            bankCardHolderName: listSelected[0].BankCardHolderName,
            accountCardNumber: listSelected[0].AccountCardNumber,
            residentRegistrationNumber: listSelected[0].ResidentRegistrationNumber,
            cardToken: listSelected[0].CardToken,
            approvalNumber: listSelected[0].ApprovalNumber,
            paymentMethod: listSelected[0].PaymentMethod,
            todayDate: $A.localizationService.formatDate(new Date(), "YYYY-MM-DD"),
            cancelReason: ""
        };
        component.set("v.refundPaymentInfoMap", refundPaymentInfoMap);
        component.set("v.isModal", true);
        component.set("v.CancelRefundModalBtnName", "취소/환불 요청");
    },
    fnModalCancel : function(component, event, helper) {
        component.set('v.isModal', false);
        component.set("v.isFinancialRefund" , false);
    },

    fnOpenBDMRecodInSubtab : function(component, event, helper) {
        var workspaceAPI = component.find("workspace");
        var CancelBDMId = component.get("v.CancelBDMId");

        workspaceAPI.getEnclosingTabId().then(function(tabId) {
            workspaceAPI.openSubtab({
                parentTabId: tabId,
                url: '/lightning/r/KOR_Billing_Deposit_Master__c/' + CancelBDMId + '/view',
                focus: true
            }).then(function(response){
                console.log('서브탭 오픈 성공 : ' + response);
            }).catch(function(error){
                console.error('서브탭 오픈 실패 : ' + error);
            });
        }).catch(function(error){
            console.error('탭 ID 조회 실패 : ' + error);
        });
    },

    fnPaymentCancel : function(component, event, helper) {
        var refundPaymentInfoMap = component.get("v.refundPaymentInfoMap");
        if(refundPaymentInfoMap.cancelReason == "") {
            helper.showToast('error', '취소/환불 사유를 입력해주세요. (환불사유서는 요청 이후 생성된 데이터에서 업로드)');
            return;
        }
        if(component.get("v.isFinancialRefund") == true) {
            if(component.get("v.financeAccountNumber") == null) {
                helper.showToast('error', '환불 계좌번호를 입력해주세요.');
                return;
            } else if(component.get("v.financeBankHolderName") == null) {
                helper.showToast('error', '환불 예금주명을 입력해주세요');
                return;
            } else if(component.get("v.financeBankName") == null) {
                helper.showToast('error', '환불 은행명을 입력해주세요.');
                return;
            }
            var refundPaymentInfoMap = component.get("v.refundPaymentInfoMap");
            refundPaymentInfoMap.financeBankName = component.get("v.financeBankName");
            refundPaymentInfoMap.financeBankHolderName = component.get("v.financeBankHolderName");
            refundPaymentInfoMap.financeAccountNumber = component.get("v.financeAccountNumber");
            refundPaymentInfoMap.bankCardHolderName = component.get("v.financeBankName");
            refundPaymentInfoMap.accountCardNumber = component.get("v.financeAccountNumber");
            refundPaymentInfoMap.bankCardName = component.get("v.financeBankName");
            component.set("v.refundPaymentInfoMap", refundPaymentInfoMap);
        }
        helper.fnPaymentCancel(component, event);
    },
    fnCancel : function(component, event, helper) {
        console.log('is sub tab? ');
        var workspaceAPI = component.find("workspace");
        workspaceAPI.getFocusedTabInfo().then(function(response) {
            var focusedTabId = response.tabId;
            workspaceAPI.closeTab({ tabId: focusedTabId });
        }).catch(function(error) {
            console.error("Error closing subtab: ", error);
            $A.get("e.force:closeQuickAction").fire();
        });
    }
});