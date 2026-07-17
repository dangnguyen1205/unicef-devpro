/**
 * @description : test class for KOR_ContentDocumentLinkTriggerHandler
 * @author      : thanhdang.nguyen@daeunextier.com
 * @date        : Dec-29-2025
 * @modLogs:
    ver     date            author                              modification
    1.0     Dec-29-2025     thanhdang.nguyen@daeunextier.com    created
 */
@IsTest
private class KOR_ContentDocumentLinkHandlerTest {

    /**
     * @TestSetup
     * Creates baseline data:
     * - Two KOR_Billing_Deposit_Master__c records: one for single flow, one for bulk flow
     * - One additional Account (in case required for lookups in future schema changes)
     */
    @TestSetup
    static void setupData() {
        // Minimal parent SObject creation for coverage; adapt fields if required in org
        List<KOR_Billing_Deposit_Master__c> masters = new List<KOR_Billing_Deposit_Master__c>();
        masters.add(new KOR_Billing_Deposit_Master__c());
        masters.add(new KOR_Billing_Deposit_Master__c());
        masters.add(new KOR_Billing_Deposit_Master__c());
        insert masters;

        // Insert NPSP Trigger Handler configuration
        npsp__Trigger_Handler__c triggerHandler = new npsp__Trigger_Handler__c(
            npsp__Class__c = 'KOR_ContentDocumentLinkTriggerHandler',
            npsp__Active__c = true,
            npsp__Load_Order__c = 1,
            npsp__Trigger_Action__c = 'AfterInsert;AfterDelete',
            npsp__Object__c = 'ContentDocumentLink',
            npsp__User_Managed__c = true
        );
        insert triggerHandler;
    }

    /**
     * Helper to create a ContentDocument and link it to a target record via ContentDocumentLink.
     * Returns the created ContentDocumentLink.
     */
    private static ContentDocumentLink createAndLinkFile(Id linkedEntityId, String title) {
        // Create ContentVersion (this auto-creates ContentDocument)
        ContentVersion cv = new ContentVersion(
            Title = title,
            PathOnClient = title + '.txt',
            VersionData = Blob.valueOf('test body ' + title)
        );
        insert cv;

        // Query created ContentDocumentId from the inserted ContentVersion
        cv = [
            SELECT Id, ContentDocumentId
            FROM ContentVersion
            WHERE Id = :cv.Id
            LIMIT 1
        ];

        ContentDocumentLink cdl = new ContentDocumentLink(
            ContentDocumentId = cv.ContentDocumentId,
            LinkedEntityId = linkedEntityId,
            ShareType = 'V',   // Viewer
            Visibility = 'AllUsers'
        );
        insert cdl;
        return cdl;
    }

    /**
     * Verifies AfterDelete logic: when the last link is removed, the flag becomes false.
     */
    @IsTest
    static void test_afterDelete_clearsFlag_whenNoLinksRemain() {
        // Setup: create one link first
        KOR_Billing_Deposit_Master__c m = [
            SELECT Id, KOR_Is_CancelRefund_Statement__c
            FROM KOR_Billing_Deposit_Master__c
            LIMIT 1
        ];

        ContentDocumentLink cdl = createAndLinkFile(m.Id, 'Delete_Path_File');

        // Sanity after insert
        m = [
            SELECT Id, KOR_Is_CancelRefund_Statement__c,
                   (SELECT Id FROM ContentDocumentLinks)
            FROM KOR_Billing_Deposit_Master__c
            WHERE Id = :m.Id
            LIMIT 1
        ];

        // Delete the only link
        Test.startTest();
        delete cdl;
        Test.stopTest();

        // Now parent should have no links and flag false
        m = [
            SELECT Id, KOR_Is_CancelRefund_Statement__c,
                   (SELECT Id FROM ContentDocumentLinks)
            FROM KOR_Billing_Deposit_Master__c
            WHERE Id = :m.Id
            LIMIT 1
        ];
        System.assertEquals(0, m.ContentDocumentLinks.size(), 'Post-delete: no links expected');
        System.assertEquals(false, m.KOR_Is_CancelRefund_Statement__c, 'Post-delete: flag should be false');
    }

    /**
     * Verifies bulk delete: removing all links across multiple parents resets flags accordingly.
     */
    @IsTest
    static void test_bulkDelete_resetsFlags() {
        List<KOR_Billing_Deposit_Master__c> parents = [
            SELECT Id, Name
            FROM KOR_Billing_Deposit_Master__c
            WHERE Name IN ('Master Bulk A','Master Bulk B')
            ORDER BY Name
        ];

        // Create a link for each
        List<ContentDocumentLink> links = new List<ContentDocumentLink>();
        for (KOR_Billing_Deposit_Master__c p : parents) {
            links.add(createAndLinkFile(p.Id, 'PreDel_' + p.Name));
        }

        // Sanity
        Map<Id, KOR_Billing_Deposit_Master__c> sanity = new Map<Id, KOR_Billing_Deposit_Master__c>([
            SELECT Id, KOR_Is_CancelRefund_Statement__c,
                   (SELECT Id FROM ContentDocumentLinks)
            FROM KOR_Billing_Deposit_Master__c
            WHERE Id IN :new Map<Id,KOR_Billing_Deposit_Master__c>(parents).keySet()
        ]);
        for (KOR_Billing_Deposit_Master__c p : parents) {
            KOR_Billing_Deposit_Master__c s = sanity.get(p.Id);
            System.assertEquals(true, s.KOR_Is_CancelRefund_Statement__c, 'Pre-bulk delete: flag true for ' + p.Name);
            System.assertNotEquals(0, s.ContentDocumentLinks.size(), 'Pre-bulk delete: link exists for ' + p.Name);
        }

        // Bulk delete
        Test.startTest();
        delete links;
        Test.stopTest();

        // Assert flags cleared
        Map<Id, KOR_Billing_Deposit_Master__c> refreshed = new Map<Id, KOR_Billing_Deposit_Master__c>([
            SELECT Id, KOR_Is_CancelRefund_Statement__c,
                   (SELECT Id FROM ContentDocumentLinks)
            FROM KOR_Billing_Deposit_Master__c
            WHERE Id IN :new Map<Id,KOR_Billing_Deposit_Master__c>(parents).keySet()
        ]);
        for (KOR_Billing_Deposit_Master__c p : parents) {
            KOR_Billing_Deposit_Master__c r = refreshed.get(p.Id);
            System.assertEquals(0, r.ContentDocumentLinks.size(), 'Post-bulk delete: no links for ' + p.Name);
            System.assertEquals(false, r.KOR_Is_CancelRefund_Statement__c, 'Post-bulk delete: flag false for ' + p.Name);
        }
    }
}
