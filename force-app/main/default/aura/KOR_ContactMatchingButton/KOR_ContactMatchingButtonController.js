({
	fnInit : function(component, event, helper) {
        helper.fnInit(component, event, helper);
	}, 
    
    fnOpenModal : function(component, event, helper) {
		component.set("v.isModalOpen", true);
	},
    
    fnSearch : function(component, event, helper) {
        component.set("v.currentSearchText", component.get("v.searchText"));
        component.set("v.pageNumber", 1);
		helper.fnSearch(component, component.get("v.searchText"));
	},
    
    handleCheckboxClick: function(component, event, helper) {
        let index = event.getSource().get("v.name");
        let data = component.get("v.data");
		component.set("v.contactId", data[index].Id);
        data.forEach((row, i) => {
            row.isChecked = (parseInt(index, 10) === i);
        });

        component.set("v.data", data);
    },
            
    fnViewContact : function(component, event, helper) {
        let index = event.getSource().get("v.name");
        let data = component.get("v.data");
		helper.openViewDetail(component, data[index].Id);
	},
            
	fnViewAccount : function(component, event, helper) {
		let index = event.getSource().get("v.name");
        let data = component.get("v.data");
		helper.openViewDetail(component, data[index].AccountId);
	},
            
    previousPage: function(component, event, helper) {
            var pageNumber = component.get("v.pageNumber");
            component.set("v.pageNumber", pageNumber - 1);
            helper.fnSearch(component, component.get("v.currentSearchText"));
	},

    nextPage: function(component, event, helper) {
        var pageNumber = component.get("v.pageNumber");
        var pageSize = component.get("v.pageSize");
        var totalRecords = component.get("v.totalRecords");
        var maxPage = component.get("v.maxPage");
        
        if(pageNumber < maxPage) {
            component.set("v.pageNumber", pageNumber + 1);
            helper.fnSearch(component, component.get("v.currentSearchText"));
        }
    },

    fnCancel : function(component, event, helper) {
        component.set("v.data", []);
        component.set("v.totalRecords", 0);
        component.set("v.maxPage", 0);
        component.set("v.pageNumber", 0);
        component.set("v.searchText", '');
        component.set("v.contactId", '');
        component.set("v.isModalOpen", false);
        component.set("v.showSpinner", false);
    },
            
    fnLinkToCase : function(component, event, helper) {
        helper.fnLinkToCase(component, event, helper);
    },
    
})