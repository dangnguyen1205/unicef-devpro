({
	fnInit : function(component, event, helper) {
        var fieldName = component.get("v.fieldName");
        var rec = component.get("v.rec");
        if (rec) {
            if (fieldName.type == 'REFERENCE' && rec[fieldName.relName]) {
                component.set("v.fieldValue", rec[fieldName.relName].Name);
                component.set("v.fieldLink", '/' + rec[fieldName.value]);
            } else {
                component.set("v.fieldValue", rec[fieldName.value]);
            }
        }
    },
})