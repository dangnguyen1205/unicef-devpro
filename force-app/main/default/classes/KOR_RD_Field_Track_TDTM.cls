global class KOR_RD_Field_Track_TDTM extends npsp.TDTM_RunnableMutable {

    private List<npe03__Recurring_Donation__c>    listNew {get;set;}
    private List<npe03__Recurring_Donation__c>    listOld {get;set;}
    private Map<Id, npe03__Recurring_Donation__c> mapOld  {get;set;}

    global override void run(List<SObject> listNew, List<SObject> listOld, npsp.TDTM_Runnable.Action triggerAction, Schema.DescribeSObjectResult objResult, npsp.TDTM_Runnable.DmlWrapper dmlWrapper) {

        this.listNew = (List<npe03__Recurring_Donation__c>) listNew;
        this.listOld = (List<npe03__Recurring_Donation__c>) listOld;

        if (listOld != null) {
            mapOld = new Map<Id, npe03__Recurring_Donation__c>();
            mapOld.putAll(this.listOld);
        }

        // BEFORE INSERT Action
        if (triggerAction == npsp.TDTM_Runnable.Action.AfterInsert) {
            doFieldTracking(listNew, mapOld);
        }
        // BEFORE UPDATE Action
        if (triggerAction == npsp.TDTM_Runnable.Action.AfterUpdate) {
            doFieldTracking(listNew, mapOld);
        }
    }

    private void doFieldTracking(List<SObject> listNew, Map<Id, SObject> mapOld) {
        try {
            KOR_UTIL_FieldTracking.doFieldTrackingInsert(listNew, mapOld);
        }
        catch (Exception e) {
            system.debug('[npe03__Recurring_Donation__c] doFieldTracking error\n' + e.getStackTraceString());
        }
    }
}