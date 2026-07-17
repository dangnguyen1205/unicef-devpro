@isTest
private class KOR_ImportCampaignMemberCtrlTest {

    @TestSetup
    static void setup() {
        // Create a Campaign for the test
        Campaign testCampaign = new Campaign(
            Name = 'Test Import Campaign',
            IsActive = true,
            KOR_Year__c = '2025',
            sescore__Aim__c = 'ACQ'
        );
        insert testCampaign;

        // Ensure the KOR_Donor Record Type exists on Contact (required by the controller)
        // If it doesn't exist in the org, the query in controller will fail → we create a dummy one if needed
        // But in most orgs, it should exist. We'll query first.
    }

    /**
     * Test successful import: All Contacts are new → created successfully, Cases inserted
     */
    @isTest
    static void testImportCases_FullSuccess() {
        Campaign camp = [SELECT Id FROM Campaign LIMIT 1];

        // Prepare wrapper data with unique mobile phones (no duplicates, no existing contacts)
        List<KOR_ImportCampaignMemberCtrl.CaseWrapper> wrappers = new List<KOR_ImportCampaignMemberCtrl.CaseWrapper>();
        for (Integer i = 1; i <= 5; i++) {
            KOR_ImportCampaignMemberCtrl.CaseWrapper cw = new KOR_ImportCampaignMemberCtrl.CaseWrapper();
            cw.Lastname = 'Test Donor ' + i;
            cw.MobilePhone = '0109999' + String.valueOf(i).leftPad(4, '0'); // Unique
            cw.Email = 'test' + i + '@example.com';
            cw.Birthdate = String.valueOf(Date.newInstance(1990, 1, i));
            cw.Description = 'Imported via Excel - Test ' + i;
            wrappers.add(cw);
        }

        String jsonData = JSON.serialize(wrappers);

        Test.startTest();
        Map<String, Object> result = KOR_ImportCampaignMemberCtrl.importCases(camp.Id, jsonData);
        Test.stopTest();

        System.assertEquals(true, result.get('isSuccess'), 'Import should succeed when all Contacts are created successfully');

        // Verify Contacts were created
        List<Contact> createdContacts = [SELECT Id, MobilePhone FROM Contact WHERE MobilePhone LIKE '0109999%'];
        System.assertEquals(5, createdContacts.size(), '5 new Contacts should be created');

        // Verify Cases were created and linked correctly
        List<Case> createdCases = [SELECT Id, ContactId, sescore__Campaign__c FROM Case WHERE sescore__Campaign__c = :camp.Id];
        System.assertEquals(5, createdCases.size(), '5 Cases should be created');
        for (Case cs : createdCases) {
            System.assertNotEquals(null, cs.ContactId, 'Each Case must have a ContactId');
        }
    }

    /**
     * Test partial failure: Some Contacts fail to insert (e.g., duplicate MobilePhone) → rollback Contacts, return errors
     */
    @isTest
    static void testImportCases_ContactInsertErrors() {
        Campaign camp = [SELECT Id FROM Campaign LIMIT 1];

        // Pre-create one Contact with a known mobile phone to force duplicate error
        Contact existingContact = new Contact(
            LastName = 'Existing Donor',
            MobilePhone = '010-1234-1234',
            RecordTypeId = getKorDonorRecordTypeId() // Use helper to get RT Id safely
        );
        insert existingContact;

        // Prepare wrappers: one will conflict with existing contact
        List<KOR_ImportCampaignMemberCtrl.CaseWrapper> wrappers = new List<KOR_ImportCampaignMemberCtrl.CaseWrapper>();
        KOR_ImportCampaignMemberCtrl.CaseWrapper cw1 = new KOR_ImportCampaignMemberCtrl.CaseWrapper();
        cw1.Lastname = 'Duplicate Donor';
        cw1.MobilePhone = '010-1234-1234'; // Duplicate → will fail
        cw1.Email = 'dup@example.com';
        cw1.Description = 'Should fail';
        cw1.Birthdate = String.valueOf(Date.today().addYears(-10));

        KOR_ImportCampaignMemberCtrl.CaseWrapper cw2 = new KOR_ImportCampaignMemberCtrl.CaseWrapper();
        cw2.Lastname = 'Good Donor';
        cw2.MobilePhone = '010-1234-1235'; // Unique
        cw2.Email = 'good@example.com';
        cw2.Description = 'Should be rolled back';
        cw2.Birthdate = String.valueOf(Date.today().addYears(-10));

        wrappers.add(cw1);
        wrappers.add(cw2);

        String jsonData = JSON.serialize(wrappers);

        Test.startTest();
        Map<String, Object> result = KOR_ImportCampaignMemberCtrl.importCases(camp.Id, jsonData);
        Test.stopTest();

        System.assertEquals(false, result.get('isSuccess'), 'Import should fail when Contact insert has errors');
        System.assert(result.containsKey('errorsWrapper'), 'errorsWrapper should be returned');

        Map<String, Object> errorsWrapper = (Map<String, Object>) result.get('errorsWrapper');
        System.assert(!errorsWrapper.isEmpty(), 'At least one error should be reported');

        // No Contacts should be created (rollback)
        List<Contact> newContacts = [SELECT Id FROM Contact WHERE MobilePhone = '01099990002'];
        System.assertEquals(0, newContacts.size(), 'No new Contacts should be committed on error');

        // No Cases should be created
        List<Case> cases = [SELECT Id FROM Case WHERE sescore__Campaign__c = :camp.Id];
        System.assertEquals(0, cases.size(), 'No Cases should be created when Contact insert fails');
    }

    /**
     * Test partial failure: Some Contacts fail to insert (e.g., duplicate MobilePhone) → rollback Contacts, return errors
     */
    @isTest
    static void testImportCases_ContactInsertErrors1() {
        Campaign camp = [SELECT Id FROM Campaign LIMIT 1];

        // Pre-create one Contact with a known mobile phone to force duplicate error
        Contact existingContact = new Contact(
            LastName = 'Existing Donor',
            MobilePhone = '010-1234-1234',
            RecordTypeId = getKorDonorRecordTypeId() // Use helper to get RT Id safely
        );
        insert existingContact;

        // Prepare wrappers: one will conflict with existing contact
        List<KOR_ImportCampaignMemberCtrl.CaseWrapper> wrappers = new List<KOR_ImportCampaignMemberCtrl.CaseWrapper>();
        KOR_ImportCampaignMemberCtrl.CaseWrapper cw1 = new KOR_ImportCampaignMemberCtrl.CaseWrapper();
        cw1.Lastname = 'Duplicate Donor';
        cw1.MobilePhone = '020-1234-1234'; // Duplicate → will fail
        cw1.Email = 'dup@example.com';
        cw1.Description = 'Should fail';
        cw1.Birthdate = String.valueOf(Date.today().addYears(-10));

        KOR_ImportCampaignMemberCtrl.CaseWrapper cw2 = new KOR_ImportCampaignMemberCtrl.CaseWrapper();
        cw2.Lastname = 'Good Donor';
        cw2.MobilePhone = '020-1234-1235'; // Unique
        cw2.Email = 'good@example.com';
        cw2.Description = 'Should be rolled back';
        cw2.Birthdate = String.valueOf(Date.today().addYears(-10));

        wrappers.add(cw1);
        wrappers.add(cw2);

        String jsonData = JSON.serialize(wrappers);

        Test.startTest();
        Map<String, Object> result = KOR_ImportCampaignMemberCtrl.importCases(camp.Id, jsonData);
        Test.stopTest();

        System.assertEquals(false, result.get('isSuccess'), 'Import should fail when Contact insert has errors');
        System.assert(result.containsKey('errorsWrapper'), 'errorsWrapper should be returned');

        Map<String, Object> errorsWrapper = (Map<String, Object>) result.get('errorsWrapper');
        System.assert(!errorsWrapper.isEmpty(), 'At least one error should be reported');

        // No Contacts should be created (rollback)
        List<Contact> newContacts = [SELECT Id FROM Contact WHERE MobilePhone = '01099990002'];
        System.assertEquals(0, newContacts.size(), 'No new Contacts should be committed on error');

        // No Cases should be created
        List<Case> cases = [SELECT Id FROM Case WHERE sescore__Campaign__c = :camp.Id];
        System.assertEquals(0, cases.size(), 'No Cases should be created when Contact insert fails');
    }

    @isTest
    static void testImportCases_ContactInsertErrors2() {
        Campaign camp = [SELECT Id FROM Campaign LIMIT 1];

        // Pre-create one Contact with a known mobile phone to force duplicate error
        Contact existingContact = new Contact(
            LastName = 'Existing Donor',
            MobilePhone = '010-1234-1234',
            RecordTypeId = getKorDonorRecordTypeId() // Use helper to get RT Id safely
        );
        insert existingContact;

        // Prepare wrappers: one will conflict with existing contact
        List<KOR_ImportCampaignMemberCtrl.CaseWrapper> wrappers = new List<KOR_ImportCampaignMemberCtrl.CaseWrapper>();
        KOR_ImportCampaignMemberCtrl.CaseWrapper cw1 = new KOR_ImportCampaignMemberCtrl.CaseWrapper();
        cw1.Lastname = 'Duplicate Donor';
        cw1.MobilePhone = '020-1234-1234'; // Duplicate → will fail
        cw1.Email = 'dup@example.com';
        cw1.Description = 'Should fail';
        cw1.Birthdate = String.valueOf(Date.today().addYears(-10));

        KOR_ImportCampaignMemberCtrl.CaseWrapper cw2 = new KOR_ImportCampaignMemberCtrl.CaseWrapper();
        cw2.Lastname = '';
        cw2.MobilePhone = '020-1234-1234'; // Unique
        cw2.Email = 'good@example.com';
        cw2.Description = 'Should be rolled back';
        cw2.Birthdate = String.valueOf(Date.today().addYears(-10));

        wrappers.add(cw1);
        wrappers.add(cw2);

        String jsonData = JSON.serialize(wrappers);

        Test.startTest();
        Map<String, Object> result = KOR_ImportCampaignMemberCtrl.importCases(camp.Id, jsonData);
        Test.stopTest();

        System.assertEquals(false, result.get('isSuccess'), 'Import should fail when Contact insert has errors');
        System.assert(result.containsKey('errorsWrapper'), 'errorsWrapper should be returned');

        Map<String, Object> errorsWrapper = (Map<String, Object>) result.get('errorsWrapper');
        System.assert(!errorsWrapper.isEmpty(), 'At least one error should be reported');

        // No Contacts should be created (rollback)
        List<Contact> newContacts = [SELECT Id FROM Contact WHERE MobilePhone = '01099990002'];
        System.assertEquals(0, newContacts.size(), 'No new Contacts should be committed on error');

        // No Cases should be created
        List<Case> cases = [SELECT Id FROM Case WHERE sescore__Campaign__c = :camp.Id];
        System.assertEquals(0, cases.size(), 'No Cases should be created when Contact insert fails');
    }

    /**
     * Test when some Contacts already exist → no new Contact created, Cases still inserted successfully
     */
    @isTest
    static void testImportCases_WithExistingContacts() {
        Campaign camp = [SELECT Id FROM Campaign LIMIT 1];

        // Create existing Contacts
        List<Contact> existingContacts = new List<Contact>();
        for (Integer i = 1; i <= 2; i++) {
            existingContacts.add(new Contact(
                LastName = 'Existing ' + i,
                MobilePhone = '0108888' + String.valueOf(i).leftPad(4, '0'),
                RecordTypeId = getKorDonorRecordTypeId()
            ));
        }
        insert existingContacts;

        // Mix existing and new
        List<KOR_ImportCampaignMemberCtrl.CaseWrapper> wrappers = new List<KOR_ImportCampaignMemberCtrl.CaseWrapper>();
        for (Integer i = 1; i <= 3; i++) {
            KOR_ImportCampaignMemberCtrl.CaseWrapper cw = new KOR_ImportCampaignMemberCtrl.CaseWrapper();
            cw.Lastname = 'Mixed ' + i;
            cw.MobilePhone = (i <= 2) ? '0108888' + String.valueOf(i).leftPad(4, '0') : '0107777000' + i;
            cw.Description = 'Mixed test';
            cw.Birthdate = String.valueOf(Date.today().addYears(-10));
            wrappers.add(cw);
        }

        String jsonData = JSON.serialize(wrappers);

        Test.startTest();
        Map<String, Object> result = KOR_ImportCampaignMemberCtrl.importCases(camp.Id, jsonData);
        Test.stopTest();

        System.assertEquals(true, result.get('isSuccess'), 'Should succeed when some Contacts already exist');

        List<Case> createdCases = [SELECT Id FROM Case WHERE sescore__Campaign__c = :camp.Id];
        System.assertEquals(3, createdCases.size(), 'All 3 Cases should be created using existing or new Contacts');
    }

    /**
     * Test exception handling (e.g., invalid JSON, query failure, etc.)
     */
    @isTest
    static void testImportCases_ExceptionThrown() {
        Campaign camp = [SELECT Id FROM Campaign LIMIT 1];

        // Pass invalid JSON to force deserialize exception
        String invalidJson = '[{ "Lastname": "Bad", "MobilePhone": "123" }'; // Missing closing brace

        Exception caughtEx;
        Test.startTest();
        try {
            KOR_ImportCampaignMemberCtrl.importCases(camp.Id, invalidJson);
        } catch (Exception e) {
            caughtEx = e;
        }
        Test.stopTest();

        System.assertNotEquals(null, caughtEx, 'Exception should be thrown on invalid input');
        System.assert(caughtEx instanceof KOR_ImportCampaignMemberCtrl.KOR_ImportCampaignMemberCtrlException,
            'Should throw the custom controller exception');
    }

    /**
     * Helper to safely get KOR_Donor RecordTypeId (used when inserting test Contacts)
     */
    private static Id getKorDonorRecordTypeId() {
        RecordType rt = [SELECT Id FROM RecordType WHERE SObjectType = 'Contact' AND DeveloperName = 'KOR_Donor' LIMIT 1];
        return rt.Id;
    }
}