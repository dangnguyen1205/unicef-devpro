/*
Copyright 2016 salesforce.com, inc. All rights reserved.

Use of this software is subject to the salesforce.com Developerforce Terms of Use and other applicable terms that salesforce.com may make available, as may be amended from time to time. You may not decompile, reverse engineer, disassemble, attempt to derive the source code of, decrypt, modify, or create derivative works of this software, updates thereto, or any part thereof. You may not use the software to engage in any development activity that infringes the rights of a third party, including that which interferes with, damages, or accesses in an unauthorized manner the servers, networks, or other properties or services of salesforce.com or any third party.

WITHOUT LIMITING THE GENERALITY OF THE FOREGOING, THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED. IN NO EVENT SHALL SALESFORCE.COM HAVE ANY LIABILITY FOR ANY DAMAGES, INCLUDING BUT NOT LIMITED TO, DIRECT, INDIRECT, SPECIAL, INCIDENTAL, PUNITIVE, OR CONSEQUENTIAL DAMAGES, OR DAMAGES BASED ON LOST PROFITS, DATA OR USE, IN CONNECTION WITH THE SOFTWARE, HOWEVER CAUSED AND, WHETHER IN CONTRACT, TORT OR UNDER ANY OTHER THEORY OF LIABILITY, WHETHER OR NOT YOU HAVE BEEN ADVISED OF THE POSSIBILITY OF SUCH DAMAGES.
*/

({
    // Bring up the CTI login panel.
    init: function(cmp, event, helper) {
        console.log('demoAdapterController:init');
        console.log('demoAdapterController:ctiId' + cmp.get('v.ctiId'));

        cmp.getEvent('renderPanel').setParams({
            type: 'c:KOR_CtiLoginPanel',
            attributes:{
                //'ctiId': cmp.get('v.ctiId'),
                //'internalPhoneNo' : cmp.get('v.internalPhoneNo')
            }
        }).fire();

        sforce.opencti.setSoftphonePanelLabel({
            label: 'Unicef SoftPhone'
        });

        // sforce.opencti.setSoftphonePanelVisibility({
        //     visible : true,
        //     callback : function(response){
        //     }
        // });
        // 
        

        var omnichange = function(payload){
            cmp.set("v.omniStatus", payload.statusApiName);
        };
        sforce.console.addEventListener(sforce.console.ConsoleEvent.PRESENCE.STATUS_CHANGED, omnichange);
    },

    fnOmniStatusChange : function(component, event, helper){
        console.log("=========omni change===========");
        var attributes = {
            'type' : 'OMNICHG',
            'statusType' : event.getParam("value")
        };
        var lightningAppExternalEvent = $A.get("e.c:KOR_CtiReceiveEvent");
        lightningAppExternalEvent.setParams({'data':attributes});
        lightningAppExternalEvent.fire();
    },

    // VF Page 에서 이벤트 수신
    fnReceiveVfEvent : function(component, event, helper){
        var data =  event.getParam('data');
        console.log('################# demoAdapter.cmp ['+data.type+'] receive event ###################');
        console.log(JSON.stringify(event.getParam('data')));
        if(data.type == "LOGIN"){
            // data.result = true; // 테스트 용
            component.set('v.showSpinner', false);

            if(data.result){
                sforce.opencti.enableClickToDial({callback: function() {
                    component.getEvent('renderPanel').setParams({
                        type : 'c:KOR_PhonePanel',
                        attributes : {
                            'ctiId' : data.ctiId,
                            'internalPhoneNo' : data.internalPhoneNo
                        }
                    }).fire();
                    }
                });
            }else{
                component.getEvent('renderPanel').setParams({
                    toast : {type : 'error', message : '[로그인 실패] 새로고침 후 다시 로그인 바랍니다.'}
                }).fire();
            }
        }
        else if(data.type == "MESSAGE"){
            component.getEvent('renderPanel').setParams({
                toast : {type : data.msgType, message : data.msg}
            }).fire();
        }
        else if(data.type == "ERROR"){
            component.getEvent('renderPanel').setParams({
                toast : {type : 'error', message : data.msg}
            }).fire();

            var lightningAppExternalEvent = $A.get("e.c:KOR_CtiReceiveEvent");
            lightningAppExternalEvent.setParams({'data':data});
            lightningAppExternalEvent.fire();
        }
        else if(data.type == "WS_DISCONNECT"){
            //개발에만 주석
            sforce.opencti.disableClickToDial({callback: function() {
                component.getEvent('renderPanel').setParams({
                    toast : {type : 'info', message : data.msg}
                }).fire();
                }
            });
             //phone panel로 이벤트 전달 패널에 재접속 display
            var lightningAppExternalEvent = $A.get("e.c:KOR_CtiReceiveEvent");
            lightningAppExternalEvent.setParams({'data':data});
            lightningAppExternalEvent.fire();
        }
        else{
            //phone panel로 이벤트 전달
            var lightningAppExternalEvent = $A.get("e.c:KOR_CtiReceiveEvent");
            lightningAppExternalEvent.setParams({'data':data});
            lightningAppExternalEvent.fire();
        }
    },

    renderPanel: function(cmp, event, helper) {
        var params = event.getParams();
        helper.renderPanel(cmp, params);
    }
})