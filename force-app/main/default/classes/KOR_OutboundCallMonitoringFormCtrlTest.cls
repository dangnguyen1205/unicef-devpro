@isTest
private class KOR_OutboundCallMonitoringFormCtrlTest {

    // Test data setup
    @TestSetup
    static void setup() {
        // Create Campaign records with different KOR_TM_Outbound_Type__c values
        List<Campaign> campaigns = new List<Campaign>{
            new Campaign(Name = 'FBA Campaign',      KOR_TM_Outbound_Type__c = 'TMDC0054', IsActive = true, KOR_Year__c = '2025', sescore__Aim__c = 'ACQ'),
            new Campaign(Name = 'On-Hold Campaign',  KOR_TM_Outbound_Type__c = 'TMDC0011', IsActive = true, KOR_Year__c = '2024', sescore__Aim__c = 'ACQ'),
            new Campaign(Name = 'Other Campaign',    KOR_TM_Outbound_Type__c = 'TM20130401', IsActive = true, KOR_Year__c = '2023', sescore__Aim__c = 'ACQ'),
            new Campaign(Name = 'No Type Campaign', KOR_Year__c = '2022', sescore__Aim__c = 'ACQ', IsActive = true) // null type
        };
        insert campaigns;

        // Create Evaluation Forms (master data)
        List<KOR_Evaluation_Form__c> evalForms = new List<KOR_Evaluation_Form__c>{
            new KOR_Evaluation_Form__c(
                KOR_Type__c = 'Outbound - FBA',
                KOR_Table_No__c = 1,
                KOR_Main_Category__c = 'Greeting',
                KOR_Evaluation_No__c = 1,
                KOR_Evaluation_Items__c = 'Proper greeting',
                KOR_Evaluation_Details__c = 'Details...'
            ),
            new KOR_Evaluation_Form__c(
                KOR_Type__c = 'Outbound - On-hold',
                KOR_Table_No__c = 1,
                KOR_Evaluation_No__c = 1,
                KOR_Evaluation_Items__c = 'Hold procedure',
                KOR_Evaluation_Details__c = 'Details...'
            ),
            new KOR_Evaluation_Form__c(
                KOR_Type__c = 'Outbound - Others',
                KOR_Table_No__c = 1,
                KOR_Evaluation_No__c = 1,
                KOR_Evaluation_Items__c = 'General items',
                KOR_Evaluation_Details__c = 'Details...'
            )
        };
        insert evalForms;

        // Create child Evaluation Form Items
        List<	KOR_Evaluation_Form_Items__c> items = new List<	KOR_Evaluation_Form_Items__c>();
        for (KOR_Evaluation_Form__c form : evalForms) {
            items.add(new 	KOR_Evaluation_Form_Items__c(
                KOR_Evaluation_Form__c = form.Id,
                KOR_Evaluation_Items__c = 'Item 1',
                KOR_Points_Allocation__c = 10
            ));
        }
        insert items;
    }

    /**
     * Test initData() - FBA campaign type → returns Outbound - FBA form
     */
    @isTest
    static void testInitData_FBA_Campaign() {
        Campaign camp = [SELECT Id FROM Campaign WHERE KOR_TM_Outbound_Type__c = 'TMDC0054' LIMIT 1];
        Case testCase = new Case(
            Subject = 'Test FBA Monitoring',
            sescore__Campaign__c = camp.Id
        );
        insert testCase;

        Test.startTest();
        Map<String, Object> result = KOR_OutboundCallMonitoringFormCtrl.initData(testCase.Id);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result.containsKey('evaluationFormMetadata'), 'Should contain evaluationFormMetadata');
        System.assert(result.containsKey('cs'), 'Should contain case data');

        List<KOR_Evaluation_Form__c> forms = (List<KOR_Evaluation_Form__c>) result.get('evaluationFormMetadata');
        System.assertEquals('Outbound - FBA', forms[0].KOR_Type__c, 'Should return FBA evaluation form');

        Case returnedCase = (Case) result.get('cs');
        System.assertEquals(testCase.Id, returnedCase.Id, 'Returned Case should match');
    }

    /**
     * Test initData() - On-Hold campaign type
     */
    @isTest
    static void testInitData_OnHold_Campaign() {
        Campaign camp = [SELECT Id FROM Campaign WHERE KOR_TM_Outbound_Type__c = 'TMDC0011' LIMIT 1];
        Case testCase = new Case(sescore__Campaign__c = camp.Id);
        insert testCase;

        Test.startTest();
        Map<String, Object> result = KOR_OutboundCallMonitoringFormCtrl.initData(testCase.Id);
        Test.stopTest();

        List<KOR_Evaluation_Form__c> forms = (List<KOR_Evaluation_Form__c>) result.get('evaluationFormMetadata');
        System.assertEquals('Outbound - On-hold', forms[0].KOR_Type__c, 'Should return On-hold form');
    }

    /**
     * Test initData() - Other / null campaign type → defaults to Others form
     */
    @isTest
    static void testInitData_OtherCampaign() {
        List<Campaign> otherCamps = [SELECT Id FROM Campaign WHERE KOR_TM_Outbound_Type__c != 'TMDC0054' AND KOR_TM_Outbound_Type__c NOT IN ('TMDC0011','TMDC0013','TMDC0017')];

        for (Campaign camp : otherCamps) {
            Case testCase = new Case(sescore__Campaign__c = camp.Id);
            insert testCase;

            Map<String, Object> result = KOR_OutboundCallMonitoringFormCtrl.initData(testCase.Id);
            List<KOR_Evaluation_Form__c> forms = (List<KOR_Evaluation_Form__c>) result.get('evaluationFormMetadata');
            System.assertEquals('Outbound - Others', forms[0].KOR_Type__c, 'Should default to Others form for campaign: ' + camp.Name);

            // Clean up for next iteration
            delete testCase;
        }
    }

    /**
     * Test saveEvaluation() - successful upsert of Case and Evaluation Points
     */
    @isTest
    static void testSaveEvaluation_Success() {
        Case testCase = new Case(Subject = 'Save Test Case');
        insert testCase;

        // Create evaluation points linked to existing form items
        	KOR_Evaluation_Form_Items__c item = [SELECT Id FROM 	KOR_Evaluation_Form_Items__c LIMIT 1];

        List<KOR_Evaluation_Points__c> points = new List<KOR_Evaluation_Points__c>{
            new KOR_Evaluation_Points__c(
                	KOR_Evaluation_Form_Items__c = item.Id,
                KOR_Case__c = testCase.Id,
                KOR_Points__c = 8,
                KOR_Comment__c = 'Good performance'
            ),
            new KOR_Evaluation_Points__c(
                	KOR_Evaluation_Form_Items__c = item.Id,
                KOR_Case__c = testCase.Id,
                KOR_Points__c = 10,
                KOR_Comment__c = 'Excellent'
            )
        };

        // Prepare case with evaluation fields
        Case caseToUpdate = new Case(
            Id = testCase.Id,
            KOR_Evaluation_Comments__c = 'Overall good',
            KOR_Evaluation_Improvement__c = 'Improve closing'
        );

        Test.startTest();
        KOR_OutboundCallMonitoringFormCtrl.saveEvaluation(points, caseToUpdate);
        Test.stopTest();

        // Verify Case was updated
        Case updatedCase = [SELECT KOR_Evaluator__c, KOR_Evaluation_Date__c FROM Case WHERE Id = :testCase.Id];
        System.assertEquals(UserInfo.getUserId(), updatedCase.KOR_Evaluator__c, 'Evaluator should be current user');
        System.assertEquals(Date.today(), updatedCase.KOR_Evaluation_Date__c, 'Evaluation date should be today');

        // Verify Evaluation Points were upserted
        List<KOR_Evaluation_Points__c> savedPoints = [SELECT Id, KOR_Points__c, KOR_Comment__c FROM KOR_Evaluation_Points__c WHERE KOR_Case__c = :testCase.Id];
        System.assertEquals(2, savedPoints.size(), 'Two evaluation points should be saved');
    }

    /**
     * Test exception handling in initData()
     */
    @isTest
    static void testInitData_Exception() {
        Exception caughtEx;
        Test.startTest();
        try {
            KOR_OutboundCallMonitoringFormCtrl.initData('001XXXXXXXXXXXX'); // Invalid Id prefix
        } catch (Exception e) {
            caughtEx = e;
        }
        Test.stopTest();

        System.assertNotEquals(null, caughtEx, 'Exception should be thrown for invalid Id');
        System.assert(caughtEx instanceof KOR_OutboundCallMonitoringFormCtrl.KOR_OutboundCallMonitoringFormCtrlException,
            'Should throw custom exception');
    }

    /**
     * Test exception handling in saveEvaluation()
     */
    @isTest
    static void testSaveEvaluation_Exception() {
        Case invalidCase = new Case(Id = '500XXXXXXXXXXXX'); // Invalid Case Id
        List<KOR_Evaluation_Points__c> points = new List<KOR_Evaluation_Points__c>();

        Exception caughtEx;
        Test.startTest();
        try {
            KOR_OutboundCallMonitoringFormCtrl.saveEvaluation(points, invalidCase);
        } catch (Exception e) {
            caughtEx = e;
        }
        Test.stopTest();

        System.assertNotEquals(null, caughtEx, 'DML exception should be caught and rethrown as custom exception');
        System.assert(caughtEx instanceof KOR_OutboundCallMonitoringFormCtrl.KOR_OutboundCallMonitoringFormCtrlException);
    }
}