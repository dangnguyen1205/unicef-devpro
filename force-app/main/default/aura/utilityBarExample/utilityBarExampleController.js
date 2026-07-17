/************************************************************************************
 * File Name   		: 
 * Author	  		: sj.Kang
 * Date				: 2025-07-14
 * Tester	  		: 
 * Description 		: 
 * Modification Log
 * ===================================================================================
 * Ver      Date            Author          Modification
 * ===================================================================================
   1.0      2025-07-14        sj.Kang            Create
*************************************************************************************/
({
    handleClick : function(component, event, helper) {
        component.set("v.message", "Button Clicked!");
    },
    handleUpdate : function(component, event, helper) {
        var msg = event.getParam("message");
        component.set("v.receivedMessage", msg);
        component.set("v.ClickSum", component.get("v.ClickSum")+ 1);
    },
    handleMessageUpdate : function(component, event, helper) {
        var messageText = event.getParam('detail').message;
        component.set("v.message", messageText);
    },
    handleChanged: function(component, message, helper) { 
        console.log('handleChanged message>>' + message);
        console.log('handleChanged >>' + message.getParam("recordData").value);
        // Read the message argument to get the values in the message payload
        if (message != null && message.getParam("recordData") != null) {
            component.set("v.recordValue", message.getParam("recordData").value);
        }
    }

})