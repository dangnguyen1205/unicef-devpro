/************************************************************************************
 * File Name   		: 
 * Author	  		: sj.Kang
 * Date				: 2025-06-20
 * Tester	  		: 
 * Description 		: 
 * Modification Log
 * ===================================================================================
 * Ver      Date            Author          Modification
 * ===================================================================================
   1.0      2025-06-20        sj.Kang            Create
*************************************************************************************/
({
    fnInit : function(component, event, helper) {
        helper.gFnInit(component);
    },
    fnCancel: function(component, event, helper) {
        helper.gFnCloseModal(component);
    },
    fnIssuance: function(component, event, helper) {
        helper.gFnIssuance(component);
    }
});