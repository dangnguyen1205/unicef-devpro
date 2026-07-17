/**
 * Created by Tony on 2025-06-05.
 */


({
    fnInit : function(component, event, helper){
//        console.log("############# InboundCallInfo #############");
        console.log(JSON.stringify(component.get("v.callInfo")));
    },

    handleLinkToCase: function(component, event, helper) {
        event.stopPropagation();
        event.preventDefault();
        const contactId = event.getSource().get("v.value");
        var caseId = component.get("v.caseId");
        var attributes = {
            'type' : 'LinkToCase',
            'contactId' : contactId,
            'caseId' : caseId
        };
        var evt = component.getEvent("phoneEvent");
        evt.setParams({
            attr : attributes
        }).fire();
    },

    handleCreateCase: function(component, event, helper) {
        event.stopPropagation();
        event.preventDefault();
        const contactId = event.getSource().get("v.value");
        var attributes = {
            'type' : 'CreateOBCase',
            'contactId' : contactId
        };
        var evt = component.getEvent("phoneEvent");
        evt.setParams({
            attr : attributes
        }).fire();
    },

    fnCallReceive : function(component, event, helper){
        /*if(component.get("v.answerYn")){
            return;
        }
        let button = component.find("btnAnswer");
        button.set('v.disabled',true);*/
        var attributes = {
            'type' : 'AnswerCall'
        };
        var evt = component.getEvent("phoneEvent");
        evt.setParams({
            attr : attributes
        }).fire();

        /*sforce.opencti.setSoftphonePanelVisibility({
            visible : false
        });

        component.set("v.answerYn", true);*/
    },

    fnCreateCase : function(component, event, helper){
        console.log('--------fnCreateCase[s]--------');
        console.log(component.get("v.answerYn"));
        if(component.get("v.answerYn")){
            return;
        }
        var selectItem =  event.currentTarget;
        var idx = selectItem.dataset.index;

        var callInfo = component.get("v.callInfo");
        var contact;
        var isUnknown = false; // Unknown 유저 처리 필요?
        if (callInfo.contactList.length == 1) {
            contact = callInfo.contactList[idx];
            component.set("v.selCustNo", contact.Id);
        } else if (callInfo.contactList.length == 0) {
            isUnknown = true;
        }

        var attributes = {
            'type' : 'SELCUST',
            'objCont' : contact,
            'isUnknown' : isUnknown
        };
        if (callInfo.callType && callInfo.callType == "OB") {
            attributes.type = 'SELCUST_OB';
            attributes.phoneNo = callInfo.phone;
        }
        var evt = component.getEvent("phoneEvent");
//        evt.setParams({
//            attr : attributes
//        }).fire();
        component.set("v.answerYn", true);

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

    fnRedirectToContact : function(component, event, helper){
        const contactId = event.currentTarget.dataset.id;
        console.log('contactId: '+contactId);
        if (contactId != null) {
            sforce.opencti.screenPop({
                type : sforce.opencti.SCREENPOP_TYPE.SOBJECT,
                params : { recordId : contactId },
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
    }
});