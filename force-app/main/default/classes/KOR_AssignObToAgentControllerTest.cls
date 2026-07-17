@isTest
private class KOR_AssignObToAgentControllerTest {

    @testSetup
    static void setupData() {
        // Create campaign
        Campaign camp = new Campaign(Name = 'Test Campaign');
        insert camp;

        // Create account & contact
        Account acc = new Account(Name = 'Test Account');
        insert acc;

        Contact con = new Contact(LastName = 'Test Contact', AccountId = acc.Id);
        insert con;

        // Create user (simulate TM Outbound user)
        User userRec = new User(KOR_Case_Team__c = 'TM Outbound', Id = UserInfo.getUserId());
        update userRec;

        // Create Case
        Case c = new Case(
            Subject = 'Test Case',
            ContactId = con.Id,
            sescore__Campaign__c = camp.Id,
            KOR_Attempt_Count__c = '1st Attempt'
        );
        insert c;
    }

    @isTest
    static void testGetCaseData() {
        List<String> fields = new List<String>{'CaseNumber', 'ContactId', 'OwnerId', 'Status'};

        Test.startTest();
        List<Case> cases = KOR_AssignObToAgentController.getCaseData(
            fields,
            '1st Attempt',
            null,
            [SELECT Id FROM Campaign LIMIT 1].Id,
            'Test',
            'CreatedDate',
            'DESC',
            0,
            10
        );
        Test.stopTest();

        System.assertNotEquals(null, cases);
        System.assert(!cases.isEmpty());
    }

    @isTest
    static void testDoInit() {
        Id campId = [SELECT Id FROM Campaign LIMIT 1].Id;

        Test.startTest();
        KOR_AssignObToAgentController.Wrapper w = KOR_AssignObToAgentController.doInit(campId);
        Test.stopTest();

        System.assertNotEquals(null, w);
        System.assert(w.fieldInfos.size() > 0);
        System.assert(w.userOptions.size() > 0);
        System.assert(w.currentUserOptions.size() > 0);
    }

    @isTest
    static void testAssignCasesToAgents() {
        Case c = [SELECT Id FROM Case LIMIT 1];
        User u = [SELECT Id FROM User WHERE KOR_Case_Team__c = 'TM Outbound' LIMIT 1];

        KOR_AssignObToAgentController.AssignmentWrapper aw = new KOR_AssignObToAgentController.AssignmentWrapper();
        aw.caseId = c.Id;
        aw.agentId = u.Id;

        Test.startTest();
        KOR_AssignObToAgentController.assignCasesToAgents(new List<KOR_AssignObToAgentController.AssignmentWrapper>{aw});
        Test.stopTest();

        Case updated = [SELECT OwnerId FROM Case WHERE Id = :c.Id];
        System.assertEquals(u.Id, updated.OwnerId);
    }
}