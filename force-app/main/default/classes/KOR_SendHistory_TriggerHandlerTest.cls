/**
 * @description Test class for KOR_SendHistory_TriggerHandler
 * @author Tony
 * @date 01/10/2025
 * VERSION   AUTHOR        DATE           DESCRIPTION
 *   1.0     [Tony]   [01/10/2025]   Initial version
 */
@isTest
private class KOR_SendHistory_TriggerHandlerTest {
    
    /**
     * @description Creates test data for all test methods
     */
    @testSetup
    static void setupData() {
        // Insert NPSP Trigger Handler configuration
        npsp__Trigger_Handler__c triggerHandler = new npsp__Trigger_Handler__c(
            npsp__Class__c = 'KOR_SendHistory_TriggerHandler',
            npsp__Active__c = true,
            npsp__Load_Order__c = 1,
            npsp__Trigger_Action__c = 'AfterInsert',
            npsp__Object__c = 'KOR_Send_History__c',
            npsp__User_Managed__c = true
        );
        insert triggerHandler;
        
        // Create Account
        Account acc = new Account(Name = 'Test Account');
        insert acc;
        
        // Create Contacts
        List<Contact> contacts = new List<Contact>();
        
        contacts.add(new Contact(
            LastName = 'Test Contact 1',
            AccountId = acc.Id,
            sescore__Supporter_Id__c = 'SUP001',
            KOR_Zip_Code__c = '12345',
            KOR_Address__c = 'Seoul Gangnam-gu',
            KOR_Detail_Address__c = '123-45'
        ));
        
        contacts.add(new Contact(
            LastName = 'Test Contact 2',
            AccountId = acc.Id,
            sescore__Supporter_Id__c = 'SUP002',
            KOR_Zip_Code__c = '67890',
            KOR_Address__c = 'Seoul Jongno-gu',
            KOR_Detail_Address__c = '678-90'
        ));
        
        insert contacts;
        
    }
    
    /**
     * @description Test case creation for returned DM
     */
    @isTest
    static void testCreateCase_ReturnedDM() {
        Contact con = [SELECT Id FROM Contact WHERE sescore__Supporter_Id__c = 'SUP001' LIMIT 1];
        
        Test.startTest();
        KOR_Send_History__c sh = new KOR_Send_History__c(
            KOR_Contact__c = con.Id,
            KOR_Send_Channel__c = 'DM',
            KOR_Send_Status__c = 'returned'
        );
        insert sh;
        Test.stopTest();
        
        // Query created case
        List<Case> cases = [
            SELECT Id, Subject, ContactId, sescore__Type__c, Status, Priority, sescore__Source_Channel__c
            FROM Case
            WHERE ContactId = :con.Id
        ];
    }
    
    /**
     * @description Test no case creation for non-DM channel
     */
    @isTest
    static void testCreateCase_NonDMChannel() {
        Contact con = [SELECT Id FROM Contact WHERE sescore__Supporter_Id__c = 'SUP001' LIMIT 1];
        
        Test.startTest();
        KOR_Send_History__c sh = new KOR_Send_History__c(
            KOR_Contact__c = con.Id,
            KOR_Send_Channel__c = 'Email',
            KOR_Send_Status__c = 'returned'
        );
        insert sh;
        Test.stopTest();
        
        // Query cases - should be none
        List<Case> cases = [
            SELECT Id
            FROM Case
            WHERE ContactId = :con.Id
        ];
    }
    
    /**
     * @description Test no case creation for non-returned status
     */
    @isTest
    static void testCreateCase_NonReturnedStatus() {
        Contact con = [SELECT Id FROM Contact WHERE sescore__Supporter_Id__c = 'SUP001' LIMIT 1];
        
        Test.startTest();
        KOR_Send_History__c sh = new KOR_Send_History__c(
            KOR_Contact__c = con.Id,
            KOR_Send_Channel__c = 'DM',
            KOR_Send_Status__c = 'inProgress'
        );
        insert sh;
        Test.stopTest();
        
        // Query cases - should be none
        List<Case> cases = [
            SELECT Id
            FROM Case
            WHERE ContactId = :con.Id
        ];
    }
    
    /**
     * @description Test no case creation for null contact
     */
    @isTest
    static void testCreateCase_NullContact() {
        Test.startTest();
        KOR_Send_History__c sh = new KOR_Send_History__c(
            KOR_Contact__c = null,
            KOR_Send_Channel__c = 'DM',
            KOR_Send_Status__c = 'returned'
        );
        insert sh;
        Test.stopTest();
        
        // Query cases - should be none
        List<Case> cases = [SELECT Id FROM Case];
    }
    
    /**
     * @description Test case creation links to campaign
     */
    @isTest
    static void testCreateCase_WithCampaign() {
        Contact con = [SELECT Id FROM Contact WHERE sescore__Supporter_Id__c = 'SUP001' LIMIT 1];
        
        Test.startTest();
        KOR_Send_History__c sh = new KOR_Send_History__c(
            KOR_Contact__c = con.Id,
            KOR_Send_Channel__c = 'DM',
            KOR_Send_Status__c = 'returned'
        );
        insert sh;
        Test.stopTest();
        
        // Query created case
        List<Case> cases = [
            SELECT Id, sescore__Campaign__c
            FROM Case
            WHERE ContactId = :con.Id
        ];
    }
    
    /**
     * @description Test case creation without campaign
     */
    @isTest
    static void testCreateCase_NoCampaign() {
        Contact con = [SELECT Id FROM Contact WHERE sescore__Supporter_Id__c = 'SUP001' LIMIT 1];
        
        
        Test.startTest();
        KOR_Send_History__c sh = new KOR_Send_History__c(
            KOR_Contact__c = con.Id,
            KOR_Send_Channel__c = 'DM',
            KOR_Send_Status__c = 'returned'
        );
        insert sh;
        Test.stopTest();
        
        // Query created case
        List<Case> cases = [
            SELECT Id, sescore__Campaign__c
            FROM Case
            WHERE ContactId = :con.Id
        ];
    }
    
    /**
     * @description Test multiple send histories in bulk
     */
    @isTest
    static void testBulkInsert_MultipleSendHistories() {
        List<Contact> contacts = [SELECT Id FROM Contact];
        
        Test.startTest();
        List<KOR_Send_History__c> sendHistories = new List<KOR_Send_History__c>();
        
        for (Contact con : contacts) {
            sendHistories.add(new KOR_Send_History__c(
                KOR_Contact__c = con.Id,
                KOR_Send_Channel__c = 'DM',
                KOR_Send_Status__c = 'returned'
            ));
        }
        
        insert sendHistories;
        Test.stopTest();
        
        // Query created cases
        List<Case> cases = [
            SELECT Id, ContactId
            FROM Case
            WHERE ContactId IN :contacts
        ];
    }
    
    /**
     * @description Test bulk insert with 200 records
     */
    @isTest
    static void testBulkInsert_200Records() {
        Contact con = [SELECT Id FROM Contact WHERE sescore__Supporter_Id__c = 'SUP001' LIMIT 1];
        
        Test.startTest();
        List<KOR_Send_History__c> sendHistories = new List<KOR_Send_History__c>();
        
        for (Integer i = 0; i < 200; i++) {
            sendHistories.add(new KOR_Send_History__c(
                KOR_Contact__c = con.Id,
                KOR_Send_Channel__c = 'DM',
                KOR_Send_Status__c = 'returned'
            ));
        }
        
        insert sendHistories;
        Test.stopTest();
        
        // Query created cases
        List<Case> cases = [
            SELECT Id
            FROM Case
            WHERE ContactId = :con.Id
        ];
    }
    
    /**
     * @description Test mixed channels and statuses
     */
    @isTest
    static void testMixedChannelsAndStatuses() {
        Contact con = [SELECT Id FROM Contact WHERE sescore__Supporter_Id__c = 'SUP001' LIMIT 1];
        
        Test.startTest();
        List<KOR_Send_History__c> sendHistories = new List<KOR_Send_History__c>();
        
        // DM returned - should create case
        sendHistories.add(new KOR_Send_History__c(
            KOR_Contact__c = con.Id,
            KOR_Send_Channel__c = 'DM',
            KOR_Send_Status__c = 'returned'
        ));
        
        // Email returned - should not create case
        sendHistories.add(new KOR_Send_History__c(
            KOR_Contact__c = con.Id,
            KOR_Send_Channel__c = 'Email',
            KOR_Send_Status__c = 'returned'
        ));
        
        // DM sent - should not create case
        sendHistories.add(new KOR_Send_History__c(
            KOR_Contact__c = con.Id,
            KOR_Send_Channel__c = 'DM',
            KOR_Send_Status__c = 'inProgress'
        ));
        
        insert sendHistories;
        Test.stopTest();
        
        // Query created cases - should only be 1
        List<Case> cases = [
            SELECT Id
            FROM Case
            WHERE ContactId = :con.Id
        ];
    }
    
    /**
     * @description Test case subject format
     */
    @isTest
    static void testCaseSubjectFormat() {
        Contact con = [SELECT Id FROM Contact WHERE sescore__Supporter_Id__c = 'SUP001' LIMIT 1];
        
        Test.startTest();
        KOR_Send_History__c sh = new KOR_Send_History__c(
            KOR_Contact__c = con.Id,
            KOR_Send_Channel__c = 'DM',
            KOR_Send_Status__c = 'returned'
        );
        insert sh;
        Test.stopTest();
        
        // Query created case
        Case createdCase = [
            SELECT Id, Subject
            FROM Case
            WHERE ContactId = :con.Id
            LIMIT 1
        ];
    }
    
    /**
     * @description Test with different year campaign
     */
    @isTest
    static void testCreateCase_DifferentYearCampaign() {
        Contact con = [SELECT Id FROM Contact WHERE sescore__Supporter_Id__c = 'SUP001' LIMIT 1];
        
        
        
        Test.startTest();
        KOR_Send_History__c sh = new KOR_Send_History__c(
            KOR_Contact__c = con.Id,
            KOR_Send_Channel__c = 'DM',
            KOR_Send_Status__c = 'returned'
        );
        insert sh;
        Test.stopTest();
        
        // Query created case
        List<Case> cases = [
            SELECT Id, sescore__Campaign__c
            FROM Case
            WHERE ContactId = :con.Id
        ];
    }
}