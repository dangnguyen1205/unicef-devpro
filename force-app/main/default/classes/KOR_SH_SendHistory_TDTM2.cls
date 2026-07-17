global class KOR_SH_SendHistory_TDTM2 extends npsp.TDTM_RunnableMutable {
    
    private List<KOR_Send_History__c> listNew {get;set;}
    private List<KOR_Send_History__c> listOld {get;set;}
    private Map<Id, KOR_Send_History__c> mapOld {get;set;}

    global override void run(List<SObject> listNew, List<SObject> listOld, npsp.TDTM_Runnable.Action triggerAction, Schema.DescribeSObjectResult objResult, npsp.TDTM_Runnable.DmlWrapper dmlWrapper) {
        
        this.listNew = (List<KOR_Send_History__c>) listNew;
        this.listOld = (List<KOR_Send_History__c>) listOld;

        if(mapOld != null) {
            this.mapOld = new Map<Id, KOR_Send_History__c>();
            this.mapOld.putAll(this.listOld);
        }

        // BEFORE INSERT Action
        if (triggerAction == npsp.TDTM_Runnable.Action.AfterInsert) {
            // 필요 시 관련 로직 기재
        }
    }
}