/************************************************************************************
 * File Name   		: 
 * Author	  		: sj.Kang
 * Date				: 2025-06-12
 * Tester	  		: 
 * Description 		: 
 * Modification Log
 * ===================================================================================
 * Ver      Date            Author          Modification
 * ===================================================================================
   1.0      2025-06-12        sj.Kang            Create
*************************************************************************************/
({
    fnInit : function(component, event, helper) {
        console.log('Account Validation ');
        component.set('v.showSpinner', true);
        helper.doInit(component, event, helper);

    },

    fnDoValidation : function(component, event, helper) {
        console.log('fnDoValidation start');
        helper.doValidation(component, event, helper);

    },

    fnCancel: function(component, event, helper) {
        helper.gFnCloseModal(component);
    }
});