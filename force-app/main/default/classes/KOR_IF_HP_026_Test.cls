/*
* @description          : KOR_IF_HP_026 Test Class
* @author               : kdw0737@daeucna.com
* @date                 : 09-01-2025
* VERSION              AUTHOR                DATE          Description
*   1.0         kdw0737@daeucna.com     09/01/2025      Initial Version
*/
@isTest
private class KOR_IF_HP_026_Test {

    @testSetup
    static void setupData() {
        Contact donor = new Contact(
            LastName = 'Test Donor',
            sescore__Supporter_Id__c = 'SUP-026',
            npo02__FirstCloseDate__c = Date.newInstance(2022, 5, 10)
        );
        insert donor;
    }

    @isTest
    static void getDonorInfo() {
        // given
        KOR_IF_ValueObject vo = new KOR_IF_ValueObject();
        vo.addMap(new Map<String, Object>{
            'donor_id' => 'SUP-026'
        });

        // when
        System.Test.startTest();
        Map<String, Object> result = new KOR_IF_HP_026().execute(vo, new List<String>());
        System.Test.stopTest();

        // then
        System.assertEquals('00', result.get('resultCode'), 'Expected success code');
        System.assertEquals('성공', result.get('resultMsg'));

        // donor info validation (string 기반 비교)
        System.assertEquals('SUP-026', result.get('donor_id'), 'Donor id mismatch');
        System.assertEquals('Test Donor', result.get('donor_name'), 'Donor name mismatch');
        System.assertEquals(
            String.valueOf(Date.newInstance(2022, 5, 10)),
            String.valueOf(result.get('first_donation_date')),'First donation date mismatch');
    }

    @isTest
    static void failByNotFound() {
        // given
        KOR_IF_ValueObject vo = new KOR_IF_ValueObject();
        vo.addMap(new Map<String, Object>{
            'donor_id' => 'NOT_EXIST'
        });

        // when
        System.Test.startTest();
        Map<String, Object> result = new KOR_IF_HP_026().execute(vo, new List<String>());
        System.Test.stopTest();

        // then
        System.assertEquals('01', result.get('resultCode'), 'Expected failure code');
        System.assertEquals('일치하는 후원자 정보를 찾을 수 없습니다.', result.get('resultMsg'));
    }
}