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
    ////TEST >>>
    /*handleClick2: function(component, event, helper) {
        var payload = {
            recordId: "somestring",
            recordData: {
                value: "somevalue"
            }
        };
        component.find("softphoneUpdateChannel").publish(payload);

        var message = {
            type: "call"
        };
        component.find("sampleMessageChannel").publish(message);
    },

    handleClick : function(component, event, helper) {
        var appEvent = $A.get("e.c:utilityUpdateEvent");
        appEvent.setParams({ message: "Updated from Subtab Button!" });
        appEvent.fire();
    },
    handleSend : function(component, event, helper) {
        console.log('handleSend > ');
        var lwcCmp = component.find("lwcPublisher");
        lwcCmp.publishMessage("Softphone UtilityBar: Update from Subtab.");
    },
    handleMessage: function(cmp, message, helper) {
        // Read the message argument to get the values in the message payload
        if (message != null && message.getParam("type") == 'TEST_RING') {
            var listData = component.get("v.listData");
            listData.push({PledgeName : message.getParam("phoneNum"), StageName: message.getParam("phoneNum")});
            component.set("v.listData", listData);
        }
    },*/
    /////TEST >>>>
    fnInit : function(component, event, helper) {
        console.log('recordid > ' , component.get("v.recordId"));
        console.log('isService > ' , component.get('v.isServiceConsole'));
        helper.fnInit(component, event);
    },
    onPageReferenceChanged : function(component, event, helper) {
        console.log('onPageReferenceChanged    > ');
        helper.getDatatable(component,event, helper);
    },
    fnCreateDonationFlow : function(component, event, helper) {
        component.set("v.showFlowModal", true);
        var contactId = component.get("v.contactId");
        var recordId = component.get("v.recordId");
        var targetId = '';
        //contact 의 결제/취소/환불 Button 클릭 시,
        if(contactId == recordId) {
            targetId = contactId;
        //pledge 의 결제/취소/환불 Button 클릭 시,
        } else {
            targetId = recordId;
        }
        console.log('>' + component.get("v.contactId"));
        console.log('>' + component.get("v.recordId"));
        console.log('fnCreateDonationFlow');
            // 모달이 DOM에 그려진 뒤 flow 시작
            window.setTimeout($A.getCallback(function(){
                const flow = component.find("giftFlow");
                if (flow) {
                    flow.startFlow("KOR_Create_Gift", [
                    { name:"recordId", type:"String", value: targetId }
                    ]);
                }
            }), 0);
    },
    closeFlowModal : function(cmp){
        cmp.set("v.showFlowModal", false);
    },

    onFlowStatusChange : function(cmp, evt){
        const status = evt.getParam("status");
        if(status === "FINISHED" || status === "FINISHED_SCREEN" || status === "ERROR" || status === "PAUSED"){
            cmp.set("v.showCustomModal", false);
            try { $A.get("e.force:refreshView").fire(); } catch(e){}
        }
    },

    // DataTable Sort 기능
    fnColumnSorting : function(component, event, helper) {
        var fieldName = event.getParam("fieldName");
        console.log('fnColumnSorting  fieldName >  ' + fieldName);
        var sortDirection = event.getParam("sortDirection");
        component.set("v.sortedBy", fieldName);
        component.set("v.sortedDirection", sortDirection);
        helper.fnSortData(component, fieldName, sortDirection);
    },
    // DataTable Row Click 시
    fnSelected : function(component, event, helper){
        console.log('fnSelected >');
        var selectedRowsFromEvent = event.getParam("selectedRows");
        var selectedIds = selectedRowsFromEvent.map(function(row) {
            return row.Id; // 또는 keyField로 지정한 필드
        });
        var listData = component.get("v.listData");
        var selectedRecords = listData.filter(function(row) {
            return selectedIds.includes(row.Id); // 또는 keyField로 지정한 필드
        });
        var totalAmount = 0;
        var selectedRows = event.getParam("selectedRows");

        if(selectedRows.length > 0) {
            for(var i=0 ; i<selectedRows.length; i++) {
                totalAmount += selectedRows[i].Amount;
                console.log('fnSelected > CloseDate > ' + selectedRows[i].CloseDate);
            }
        }
        component.set('v.totalAmount', totalAmount);
        component.set("v.totalCount", selectedRows.length);
        component.set('v.listSelected', event.getParam("selectedRows"));
    },
    fnSearch : function(component, event, helper){
        component.set("v.tab", '');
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
    handleRadioChange : function(component, event, helper) {

        var asisSelectedMandate = component.get("v.selectedMandate");
        console.log('asisSelectedMandate > ', asisSelectedMandate);
        if (asisSelectedMandate != null) {
            var optionsArray = component.get("v.radioMandateOptions");
            for (var i = 0; i < optionsArray.length; i++) {
                console.log('optionsArray[i] > ', optionsArray[i]);
                if (optionsArray[i].label === asisSelectedMandate.MandateLabel) {
                    console.log('asisSelectedMandate.MandateLabel > ', asisSelectedMandate.MandateLabel);
                    optionsArray[i].value = JSON.stringify(asisSelectedMandate);
                    break;
                }
            }
            component.set("v.radioMandateOptions", optionsArray);
        }

        var selectedJson  = component.get("v.selectedMandateValue");
        var parsedMap = JSON.parse(selectedJson);
        component.set("v.selectedMandate", parsedMap);
        component.set("v.commonCodeId", parsedMap.BankOrCardNameId);
        component.set("v.commonCodeName", parsedMap.BankOrCardName);

        console.log('parsedMap.isNew > ' , parsedMap.isNew);
        //이미 생성된 Mandate 는 수정 불가능, 신규만 수정 가능
        if(parsedMap.Id == undefined) {
            component.set("v.isNewCreateMandateInfo", false);
        } else {
            component.set("v.isNewCreateMandateInfo", true);
        }
    },
    //사용하지 않음
    fnCreateDonation : function(component, event, helper) {
        var sObjectName = component.get("v.sObjectName");
        var createRecordEvent = $A.get("e.force:createRecord");
        if (!createRecordEvent) {
            console.error("force:createRecord 이벤트를 사용할 수 없습니다.");
            return;
        }
        var defaultFields = {
            "Name": "후원금 생성",
            "StageName": "Pledged",
            "CloseDate": $A.localizationService.formatDate(new Date(), "YYYY-MM-DD"),
            "npsp__Primary_Contact__c" : component.get("v.contactId"), //contact
            "AccountId" : component.get("v.accountId")  //accountId

        };
        if (sObjectName === "npe03__Recurring_Donation__c") {
            defaultFields["npe03__Recurring_Donation__c"] = component.get("v.recordId"); //PledgeId
            defaultFields["CampaignId"] = component.get("v.campaignId"); //캠페인
            defaultFields["KOR_Sponsorship_Type__c"] = component.get("v.sponsorshipTypeId"); //후원종류
            defaultFields["Amount"] = component.get("v.recurringAmount"); //후원금액
        }
        createRecordEvent.setParams({
            "entityApiName": "Opportunity", // 고정
            "defaultFieldValues": defaultFields
        });
        createRecordEvent.fire();
    },
    refreshMandateList : function(component, event, helper) {
        console.log('is refreshMandateList? ');
        helper.getMandateList(component, event, helper);
    },
    fnModal : function(component, event, helper) {
        var listSelected = component.get("v.listSelected");
        var selectedMandate = component.get("v.selectedMandate");
        var isNewCreateMandateInfo = component.get("v.isNewCreateMandateInfo");
        if (!listSelected || listSelected.length === 0) {
            helper.showToast('error', '선택된 데이터가 없습니다.');
            return;
        }
        var selectedMandate = component.get("v.selectedMandate");
        if(selectedMandate == undefined || selectedMandate == null) {
            helper.showToast('error', '결제수단을 선택해주세요.');
            return;
        }
        if((selectedMandate.PaymentMethod == 'Card' ||selectedMandate.PaymentMethod == 'Naver Pay') && selectedMandate.CardToken == null && selectedMandate.isNew == 'false') {
            helper.showToast('error', '카드 결제 키/네이버페이키가 발급되지 않았습니다.');
            return;
        } else if (selectedMandate.PaymentMethod == 'CMS' && selectedMandate.ImmediateCMSKey == null) {
            helper.showToast('error', '계좌 즉시결제 키가 발급되지 않았습니다.');
            return;
        } else if (selectedMandate.PaymentMethod == 'Card' && selectedMandate.isNew == 'true') {
            helper.showToast('info', '일시 카드 정보가 잘 입력되었는지 확인하고 결제 버튼을 클릭해주세요.');
        }
        component.set("v.isModal", true);
    },
    fnModalCancel : function(component, event, helper) {
        component.set('v.isModal', false);
    },
    //isNewCreateMandateInfo = false 이면 신규 결제수단 / true 면 기존 결제수단
    fnPayment : function(component, event, helper) {
        component.set("v.isPossiblePay", false);
        var isNewPay = component.get("v.selectedMandate").isNew;
        var selectedMandatePayment = component.get("v.selectedMandate").PaymentMethod;
        console.log('isNewPay > ' , isNewPay);
        console.log('selectedMandatePayment > ' , selectedMandatePayment);
        if(selectedMandatePayment == 'Card') {
            console.log('component.get("v.selectedMandate") >>' , component.get("v.selectedMandate"));
            helper.doPayment(component, event, helper);
        } else if(selectedMandatePayment == 'Naver Pay') {
            console.log('Naver Pay');
            helper.doPayment(component, event, helper);
        } else if(isNewPay != 'true' || selectedMandatePayment != 'Card') {
            //todo 삭제
            helper.showToast('info', 'Sprint 2 에서는 일시 카드 정보로만 결제 테스트가 가능합니다.');
            component.set("v.isPossiblePay", true);
        } else {
            helper.doPayment(component, event, helper);
        }

    },
    fnCancel : function(component, event, helper) {
        console.log('is sub tab? ');
        var isServiceConsole = component.get("v.isServiceConsole");

        if(isServiceConsole == true) {
            var workspaceAPI = component.find("workspace");
            workspaceAPI.getFocusedTabInfo().then(function(response) {
                var focusedTabId = response.tabId;
                workspaceAPI.closeTab({ tabId: focusedTabId });
            }).catch(function(error) {
                console.error("Error closing subtab: ", error);
                $A.get("e.force:closeQuickAction").fire();
            });
        } else if (isServiceConsole == false) {
            if (window.history && window.history.length > 1) {
                window.history.back();
                return;
            }
            /* GPT
            // 2) referrer 있으면 그쪽으로
            try {
                if (document.referrer && document.referrer !== '') {
                    var navEvt = $A.get("e.force:navigateToURL");
                    if (navEvt) {
                        navEvt.setParams({ "url": document.referrer });
                        navEvt.fire();
                        return;
                    } else {
                        window.location.href = document.referrer;
                        return;
                    }
                }
            } catch(e) {}

            // 3) 폴백: 레코드가 있으면 해당 레코드 뷰, 없으면 홈
            var navService = component.find("navService");
            var recordId = component.get("v.recordId");
            if (recordId) {
                navService.navigate({
                    type: 'standard__recordPage',
                    attributes: {
                        recordId: recordId,
                        actionName: 'view'
                    }
                });
            } else {
                navService.navigate({
                    type: 'standard__namedPage',
                    attributes: { pageName: 'home' }
                });
            }
            }

            */

        }
    },


    handleOpenRecord: function(component, event, helper) {
        component.set("v.tab", 'Record');
    },
    
    handleOpenArs: function(component, event, helper) {
        component.set("v.tab", 'Ars');
    },
    
    fnRecord: function(component, event, helper) {
        component.set("v.isRecord", false);
        let selectedMandate = component.get("v.selectedMandate");
        var message = {
            type: "MD_RECORD",
            mandateId: selectedMandate.Id
        };
        component.find("softPhoneMessageChannel").publish(message);
    },

    fnEndRecord: function(component, event, helper) {
        component.set("v.isRecord", true);
        var message = {
            type: "MD_END_RECORD",
            source: 'ProcessPayment'
        };
        component.find("softPhoneMessageChannel").publish(message);
    },

    fnReGetFileName: function(component, event, helper) {
        component.set("v.isRecord", true);
        var message = {
            type: "MD_GET_FILE_NAME",
            source: 'ProcessPayment'
        };
        component.find("softPhoneMessageChannel").publish(message);
    },

    fnArs: function(component, event, helper) {
        var message = {
            type: "DO_ARS",
            fnName: event.getSource().get("v.name"),
            source: 'ProcessPayment'
        };
        component.find("softPhoneMessageChannel").publish(message);
    },

    handlePayment: function(component, event, helper) {
        //helper.handleActiveInstantPayment(component, helper);
    },
    
    handleMessage: function(component, message, helper) {
        // Read the message argument to get the values in the message payload
        if (message != null) {
            let selectedMandate = component.get("v.selectedMandate");
            if (message.getParam("type") == 'RETURN_FILE_NAME' && message.getParam("source") == 'ProcessPayment') {
                selectedMandate.EvidencePath = '/test/' +  message.getParam("fileName");
            } else if (message.getParam("type") == 'ARS' && message.getParam("source") == 'ProcessPayment') {
                let jj = message.getParam("jj");
                if (jj["ivr-type"] == 'A3000') {
                    selectedMandate.EncrypteAccountOrCardNumber = String(jj["data"]);
                    selectedMandate.ResidentRegistrationNumber = String(jj["data1"]);
                } else if (jj["ivr-type"] == 'A3001') {
                    selectedMandate.EncrypteAccountOrCardNumber = String(jj["data"]);
                } else if (jj["ivr-type"] == 'A3002') {
                    selectedMandate.ResidentRegistrationNumber = String(jj["data"]);
                } else if (jj["ivr-type"] == 'A4000') {
                    selectedMandate.EncrypteAccountOrCardNumber = String(jj["data"]);
                    selectedMandate.ResidentRegistrationNumber = String(jj["data1"]);
                    selectedMandate.yyyymm = String(jj["data2"]);
                } else if (jj["ivr-type"] == 'A4001') {
                    selectedMandate.EncrypteAccountOrCardNumber = String(jj["data"]);
                } else if (jj["ivr-type"] == 'A4002') {
                    selectedMandate.EncrypteAccountOrCardNumber = String(jj["data"]);
                    selectedMandate.yyyymm = String(jj["data1"]);
                }
            }
            component.set("v.selectedMandate", selectedMandate);
        }
    },

    handlePayment: function(component, event, helper) {
        helper.handleActiveInstantPayment(component, helper);
    },

    handleTempPayment: function(component, event, helper) {
        helper.handleActiveInstantTempPayment(component, helper);
    },

});