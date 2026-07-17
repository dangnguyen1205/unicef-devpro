global class KOR_CON_Field_Track_TDTM extends npsp.TDTM_RunnableMutable {

    private List<Contact>    listNew {get;set;}
    private List<Contact>    listOld {get;set;}
    private Map<Id, Contact> mapOld  {get;set;}

    global override void run(List<SObject> listNew, List<SObject> listOld, npsp.TDTM_Runnable.Action triggerAction, Schema.DescribeSObjectResult objResult, npsp.TDTM_Runnable.DmlWrapper dmlWrapper) {

        this.listNew = (List<Contact>) listNew;
        this.listOld = (List<Contact>) listOld;

        if (listOld != null) {
            mapOld = new Map<Id, Contact>();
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
            system.debug('[Contact] doFieldTracking error\n' + e.getStackTraceString());
        }
    }
}