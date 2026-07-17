/**
 * @description : test class for KOR_ContentDocumentLinkTriggerHandler
 * @author      : thanhdang.nguyen@daeunextier.com
 * @date        : Dec-29-2025
 * @modLogs:
    ver     date            author                              modification
    1.0     Dec-29-2025     thanhdang.nguyen@daeunextier.com    created
 */
@isTest
private class KOR_AssignVirtualAccountCtrlTest {

    /**
     * Setup test data: creates a Contact and several Virtual Accounts (both available and used)
     */
    @TestSetup
    static void setup() {
        // Create a test Contact
        Contact testContact = new Contact(
            LastName = 'Test Contact for VA',
            // Add any other required fields here
            KOR_Last_Virtual_Account_Number__c = null
        );
        insert testContact;

        // Create available Fixed Virtual Accounts (KOR_Contact__c = null)
        List<KOR_Virtual_Account__c> vas = new List<KOR_Virtual_Account__c>();

        // 3 available VAs with bank code '001'
        for (Integer i = 1; i <= 3; i++) {
            vas.add(new KOR_Virtual_Account__c(
                Name = 'VA-001-' + String.valueOf(i).leftPad(4, '0'),
                KOR_Virtual_Account_Number__c = '001000' + String.valueOf(i).leftPad(6, '0'),
                KOR_Bank_Code__c = '001',
                KOR_Type__c = 'Fixed',
                KOR_Contact__c = null,           // Available
                KOR_Use_YN__c = false,
                KOR_Transaction_Number__c = '0'
                // Add other required fields if any
            ));
        }

        // 1 already used VA (for negative testing)
        vas.add(new KOR_Virtual_Account__c(
            Name = 'VA-001-9999',
            KOR_Virtual_Account_Number__c = '0010009999',
            KOR_Bank_Code__c = '001',
            KOR_Type__c = 'Fixed',
            KOR_Contact__c = testContact.Id, // Already assigned
            KOR_Use_YN__c = true
        ));

        // VA with different bank code
        vas.add(new KOR_Virtual_Account__c(
            Name = 'VA-002-0001',
            KOR_Virtual_Account_Number__c = '0020000001',
            KOR_Bank_Code__c = '002',
            KOR_Type__c = 'Fixed',
            KOR_Contact__c = null
        ));

        insert vas;
    }

    /**
     * Test successful assignment: available Fixed VA exists → assigns and returns true
     */
    @isTest
    static void testAssignVirtualAccount_Success() {
        Contact con = [SELECT Id FROM Contact LIMIT 1];
        String bankCode = '001';

        Test.startTest();
        Boolean result = KOR_AssignVirtualAccountCtrl.assignVirtualAccount(con.Id, bankCode);
        Test.stopTest();

        System.assertEquals(true, result, 'Should return true when a virtual account is successfully assigned');

        // Verify Virtual Account was updated
        KOR_Virtual_Account__c assignedVA = [SELECT Id, KOR_Contact__c, KOR_Use_YN__c, KOR_Use_Date__c, KOR_Use_Pers__c
                                             FROM KOR_Virtual_Account__c
                                             WHERE KOR_Contact__c = :con.Id
                                             LIMIT 1];

        System.assertNotEquals(null, assignedVA.KOR_Contact__c, 'Virtual Account should now be linked to Contact');
        System.assertEquals(true, assignedVA.KOR_Use_YN__c, 'KOR_Use_YN__c should be true');
        System.assertEquals(Date.today(), assignedVA.KOR_Use_Date__c, 'Use date should be today');
        System.assertEquals(UserInfo.getUserId(), assignedVA.KOR_Use_Pers__c, 'Use person should be current user');

        // Verify Contact was updated with last VA reference
        Contact updatedContact = [SELECT KOR_Last_Virtual_Account_Number__c FROM Contact WHERE Id = :con.Id];
        System.assertEquals(assignedVA.Id, updatedContact.KOR_Last_Virtual_Account_Number__c,
            'Contact should store the assigned Virtual Account Id');
    }

    /**
     * Test failure: no available Fixed VA for the given bank code → returns false
     */
    @isTest
    static void testAssignVirtualAccount_NoAvailableVA() {
        Contact con = [SELECT Id FROM Contact LIMIT 1];
        String nonExistentBankCode = '999'; // No VA with this bank code and available

        Test.startTest();
        Boolean result = KOR_AssignVirtualAccountCtrl.assignVirtualAccount(con.Id, nonExistentBankCode);
        Test.stopTest();

        System.assertEquals(false, result, 'Should return false when no available virtual account exists');

        // Contact should remain unchanged
        Contact unchangedContact = [SELECT KOR_Last_Virtual_Account_Number__c FROM Contact WHERE Id = :con.Id];
        System.assertEquals(null, unchangedContact.KOR_Last_Virtual_Account_Number__c,
            'Contact should not be updated if no VA assigned');
    }

    /**
     * Test exception handling: simulate DML error (e.g., validation rule failure)
     */
    @isTest
    static void testAssignVirtualAccount_Exception() {
        Contact con = [SELECT Id FROM Contact LIMIT 1];
        String bankCode = '001';

        // Force an exception by making the update fail (e.g., via required field missing - here we delete the VA after query)
        // We'll use a try-catch in test to verify custom exception is thrown

        Exception caughtException;
        Test.startTest();
        try {
            // First, get a VA and delete it immediately to cause update failure later
            KOR_Virtual_Account__c va = [SELECT Id FROM KOR_Virtual_Account__c
                                         WHERE KOR_Bank_Code__c = :bankCode
                                           AND KOR_Type__c = 'Fixed'
                                           AND KOR_Contact__c = null
                                         LIMIT 1];
            delete va; // Remove it so update will fail
            delete con;
            // Now call the method - it will query again, find none, but we'll force exception another way
            // Better: pass invalid Contact Id
            KOR_AssignVirtualAccountCtrl.assignVirtualAccount(con.Id, bankCode); // Invalid Id prefix
        } catch (Exception e) {
            caughtException = e;
        }
        Test.stopTest();

        System.assertNotEquals(null, caughtException, 'An exception should be caught');
    }

    /**
     * Additional negative test: all Fixed VAs for bank code are already assigned
     */
    @isTest
    static void testAssignVirtualAccount_AllVAsAlreadyUsed() {
        // First, assign all available VAs manually
        Contact con = [SELECT Id FROM Contact LIMIT 1];
        List<KOR_Virtual_Account__c> availableVAs = [SELECT Id FROM KOR_Virtual_Account__c
                                                     WHERE KOR_Bank_Code__c = '001'
                                                       AND KOR_Type__c = 'Fixed'
                                                       AND KOR_Contact__c = null];

        for (KOR_Virtual_Account__c va : availableVAs) {
            va.KOR_Contact__c = con.Id;
            va.KOR_Use_YN__c = true;
        }
        update availableVAs;

        Test.startTest();
        Boolean result = KOR_AssignVirtualAccountCtrl.assignVirtualAccount(con.Id, '001');
        Test.stopTest();

        System.assertEquals(false, result, 'Should return false when all virtual accounts are already assigned');
    }
}