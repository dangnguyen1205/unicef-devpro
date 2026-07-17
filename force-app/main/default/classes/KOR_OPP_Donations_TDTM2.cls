/************************************************************************************
 * File Name   		: 
 * Author	  		: sj.Kang
 * Date				: 2025-07-23
 * Tester	  		: 
 * Description 		: 
 * Modification Log
 * ===================================================================================
 * Ver      Date            Author          Modification
 * ===================================================================================
 *  1.0      2025-07-23        sj.Kang            Create
 * **********************************************************************************/
global class KOR_OPP_Donations_TDTM2 extends npsp.TDTM_RunnableMutable{

    private static final Integer MANDATE_MAX_SEQ = 8;

    private List<Opportunity>    listNew {get;set;}
    private List<Opportunity>    listOld {get;set;}
    private Map<Id, Opportunity> mapOld  {get;set;}

    private Boolean isBeforeInsertActionPass = false;
    private Boolean isBeforeUpdateActionPass = false;
    private Boolean isBeforeDeleteActionPass = false;

    global override void run(List<SObject> newlist, List<SObject> oldlist, npsp.TDTM_Runnable.Action triggerAction, Schema.DescribeSObjectResult objResult, npsp.TDTM_Runnable.DmlWrapper dmlWrapper) {
        listNew = (List<Opportunity>) newlist;
        listOld = (List<Opportunity>) oldlist;

        if(listOld != null) {
            mapOld = new Map<Id, Opportunity>();
            mapOld.putAll(listOld);
        }

        // AfterInsert Action
        if (triggerAction == npsp.TDTM_Runnable.Action.AfterInsert) {


        }
        // AfterUpdate Action
        if (triggerAction == npsp.TDTM_Runnable.Action.AfterUpdate) {
            setDonationCloseDate();
        }
        // AfterDelete Action
        if (triggerAction == npsp.TDTM_Runnable.Action.AfterDelete) {
        }
    }

    /*
    * 1. [NPSP] Payment 에서 청구가 실패 혹은 성공 되었을 때, 상위 Opportunity 의 상태를 Closed Won, Closed Lost 상태로 변경,
    *
    * 2. [Standard] Opportunity Stage 가 Closed Won, Closed Lost 되었을 때, ClosedDate 를 무조건 오늘로 찍어줌
    *   - 해당 설정을 끌 수도 없고, 강제로 Before trigger 에서 잡기도 불가능
    *   - 부득이하게 After Trigger 에서 AskDate <-> ClosedDate 가 다를 때, 강제로 자기자신의 값을 업데이트 하는 로직으로 변경
    * 3. 테스트 성공 지속적인 모니터링 중
     */
    private void setDonationCloseDate() {
        List<Opportunity> listTarget = new List<Opportunity>();
        for(Opportunity obj : listNew) {
            if(obj.CloseDate != obj.npsp__Ask_Date__c && obj.CloseDate != null && obj.npsp__Ask_Date__c != null &&
                    (mapOld == null || mapOld.get(obj.Id).StageName != obj.StageName) && (obj.StageName =='Closed Won' || obj.StageName == 'Closed Lost')) {
                Opportunity updateOpp = new Opportunity();
                updateOpp.Id = obj.Id;
                updateOpp.CloseDate = obj.npsp__Ask_Date__c;
                listTarget.add(updateOpp);
            }
        }
        if(!listTarget.isEmpty()) {
            update listTarget;
        }
    }

}