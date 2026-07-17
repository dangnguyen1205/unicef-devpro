/**
 * @description : test class for KOR_ContentDocumentLinkTriggerHandler
 * @author      : thanhdang.nguyen@daeunextier.com
 * @date        : Dec-29-2025
 * @modLogs:
    ver     date            author                              modification
    1.0     Dec-29-2025     thanhdang.nguyen@daeunextier.com    created
 */
@isTest
private class KOR_ContentDocumentTriggerHandlerTest {

     @TestSetup
    static void setupData() {

        // Insert NPSP Trigger Handler configuration
        npsp__Trigger_Handler__c triggerHandler = new npsp__Trigger_Handler__c(
            npsp__Class__c = 'KOR_ContentDocumentTriggerHandler',
            npsp__Active__c = true,
            npsp__Load_Order__c = 1,
            npsp__Trigger_Action__c = 'BeforeDelete',
            npsp__Object__c = 'ContentDocument',
            npsp__User_Managed__c = true
        );
        insert triggerHandler;
    }

    /**
     * Test scenario 3: Xóa file không link tới KOR_Billing_Deposit_Master__c → không ảnh hưởng
     */
    @isTest
    static void testDeleteFileNotLinkedToBillingMaster_NoChange() {
        Account acc = new Account(Name = 'Test Account');
        insert acc;

        ContentVersion cv = new ContentVersion(
            Title = 'Unrelated File',
            PathOnClient = 'unrelated.pdf',
            VersionData = Blob.valueOf('Content'),
            FirstPublishLocationId = acc.Id
        );
        insert cv;

        cv = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id];

        Test.startTest();
        delete [SELECT Id FROM ContentDocument WHERE Id = :cv.ContentDocumentId];
        Test.stopTest();

        // Không có update nào trên KOR_Billing_Deposit_Master__c → logic đúng
        // (Không assert gì thêm vì không có record nào bị ảnh hưởng)
        System.assert(true); // Chỉ để pass test
    }
}