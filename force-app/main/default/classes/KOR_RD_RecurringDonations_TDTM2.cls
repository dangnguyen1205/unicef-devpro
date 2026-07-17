/**
 * Created by daeu.02 on 2025-06-04.
 */

global class KOR_RD_RecurringDonations_TDTM2 extends npsp.TDTM_RunnableMutable {
    private List<npe03__Recurring_Donation__c> listNew {get;set;}
    private List<npe03__Recurring_Donation__c> listOld {get;set;}
    private Map<Id, npe03__Recurring_Donation__c> mapNew  {get;set;}
    private Map<Id, npe03__Recurring_Donation__c> mapOld  {get;set;}

    private Boolean isAfterInsertActionPass = false;
    private Boolean isAfterUpdateActionPass = false;
    private Boolean isAfterDeleteActionPass = false;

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

        // AFTER INSERT Action
        if (triggerAction == npsp.TDTM_Runnable.Action.AfterInsert) {
            System.debug('After Insert ');
        }
        // AFTER UPDATE Action
        if (triggerAction == npsp.TDTM_Runnable.Action.AfterUpdate) {
            System.debug('After Update ');
        }
        // AFTER UPDATE Action
        if (triggerAction == npsp.TDTM_Runnable.Action.AfterDelete) {
            // 필요 시 관련 로직 기재
        }
    }


}