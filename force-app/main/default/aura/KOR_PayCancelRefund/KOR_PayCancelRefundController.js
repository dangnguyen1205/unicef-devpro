/************************************************************************************
 * File Name   		: 
 * Author	  		: sj.Kang
 * Date				: 2025-07-04
 * Tester	  		: 
 * Description 		: 
 * Modification Log
 * ===================================================================================
 * Ver      Date            Author          Modification
 * ===================================================================================
   1.0      2025-07-04        sj.Kang            Create
*************************************************************************************/
({

    // history state가 바뀌었을 때 처리
    onPageReferenceChanged: function(component, event, helper) {
        let pageRef = component.get("v.pageReference");
        console.log('pageRef > ',pageRef);
        console.log('pageRef.state > ',pageRef.state);
        console.log('pageRef.state.c__recordId > ',pageRef.state.c__recordId);
        if (pageRef && pageRef.state && pageRef.state.c__recordId) {
            let newRecordId = pageRef.state.c__recordId;
            component.set("v.recordId", newRecordId);
        }
        $A.get('e.force:refreshView').fire();
    },

    fnInit : function(component, event, helper) {
        // 탭 라벨명 설정
        var workspaceAPI = component.find("workspace");
        console.log('workspaceAPI > ' ,workspaceAPI);
        if (workspaceAPI && workspaceAPI.getEnclosingTabId) {
            console.log("현재 컴포넌트는 Service Console (Lightning Console App)에서 실행 중입니다.");
        } else {
            console.log("현재 컴포넌트는 일반 Sales Cloud 페이지에서 실행 중입니다.");
        }
        console.log('workspaceAPI.getEnclosingTabId() > ' , workspaceAPI.getEnclosingTabId());
        workspaceAPI.getEnclosingTabId().then(function(tabId) {
            console.log('tabId > ' , tabId);
            if(tabId == false) {
                console.log('? > ' , tabId);
                component.set("v.isServiceConsole", false);
            }
            workspaceAPI.setTabLabel({
                tabId: tabId,
                label: "결제/환불/취소"
            });
            workspaceAPI.setTabIcon({
                tabId: tabId,
                icon: "custom:custom40",
                iconAlt: "card_details"
            });
        }).catch(function(error) {
            console.log("탭 설정 에러:", error);
        }, 300);

        var pageRef = component.get("v.pageReference");
        var recordId = pageRef && pageRef.state ? pageRef.state.c__recordId : null;
        console.log('pageRef >> ' + pageRef);
        console.log('pageRef.state >> ' + pageRef.state);
        console.log('recordId >> ' + recordId);
        component.set('v.recordId' , recordId);

        //helper.getObjectName(component, event, helper, recordId);
    }

});