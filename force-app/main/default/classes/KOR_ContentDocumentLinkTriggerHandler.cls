/**
 * @description : handler for ApexTrigger.KOR_ContentDocumentLinkTrigger
 * @author      : thanhdang.nguyen@daeunextier.com
 * @date        : Jul-21-2025
 * @modLogs:
    ver     date            author                              modification
    1.0     Jul-21-2025     thanhdang.nguyen@daeunextier.com    created
 */
global with sharing class KOR_ContentDocumentLinkTriggerHandler extends npsp.TDTM_RunnableMutable {

    public static Boolean                   isRunning = false;
    private List<ContentDocumentLink>       newList { get; set; }
    private List<ContentDocumentLink>       oldList { get; set; }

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

        this.newList = (List<ContentDocumentLink>) newList;
        this.oldList = (List<ContentDocumentLink>) oldList;

        switch on triggerAction {
            when AfterInsert {
                // handle after-insert event
                this.updateStatementReceivingStatus(newList);
            }
            when AfterDelete {
                // handle after-delete event
                this.updateStatementReceivingStatus(oldList);

            }
        }
    }

    /**
     * @description : update statement status when file(s) is added to the KOR_Billing_Deposit_Master__c record
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Jul-21-2025
     * @modLogs:
        ver     date            author                              modification
        1.0     Jul-21-2025     thanhdang.nguyen@daeunextier.com    created
    */
    private void updateStatementReceivingStatus(List<ContentDocumentLink> contentDocumentLinks) {
        if (isRunning) {
            return;
        }

        // KOR_Billing_Deposit_Master__c object's key prefix
        String billingDepositMasterObjectKeyPrefix = KOR_Billing_Deposit_Master__c.sObjectType.getDescribe().getKeyPrefix();
        Set<Id> linkEntityIdSet = new Set<Id>();
        String relatedRecordIdPrefix;

        for (ContentDocumentLink cdl : contentDocumentLinks) {

            relatedRecordIdPrefix = String.valueOf(cdl.LinkedEntityId).substring(0,3);                                      // get the first 3 characters of the Id
            Boolean isBillingDepositMasterSObject = relatedRecordIdPrefix.equals(billingDepositMasterObjectKeyPrefix);      // check if the related object is KOR_Billing_Deposit_Master__c

            linkEntityIdSet.add(isBillingDepositMasterSObject ? cdl.LinkedEntityId : null);
        }
        linkEntityIdSet.remove(null);

        List<KOR_Billing_Deposit_Master__c> relatedBillingDepositRecords = [SELECT Id
                                                                                ,(SELECT Id FROM ContentDocumentLinks LIMIT 1)
                                                                            FROM KOR_Billing_Deposit_Master__c
                                                                            WHERE Id IN :linkEntityIdSet];
        for (KOR_Billing_Deposit_Master__c billingDepMaster : relatedBillingDepositRecords) {
            billingDepMaster.KOR_Is_CancelRefund_Statement__c = billingDepMaster.ContentDocumentLinks.size() > 0;
        }

        update relatedBillingDepositRecords;
        isRunning = true;
    }
}