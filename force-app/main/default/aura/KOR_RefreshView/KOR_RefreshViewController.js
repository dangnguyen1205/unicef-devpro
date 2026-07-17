({
    fnInit : function(component, event, helper) {
        // Refresh the record view
        $A.get("e.force:refreshView").fire();
        
        // Close the quick action modal
        $A.get("e.force:closeQuickAction").fire();
        
    }
})