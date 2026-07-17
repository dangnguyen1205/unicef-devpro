@isTest
private class KOR_ContactMatchingControllerTest {

    @testSetup
    static void setupTestData() {
        Account acc = new Account(Name = 'Test Account');
        insert acc;

        Contact con = new Contact(
            LastName = 'Test Contact',
            MobilePhone = '012-3456-7890',
            Email = 'test@example.com',
            AccountId = acc.Id
        );
        insert con;

        Case c = new Case(Subject = 'Test Case');
        insert c;
    }

    @isTest
    static void testGetFieldsLabel() {
        Test.startTest();
        Map<String, String> labels = KOR_ContactMatchingController.getFieldsLabel();
        Test.stopTest();

        System.assertNotEquals(null, labels);
        System.assert(labels.containsKey('Name'));
        System.assert(labels.containsKey('Email'));
    }

    @isTest
    static void testLinkCaseToContact() {
        Contact con = [SELECT Id, AccountId FROM Contact LIMIT 1];
        Case c = [SELECT Id FROM Case LIMIT 1];

        Test.startTest();
        KOR_ContactMatchingController.linkCaseToContact(c.Id, con.Id);
        Test.stopTest();

        Case updatedCase = [SELECT Id, ContactId, AccountId FROM Case WHERE Id = :c.Id];
        System.assertEquals(con.Id, updatedCase.ContactId);
        System.assertEquals(con.AccountId, updatedCase.AccountId);
    }

    @isTest
    static void testDoSearch() {
        Test.startTest();
        Map<String, Object> result = KOR_ContactMatchingController.doSearch('Test', 10, 1);
        Test.stopTest();

        System.assert(result.containsKey('records'));
        System.assert(result.containsKey('total'));
        List<Contact> contacts = (List<Contact>) result.get('records');
        System.assert(contacts.size() > 0);
    }

    @isTest
    static void testLinkCaseToContact_NullInput() {
        try {
            Test.startTest();
            KOR_ContactMatchingController.linkCaseToContact(null, null);
            Test.stopTest();
            System.assert(false, 'Expected exception not thrown');
        } catch (Exception e) {
            System.assert(e.getMessage().contains('required'));
        }
    }
}