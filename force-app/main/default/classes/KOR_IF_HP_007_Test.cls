/*
* @description          : KOR_IF_HP_007 Test Class
* @author               : kdw0737@daeucna.com
* @date                 : 08-29-2025
* VERSION              AUTHOR                DATE          Description
*   1.0         kdw0737@daeucna.com     08/29/2025      Initial Version
*/
@isTest
private class KOR_IF_HP_007_Test {

    @isTest
    static void addInquiryTest() {
        // given
        Contact testContact = new Contact(
            LastName = 'Test User',
            sescore__Supporter_Id__c = 'SUP-007'
        );
        insert testContact;

        // when
        KOR_IF_ValueObject vo = new KOR_IF_ValueObject();
        vo.addMap(new Map<String, Object>{
            'donor_id' => testContact.Id,    
            'case_id'  => 'CASE-001',
            'category' => 'School Campaigns',
            'subject'  => 'Test Inquiry Subject',
            'content'  => 'Test inquiry content for case creation',
            'type'     => 'Q'
        });

        // then
        System.Test.startTest();
        Map<String, Object> result = new KOR_IF_HP_007().execute(vo, new List<String>());
        System.Test.stopTest();

        System.assertEquals('00', result.get('resultCode'), 'Expected success code');   
        System.assertEquals('성공', result.get('resultMsg'), 'Expected success message');
        System.assertEquals(testContact.sescore__Supporter_Id__c, result.get('donor_id'), 'Expected donor supporter id');
        System.assertEquals('CASE-001', result.get('case_id'), 'Expected same case id');

        List<Case> createdCases = [
            SELECT ContactId, sescore__Case_Id__c, Subject, Description, KOR_Inquiry_Type__c
            FROM Case
            WHERE ContactId = :testContact.Id
        ];

        System.assertEquals(1, createdCases.size(), 'Expected one case to be created');
        System.assertEquals('CASE-001', createdCases[0].sescore__Case_Id__c, 'Case custom id mismatch');  
        System.assertEquals('Test Inquiry Subject', createdCases[0].Subject, 'Case subject mismatch');
        System.assertEquals('Test inquiry content for case creation', createdCases[0].Description, 'Case content mismatch');
        System.assertEquals('School Campaigns', createdCases[0].KOR_Inquiry_Type__c, 'Case category mismatch');
    }
}