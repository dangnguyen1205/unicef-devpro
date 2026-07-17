({
    closeQuickAction: function(component, event, helper) {
        const isRefreshView = event.getParam('isRefreshView')

        if (isRefreshView) {
            $A.get('e.force:refreshView').fire();
        }
        $A.get("e.force:closeQuickAction").fire();
    }

    // doInit : function(component, event, helper) {
    //     var workspaceAPI = component.find("workspace");
    //     workspaceAPI.getFocusedTabInfo().then(function(response) {
    //         var focusedTabId = response.tabId;
    //         var parentTabId = response.parentTabId;

    //         component.set('v.focusedTabId' , focusedTabId);
    //         component.set('v.parentTabId' , parentTabId);
    //     }).catch(function(error) {
    //         console.error("Error", error);
    //     });
    // }
})