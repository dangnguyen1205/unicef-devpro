global class KOR_Case_TriggerHandler extends npsp.TDTM_RunnableMutable {

    public static Boolean isRunning = false;

    private List<Case> listNew {get;set;}
    private Map<Id, Case> mapOld {get;set;}

    global override void run(List<SObject> listNew, List<SObject> listOld, npsp.TDTM_Runnable.Action triggerAction, Schema.DescribeSObjectResult objResult, npsp.TDTM_Runnable.DmlWrapper dmlWrapper) {
        this.listNew = (List<Case>) listNew;

        if (listOld != null) {
            this.mapOld = new Map<Id, Case>((List<Case>)listOld);
        }

        if (triggerAction == npsp.TDTM_Runnable.Action.BeforeInsert ||
            triggerAction == npsp.TDTM_Runnable.Action.BeforeUpdate) {
            doSetSpecialActionNotes(triggerAction);
        }
    }


    /**
     * @description Compares old and new Special Action Notes, highlights new content line by line,
     * and prefixes each line with the current timestamp (YYYY-MM-DD HH:MM:SS).
     */
    private void doSetSpecialActionNotes(npsp.TDTM_Runnable.Action triggerAction) {

        if (isRunning) {
            return;
        }

        List<Case> contactChangeCases = new List<Case>();
        Set<Id> contactIds = new Set<Id>();

        for (Case tempCase : this.listNew) {
            if ((triggerAction == npsp.TDTM_Runnable.Action.BeforeInsert
                || tempCase.KOR_Consultation_Details__c != this.mapOld.get(tempCase.Id).KOR_Consultation_Details__c)
                && String.isNotBlank(tempCase.KOR_Consultation_Details__c)) {
                tempCase.KOR_Consultation_Details__c = tempCase.KOR_Consultation_Details__c.replaceAll('\r\n', '\n');
                List<String> lines = tempCase.KOR_Consultation_Details__c.split('\n');
                List<String> processedLines = new List<String>();
                String timestampPattern = '^\\d{4}-\\d{2}-\\d{2} \\d{2}:\\d{2}:\\d{2} : .*';
                String timestamp = Datetime.now().format('yyyy-MM-dd HH:mm:ss');
                for (String line : lines) {
                    // Check if line matches timestamp pattern
                    if (Pattern.matches(timestampPattern, line)) {
                        processedLines.add(line);
                    } else {
                        // Add current timestamp to untimestamped line
                        processedLines.add(timestamp + ' : ' + line);
                    }
                }

                tempCase.KOR_Consultation_Details__c = String.join(processedLines, '\r\n');
            }
        }
        isRunning = true;
    }

}