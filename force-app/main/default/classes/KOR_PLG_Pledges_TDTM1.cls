/*
* ===============================================================
* File Name   : KOR_PLG_Pledges_TDTM1.cls
* Author      : Hoyeon.Park
* Date        : 2025.07.18
* Description : 유니세프 한국위원회 전용 정기후원 트리거 핸들러 (Only Before Action)
* Modification Log
* ===============================================================
* Ver     Date        Author          Modification
* ===============================================================
* 1.0     2025.07.18  Hoyeon.Park     Create
* ===============================================================
*/

global class KOR_PLG_Pledges_TDTM1 extends npsp.TDTM_RunnableMutable {

    private List<npe03__Recurring_Donation__c>   listNew {get;set;}
    private List<npe03__Recurring_Donation__c>    listOld {get;set;}
    private Map<Id, npe03__Recurring_Donation__c> mapNew  {get;set;}
    private Map<Id, npe03__Recurring_Donation__c> mapOld  {get;set;}

    private Boolean isBeforeInsertActionPass = false;
    private Boolean isBeforeUpdateActionPass = false;
    private Boolean isBeforeDeleteActionPass = false;

    global override void run(List<SObject> listNew, List<SObject> listOld, npsp.TDTM_Runnable.Action triggerAction, Schema.DescribeSObjectResult objResult, npsp.TDTM_Runnable.DmlWrapper dmlWrapper) {

        this.listNew = (List<npe03__Recurring_Donation__c>) listNew;
        this.listOld = (List<npe03__Recurring_Donation__c>) listOld;

        if (listNew != null) {
            mapNew = new Map<Id, npe03__Recurring_Donation__c>();
            mapNew.putAll(this.listNew);
        }

        if (listOld != null) {
            mapOld = new Map<Id, npe03__Recurring_Donation__c>();
            mapOld.putAll(this.listOld);
        }

        // BEFORE INSERT Action
        if (triggerAction == npsp.TDTM_Runnable.Action.BeforeInsert) {
            if(!isBeforeInsertActionPass) {
            }
        }
        // BEFORE UPDATE Action
        if (triggerAction == npsp.TDTM_Runnable.Action.BeforeUpdate) {
            if(!isBeforeUpdateActionPass) {
            }
        }
        // BEFORE DELETE Action
        if (triggerAction == npsp.TDTM_Runnable.Action.BeforeDelete) {
            if(!isBeforeDeleteActionPass) {
                // 필요 시 추후 로직 기재
            }
        }
    }
}