global class KOR_SH_SendHistory_TDTM1 extends npsp.TDTM_RunnableMutable {
    
    private List<KOR_Send_History__c> listNew {get;set;}
    private List<KOR_Send_History__c> listOld {get;set;}
    private Map<Id, KOR_Send_History__c> mapOld {get;set;}

    global override void run(List<SObject> listNew, List<SObject> listOld, npsp.TDTM_Runnable.Action triggerAction, Schema.DescribeSObjectResult objResult, npsp.TDTM_Runnable.DmlWrapper dmlWrapper) {
        
        this.listNew = (List<KOR_Send_History__c>) listNew;
        if (triggerAction == npsp.TDTM_Runnable.Action.BeforeInsert) {}
    }
}

// ~Sprint 2 미진행 사항
// 후원 중단 알림톡
// 기부금영수증 발송 완료 알맅톡