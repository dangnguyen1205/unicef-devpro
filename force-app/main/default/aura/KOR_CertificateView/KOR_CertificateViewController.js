({
    fnInit : function(component, event, helper) {
        helper.getCertificateInitData(component);
    }, 

    handleIFrameOnload : function (component, event, helper) {
        console.log('handleIFrameOnload access');
        component.set("v.isShowSpinner", false);
    },

})