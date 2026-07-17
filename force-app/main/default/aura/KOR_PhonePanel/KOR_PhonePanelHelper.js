/**
 * Created by Tony on 2025-06-05.
 */
({
    
    handleOutgoingCalls : function(component) {
        //click-to-dial 설정
        var self = this;
        var listener = function(payload) {
            sforce.opencti.setSoftphonePanelVisibility({
                visible : true,
                callback : function() {
                    if (payload.recordId && payload.recordId.startsWith('500')) {
                		component.set("v.caseId", payload.recordId);
            		}
                    component.set("v.inputValue", payload.number);
                }
            });
        };
        sforce.opencti.onClickToDial({
            listener : listener
        });
    },

    sendToVfPage : function(objData){
        var lightningAppExternalEvent = $A.get("e.c:KOR_SoftphoneToVfEvent");
        console.log('lightningAppExternalEvent :: ' + lightningAppExternalEvent);
        lightningAppExternalEvent.setParams({'data' : objData});
        lightningAppExternalEvent.fire();
    },

    getContactInfo : function(component, callInfo) {

        var action = component.get("c.getContact");
        action.setParams({
            "sPhoneNo" : callInfo.argPhoneNo
        });
        action.setCallback(this, function(response){
            var state = response.getState();
            if (state === "SUCCESS") {
                var result = response.getReturnValue();
                var contactList = result["listCont"];
                if(contactList.length == 1){
                    component.set("v.objCont", contactList[0]);
                }else{
                    component.set("v.objCont", null);
                }

                if (result["objCase"]) {
                    component.set("v.caseId", result["objCase"].Id);
                }

                var attributes = {
                    'phone': callInfo.argPhoneNo,
                    'type': 'OBCall',
                    'showTel' : callInfo.showTelNo,
                    'callInfo': {
                        'callType': 'OB',
                        'phone': callInfo.argPhoneNo,
                        'contactList': contactList
                    }
                };
                var evt = component.getEvent("phoneEvent");
                evt.setParams({
                    attr: attributes
                }).fire();
            }
        });
        $A.enqueueAction(action);
    },

    createOBCase : function(component, contactId) {
        var action = component.get("c.createOBCase");
        action.setParams({
            "contactId" : contactId,
            "caseId" : component.get("v.caseId")
        });
        action.setCallback(this, function(response){
            var state = response.getState();
            if (state === "SUCCESS") {
                var result = response.getReturnValue();

                component.set("v.caseId", result);

                sforce.opencti.screenPop({
                    type : sforce.opencti.SCREENPOP_TYPE.SOBJECT,
                    params : { recordId : result }
                });
                
                var param = {};
                var callback = function(response) {
                        if (response.success) {
                            console.log('API method call executed successfully! returnValue:', response.returnValue);
                        } else { 
                            console.error('Something went wrong! Errors:', response.errors);
                        }
                    };
                param.callback = callback;
                sforce.opencti.refreshView(param);
            }
        });
        $A.enqueueAction(action);
    },

    fnUpdateCaseToTransfer : function(component, event, helper) {
        //spinner 호출
        component.getEvent('renderPanel').setParams({
            attributes : {spinnerYn : true}
        }).fire();
        var action = component.get("c.updateCaseToTransfer");
        action.setParams({
            "caseId" : component.get("v.caseId")
        });
        action.setCallback(this, function(response){
            var state = response.getState();
            if (state === "SUCCESS") {
                component.set('v.isShowTxBtn', true);
                var data = {
                    'type' : 'TRANSFER',
                    'transferType' : 'Warm',
                    'txNumber' : component.get('v.txNumber')
                };

                helper.sendToVfPage(data);
            }
            component.getEvent('renderPanel').setParams({
                attributes : {spinnerYn : false}
            }).fire();
        });
        $A.enqueueAction(action);
    },

    fnUpdateCallStartTime : function(component, event, helper) {
        //spinner 호출
        var action = component.get("c.updateCallStartTime");
        action.setParams({
            "caseId" : component.get("v.caseId")
        });
        action.setCallback(this, function(response){
            var state = response.getState();
            if (state === "SUCCESS") {

            }
        });
        $A.enqueueAction(action);
    },

    fnUpdateCallEndTime : function(component, event, helper) {
        //spinner 호출
        var action = component.get("c.updateCallEndTime");
        action.setParams({
            "caseId" : component.get("v.caseId")
        });
        action.setCallback(this, function(response){
            var state = response.getState();
            if (state === "SUCCESS") {

            }
        });
        $A.enqueueAction(action);
    },

    createIBCase : function(component, callInfo, sCallType){
        var action = component.get("c.createIBCase");
        action.setParams({
            "sPhoneNo" : callInfo.argPhoneNo,
            "callId" : callInfo.callId
        });
        action.setCallback(this, function(response){
            var state = response.getState();
            if (state === "SUCCESS") {
                var result = response.getReturnValue();

                var objCase = result["objCase"];
                component.set("v.caseId", objCase.Id);

                var listCont = result["listCont"];
                if(listCont.length == 1){
                    component.set("v.objCont", listCont[0]);
                }else{
                    component.set("v.objCont", null);
                }
                let callType = (result["sCallType"] == "Inbound Call") ? "IB" : "Transfer";

                var attributes = {
                    'phone': callInfo.argPhoneNo,
                    'type': 'IBCall',
                    'callInfo': {
                        'callType': callType,
                        'phone': callInfo.argPhoneNo,
                        'contactList': listCont
                    }
                };
                var evt = component.getEvent("phoneEvent");
                evt.setParams({
                    attr: attributes
                }).fire();

                sforce.opencti.setSoftphonePanelVisibility({
                    visible: true
                });
            }
        });
        $A.enqueueAction(action);
    },

    softPhoneLogOut : function(component){
        var self = this;

        var data = {
            'type' : 'LOGOUT'
        };
        self.sendToVfPage(data);

        sforce.opencti.disableClickToDial();
        component.getEvent('renderPanel').setParams({
            type: 'c:KOR_CtiLoginPanel',
            attributes : {
                'ctiId' : component.get("v.ctiId"),
                'internalPhoneNo' : component.get("v.internalPhoneNo")
            }
        }).fire();
    },

    outBoundDialWork : function(component, helper){
        var showTel = "";
        var inputValue = "";
        showTel = component.get("v.showtel");
        
        inputValue = component.find('keyboardInput').get("v.value");
        component.set("v.inputValue", inputValue);

        inputValue = inputValue.replace(/[^0-9.]/g, '');

        if (/^[0-9]*$/.test(inputValue)) {
            var callInfo = {
                'argPhoneNo' : inputValue,
                'showTelNo' : showTel
            };
            //component.set('v.callDisabled',true);
            helper.getContactInfo(component, callInfo);
        } else {
            component.getEvent('renderPanel').setParams({
                toast : {type : 'error', message : "숫자만 입력 가능합니다."}
            }).fire();
        }
    },

    getOmniChannelStatus : function(component, event){
        var action = component.get("c.getOmniChannelStatus");
        action.setCallback(this, function(response){
            var state = response.getState();
            if (state === "SUCCESS") {
                var result = response.getReturnValue();
                component.set("v.omniStatus", result);
                let mapStatus = component.get("v.omniStatus");
                let statusId = mapStatus['Available'];
                //sforce.console.presence.setServicePresenceStatus(statusId);
            }
        });
        $A.enqueueAction(action);
    }
})