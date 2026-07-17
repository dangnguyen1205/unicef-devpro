/**
 * Created by Tony on 2025-06-05.
 */
({
    
    fnInit: function(cmp, event, helper) {
        cmp.set('v.searchResults', []);
        cmp.set('v.callHistoryList', []);
        helper.getOmniChannelStatus(cmp);
        helper.handleOutgoingCalls(cmp);
    },
    
    fnStatusChange : function(component, event, helper){
        component.set('v.searchResults', []);
        component.set('v.callHistoryList', []);
        component.set("v.showDialPad", false);
        component.set("v.showArsPanel", false);
        component.set("v.showTransfer", false);
        //VF Page 로 이벤트 전달

        let agentStatus = component.get("v.agentStatus");
        component.set("v.previousStatus", component.get("v.agentStatus"));
        let data = {
            'type' : 'AGENT',
            'statusType' : component.get("v.agentStatus")
        };

        let strStatus;
        if (agentStatus == 'Outbound') {
            strStatus = 'Available';
        } else {
            strStatus = 'Busy';
        }
        let mapStatus = component.get("v.omniStatus");
        let statusId = mapStatus[strStatus];

        //sforce.console.presence.setServicePresenceStatus(statusId);
        
        helper.sendToVfPage(data);
    },
    
    fnGoCase : function(component, event, helper){
        var selectItem =  event.currentTarget;
        var caseId = selectItem.dataset.caseid;
        if(caseId == undefined || caseId == ""){
            return;
        }
        sforce.opencti.screenPop({
            type : sforce.opencti.SCREENPOP_TYPE.SOBJECT,
            params : { recordId : caseId },
            callback : function(r1) {
                //self.saveTask(cmp);
            }
        });
    },
    
    fnArsClick : function(component, event, helper){
        component.set("v.showArsPanel", !component.get("v.showArsPanel"));
        component.set("v.showConferencePanel", false);
        component.set("v.showAgentListPanel", false);
        component.set('v.showTransfer', false);
    },

    muteClick: function(component, event, helper){

    },

    fniIvrSsn: function(component, event, helper){
        var data = {
            'type' : 'IVR',
            'callType' : 'ssn'
        };
        helper.sendToVfPage(data);
    },

    fnIvrAccount: function(component, event, helper){
        var data = {
            'type' : 'IVR',
            'callType' : 'account'
        };
        helper.sendToVfPage(data);
    },

    fnIvrReturn: function(component, event, helper){
        var data = {
            'type' : 'IVR',
            'callType' : 'return',
        };
        helper.sendToVfPage(data);
    },

    transferCold: function(component, event, helper){
        var data = {
            'type' : 'TRANSFER',
            'transferType' : 'Cold',
            'txNumber' : component.get('v.txNumber')
        };
        helper.sendToVfPage(data);
    },

    transferWarm: function(component, event, helper){
        helper.fnUpdateCaseToTransfer(component, event, helper);
    },

    transferCancel: function(component, event, helper){
        component.set('v.isShowTxBtn', false);
        var data = {
            'type' : 'TRANSFER',
            'transferType' : 'Cancel'
        };
        helper.sendToVfPage(data);
    },

    transferComplete: function(component, event, helper){
        var data = {
            'type' : 'TRANSFER',
            'transferType' : 'Complete'
        };
        helper.sendToVfPage(data);
    },


    transferToggle: function(component, event, helper){
        var data = {
            'type' : 'TRANSFER',
            'transferType' : 'Toggle'
        };
        helper.sendToVfPage(data);
    },


    transfer3Connect: function(component, event, helper){
        var data = {
            'type' : 'TRANSFER',
            'transferType' : '3Connect'
        };
        helper.sendToVfPage(data);
    },


    
    fnReceiveCtiEvent : function(component, event, helper){
        var data =  event.getParam('data');
        console.log("############## phonePanel.cmp => CTI Event Receive ################");
        console.log(JSON.stringify(data));
        if(data.type == 'RINGING'){
            if (data.callInfo.argPhoneNo) {
                var callInfo = data.callInfo;
                if (callInfo.callId != component.get("v.callId")) {
                    component.set("v.caseId", "");
                    component.set("v.objCont", {});
                    component.set("v.callStatus", "CALL");
                    component.set("v.answerYn", false);
                    component.set("v.disableBtn", true);
                    component.set("v.ctiCallInfo", callInfo);
                    helper.createIBCase(component, callInfo, "Inbound Call");
                    component.set("v.callId", callInfo.callId);
                }
            }
        }
        else if(data.type == 'LOGOUT'){
            sforce.opencti.disableClickToDial();
            component.getEvent('renderPanel').setParams({
                type: 'c:KOR_CtiLoginPanel',
                attributes : {
                    'ctiId' : component.get("v.ctiId"),
                    'internalPhoneNo' : component.get("v.internalPhoneNo")
                }
            }).fire();
            component.destroy();
        }
        else if(data.type == 'CLEARCALL'){

            helper.fnUpdateCallEndTime(component, event, helper);

            component.set("v.inputValue", "");
            component.set("v.showTransfer", false);
            component.set("v.showArsPanel", false);
            component.set("v.answerYn", false);
            component.set("v.ctiCallInfo", "");
            component.set("v.callStatus", "");
            component.set("v.callInfo", "");
            component.set("v.caseId", "");
            component.set("v.callDisabled", false);
            component.set("v.disableBtn", false);
            component.set("v.coldBtnDisabled", true);
            component.set("v.warmBtnDisabled", true);
            component.set("v.holdBtnDisabled", true);
            component.set("v.recordBtnDisabled", true);
            component.set("v.ivrSsnBtnDisabled", true);
            component.set("v.ivrAccountBtnDisabled", true);
            component.set("v.ivrReturnBtnDisabled", true);
            component.set("v.ivrBtnDisabled", true);
            component.set("v.transferBtnDisabled", true);
            component.set("v.callId", '');
        }
        else if (data.type == 'OMNICHG') {
            /*
            let strAgentStatus;

            if (data.statusType == 'Available') {
                strAgentStatus = 'Outbound';
            } else {
                strAgentStatus = 'NotReady';
            }

            component.set("v.agentStatus", strAgentStatus);
            var data = {
                'type' : 'AGENT',
                'statusType' : strAgentStatus
            };
            helper.sendToVfPage(data);*/
            
        } else if(data.type == "OBCALL"){
            if(data.result){
                component.set("v.callStatus", "CALL");
                component.set('v.callDisabled',true);
                $A.createComponent(
                    "c:KOR_InboundCallInfo",
                    {
                        'callInfo' : data.callInfo,
                        'caseId' : component.get("v.caseId")
                    },
                    function(newCmp){
                        component.set("v.callInfo", newCmp);
                    }
                );
                
                var caseId = component.get("v.caseId");
                if (caseId) {
                    sforce.opencti.screenPop({
                        type : sforce.opencti.SCREENPOP_TYPE.SOBJECT,
                        params : { recordId : caseId },
                        callback : function(r1) {
                            if (r1.success) {
                                console.log("screen pop ok");
                            }
                            else{
                                console.log("screen pop error => ");
                                console.log(JSON.stringify(r1));
                            }
                        }
                    });
                }

                window.setTimeout(
                    $A.getCallback(function() {
                        component.set("v.answerYn", true);
                    }), 3000
                );
            } else {
                component.set('v.callDisabled',false);
                component.getEvent('renderPanel').setParams({
                    toast : {type : 'error', message : data.message}
                }).fire();
            }
            
        } else if (data.type == "NOTREADY") {
            component.set("v.agentStatus", 'NotReady');
            component.set("v.inputValue", "");
            component.set("v.showTransfer", false);
            component.set("v.showArsPanel", false);
            component.set("v.answerYn", false);
            component.set("v.ctiCallInfo", "");
            component.set("v.callStatus", "");
            component.set("v.callInfo", "");
            component.set("v.coldBtnDisabled", true);
            component.set("v.warmBtnDisabled", true);
            component.set("v.holdBtnDisabled", true);
            component.set("v.recordBtnDisabled", true);
            component.set("v.ivrSsnBtnDisabled", true);
            component.set("v.ivrAccountBtnDisabled", true);
            component.set("v.ivrReturnBtnDisabled", true);
            component.set("v.ivrBtnDisabled", true);
            component.set("v.transferBtnDisabled", true);
            component.set("v.callId", '');
            component.set("v.caseId", "");
            component.set("v.disableBtn", false);
            let mapStatus = component.get("v.omniStatus");
            let statusId = mapStatus['Busy'];
            //sforce.console.presence.setServicePresenceStatus(statusId);
        } else if (data.type == "CUSTOMER_CONNECT") {

            helper.fnUpdateCallStartTime(component, event, helper);

            component.set("v.coldBtnDisabled", false);
            component.set("v.warmBtnDisabled", false);
            component.set("v.holdBtnDisabled", false);
            component.set("v.recordBtnDisabled", false);
            component.set("v.ivrSsnBtnDisabled", false);
            component.set("v.ivrAccountBtnDisabled", false);
            component.set("v.ivrBtnDisabled", false);
            component.set("v.transferBtnDisabled", false);
            let mapStatus = component.get("v.omniStatus");
            let statusId = mapStatus['Calling'];
            //sforce.console.presence.setServicePresenceStatus(statusId);
            // component.set("v.ivrReturnBtnDisabled", false);
        } else if (data.type == "SET_SESSION") {
            component.set("v.ivrSsnBtnDisabled", data.ss);
            component.set("v.ivrAccountBtnDisabled", data.aa);
            component.set("v.ivrReturnBtnDisabled", data.rr);
        } else if (data.type == "AGENT_TRANSFER") {
            var actions = data.data || [];
            component.set("v.isShowTxCancel", actions.includes("TxCancel"));
            component.set("v.isShowTxComplete", actions.includes("TxComplete"));
            component.set("v.isShowTxToggle", actions.includes("TxToggle"));
            component.set("v.isShowTx3Connect", actions.includes("Tx3Connect"));
        } else if (data.type == "TEST_CALL") {
            component.set("v.inputValue", '01076261139');
            helper.outBoundDialWork(component, helper);
        }
        
    },

    fnTransfer: function(component, event, helper){
        component.set('v.showTransfer', true);
        component.set('v.isShowTxBtn', false);
        component.set('v.showArsPanel', false);
    },

    fnHold: function(component, event, helper){
        var data = {
            'type' : 'HOLD'
        };
        component.set('v.isHold', !component.get('v.isHold'));
        helper.sendToVfPage(data);
    },

    fnRecord: function(component, event, helper){
        var data = {
            'type' : 'RECORD'
        };
        component.set('v.isRecord', !component.get('v.isRecord'));
        helper.sendToVfPage(data);
    },

    fnLogOut : function(component, event, helper){
        component.set("v.showLogoutBtn", false);
        if (event.getSource().getLocalId() == 'logout_confirm') {
            helper.softPhoneLogOut(component);
        }
    },
    
    fnClickLogOut : function(component, event, helper){
        if (component.get("v.showLogoutBtn") == false) {
            component.set("v.showLogoutBtn", true);
        } else {
            component.set("v.showLogoutBtn", false);
        }
    },
    
    fnPhoneEvent: function(component, event, helper){
        var attr = event.getParam("attr");
        console.log("###################[phonepanel] own event #######################");
        console.log(JSON.stringify(attr));
        console.log('type :: ' + attr.type);
        if(attr.type && attr.type == "OBCall"){
            //VF Page 로 이벤트 전달
            var data = {
                'type' : 'OBCALL',
                'telNo' : attr.phone,
                'showTel' : attr.showTel,
                'callInfo' : attr.callInfo
            };
            helper.sendToVfPage(data);
        }

        else if(attr.type && attr.type == "IBCall"){
            component.set("v.callStatus", "CALL");
            console.log('20250619_'+attr.callInfo);
            console.log('caseId2: '+component.get("v.caseId"));
            $A.createComponent(
                "c:KOR_InboundCallInfo",
                {
                    'callInfo' : attr.callInfo,
                    'caseId' : component.get("v.caseId")
                },
                function(newCmp){
                    component.set("v.callInfo", newCmp);
                    console.log('20250619_'+ component.get("v.callInfo"));
                }
            );
        }
        else if(attr.type && attr.type == "EndCall"){
            component.set("v.callStatus", "");
            component.set("v.callInfo", "");
            component.set('v.callDisabled', false);
            component.set("v.disableBtn", false);
            component.set("v.agentStatus", 'NotReady');
            component.set("v.callId", '');
            component.set("v.coldBtnDisabled", true);
            component.set("v.showTransfer", false);
            component.set("v.showArsPanel", false);
            component.set("v.warmBtnDisabled", true);
            component.set("v.holdBtnDisabled", true);
            component.set("v.recordBtnDisabled", true);
            component.set("v.ivrSsnBtnDisabled", true);
            component.set("v.ivrAccountBtnDisabled", true);
            component.set("v.ivrReturnBtnDisabled", true);
            component.set("v.ivrBtnDisabled", true);
            component.set("v.transferBtnDisabled", true);
            
            //VF Page 로 이벤트 전달
            var data = {
                'type' : 'EndCall'
            };
            helper.sendToVfPage(data);
        }
        else if(attr.type && attr.type == "AnswerCall"){
            //VF Page 로 이벤트 전달
            var data = {
                'type' : 'AnswerCall'
            };
            helper.sendToVfPage(data);
            component.set("v.answerYn", true);
        } else if(attr.type == 'LinkToCase'){
            var action = component.get("c.linkCaseToContact");
            action.setParams({
                caseId: attr.caseId,
                contactId: attr.contactId
            });

            action.setCallback(this, function(response) {
                var state = response.getState();
                if (state === "SUCCESS") {
                    component.getEvent('renderPanel').setParams({
                        toast : {type : 'success', message : "성공적으로 처리되었습니다."}
                    }).fire();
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
            
                } else {
                    component.getEvent('renderPanel').setParams({
                        toast : {type : 'error', message : "오류가 발생했습니다."}
                    }).fire();
                }
            });

            $A.enqueueAction(action);
            
        } else if(attr.type == 'CreateOBCase'){
            helper.createOBCase(component, attr.contactId);
        }
    },
    
    fnCallReceive : function(component, event, helper){
        if(component.get("v.answerYn")){
            return;
        }
        component.set("v.showreceiveBtn", false);

        var caseId = component.get("v.caseId");

        sforce.opencti.screenPop({
            type : sforce.opencti.SCREENPOP_TYPE.SOBJECT,
            params : { recordId : caseId },
            callback : function(r1) {
                if (r1.success) {
                    console.log("screen pop success => ");
                    var attributes = {
                        'type' : 'AnswerCall'
                    };
                    var evt = component.getEvent("phoneEvent");
                    evt.setParams({
                        attr : attributes
                    }).fire();
                }
                else{
                    console.log("screen pop error => ");
                    console.log(JSON.stringify(r1));
                    var attributes = {
                        'type' : 'AnswerCall'
                    };
                    var evt = component.getEvent("phoneEvent");
                    evt.setParams({
                        attr : attributes
                    }).fire();
                }
            }
        });
    },
    
    fnCallReject : function(component, event, helper){
        var attributes = {
            'type' : 'EndCall'
        };
        var evt = component.getEvent("phoneEvent");
        evt.setParams({
            attr : attributes
        }).fire();
    },
    
    handleKeyClick: function(component, event, helper) {
        //controller에서 api 호출
        //component.set('v.inputValue', component.get('v.inputValue') + event.getParam('value'));
        //helper.updateButtonStatus(component, component.get("v.inputValue"));
    },

    
    handleKeyUp: function(component, event, helper) {
        //helper.updateButtonStatus(component, component.find('keyboardInput').get("v.value"));
        if (event.getParams().keyCode == 13) { //enter
            console.log(event.getParams());
            helper.outBoundDialWork(component, helper);
        }
    },
    
    outBoundDialing: function(component, event, helper) {
        //component.set("v.obDeliveredCheck", 'ORIGINATED'); // OB 연결 성공 여부 초기화
        helper.outBoundDialWork(component, helper);
    },
    
    fnTest : function(component, event, helper){
        var obj = {
            'type' : 'RINGING',
            'callInfo' : {
                argPhoneNo : '21011111111333'
            }
        };  
        var evt = $A.get("e.c:KOR_CtiReceiveEvent");
        evt.setParams({
            data : obj
        });
        evt.fire();
    }
})