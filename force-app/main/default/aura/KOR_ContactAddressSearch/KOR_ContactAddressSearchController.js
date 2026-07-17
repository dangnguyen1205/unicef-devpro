({
    fnInit : function(component, event, helper) {
        console.log('fnInit access');
        helper.fnGetAddressInfo(component);
        helper.fnHandlePostMessage(component, event);
    },

    handleIFrameOnload : function (component) {
        component.set("v.isShowSpinner", false);
    }, 

    fnEditDetail : function (component) {
        const isEditable = component.get("v.isEditable");
        if(isEditable) {
            component.set("v.isOpenEditing", true);
        }
    }, 
    
    fnCancel : function (component) {
        component.set("v.isOpenEditing", false);
    },

    fnOpenDeleteConfirm :  function(component, event, helper) {
        helper.fnOpenConfirm(component, helper);
    },

    fnSave : function(component, event, helper) {
        const isDelete = false;
        helper.fnUpdateHandle(component, isDelete);
    },

    fnRemove : function(component, event, helper) {
        const isDelete = true;
        helper.fnUpdateHandle(component, isDelete);
    },


    fnSearchModalOpen : function (component, event, helper) {
        component.set("v.isShowSpinner", true);
        component.set("v.isAddressSelect", false);
        component.set("v.isAddressSearch", true);
        component.set("v.isModalOpen", true);
    },
    
    fnSearchClose : function(component) {
        console.log('fnSearchClose access');
        component.set("v.isModalOpen", false);
        component.set("v.isAddressSearch", false);
    }, 

})