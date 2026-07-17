/**
 * @description : handler for ApexTrigger.KOR_ContentDocumentTrigger
 * @author      : thanhdang.nguyen@daeunextier.com
 * @date        : Jul-21-2025
 * @modLogs:
    ver     date            author                              modification
    1.0     Jul-21-2025     thanhdang.nguyen@daeunextier.com    created
 */
global with sharing class KOR_ContentDocumentTriggerHandler extends npsp.TDTM_RunnableMutable {

    public static Boolean               isRunning = false;
    private List<ContentDocument>       newList { get; set; }
    private List<ContentDocument>       oldList { get; set; }

    /**
     * @description : override run() method
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Jul-21-2025
     * @modLogs:
        ver     date            author                              modification
        1.0     Jul-21-2025     thanhdang.nguyen@daeunextier.com    created
    */
    global override void run(List<SObject> newList,
                            List<SObject> oldList,
                            npsp.TDTM_Runnable.Action triggerAction,
                            Schema.DescribeSObjectResult objResult,
                            npsp.TDTM_Runnable.DmlWrapper dmlWrapper) {

        this.newList = (List<ContentDocument>) newList;
        this.oldList = (List<ContentDocument>) oldList;

        switch on triggerAction {
            when BeforeDelete {
                // handle before-delete event
                this.updateStatementReceivingStatus(oldList);
            }
        }
    }

    /**
     * @description : update statement status when file(s) is added to the KOR_Billing_Deposit_Master__c record
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Jul-22-2025
     * @modLogs:
        ver     date            author                              modification
        1.0     Jul-22-2025     thanhdang.nguyen@daeunextier.com    created
    */
    private void updateStatementReceivingStatus(List<ContentDocument> contentDocuments) {
        if (isRunning) {
            return;
        }


        // KOR_Billing_Deposit_Master__c object's key prefix
        String billingDepositMasterObjectKeyPrefix = KOR_Billing_Deposit_Master__c.sObjectType.getDescribe().getKeyPrefix();
        Set<Id> linkEntityIdSet = new Set<Id>();
        Set<Id> contentDocumentIdSet = new Set<Id>();
        String relatedRecordIdPrefix;
        Set<Id> beingDeletedDocumentLinks = new Set<Id>();

        for (ContentDocument cd : contentDocuments) {
            contentDocumentIdSet.add(cd.Id);
        }

        // iterate through all the links of the files that being deleted
        for (ContentDocumentLink cdl : [SELECT Id, LinkedEntityId
                                        FROM ContentDocumentLink
                                        WHERE ContentDocumentId IN :contentDocumentIdSet]) {

            relatedRecordIdPrefix = String.valueOf(cdl.LinkedEntityId).substring(0,3);                                      // get the first 3 characters of the Id
            Boolean isBillingDepositMasterSObject = relatedRecordIdPrefix.equals(billingDepositMasterObjectKeyPrefix);      // check if the related object is KOR_Billing_Deposit_Master__c

            linkEntityIdSet.add(isBillingDepositMasterSObject ? cdl.LinkedEntityId : null);
            beingDeletedDocumentLinks.add(isBillingDepositMasterSObject ? cdl.Id : null);

        }
        linkEntityIdSet.remove(null);
        beingDeletedDocumentLinks.remove(null);

        List<KOR_Billing_Deposit_Master__c> relatedBillingDepositRecords = [SELECT Id
                                                                                ,(SELECT Id
                                                                                FROM ContentDocumentLinks
                                                                                WHERE Id NOT IN :beingDeletedDocumentLinks LIMIT 1)
                                                                            FROM KOR_Billing_Deposit_Master__c
                                                                            WHERE Id IN :linkEntityIdSet];

        for (KOR_Billing_Deposit_Master__c billingDepMaster : relatedBillingDepositRecords) {
            billingDepMaster.KOR_Is_CancelRefund_Statement__c = billingDepMaster.ContentDocumentLinks.size() > 0;
        }

        update relatedBillingDepositRecords;

        isRunning = true;
    }
}