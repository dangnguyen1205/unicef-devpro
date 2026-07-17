/*
* @description          : KOR_IF_HP_027 Test Class
* @author               : kdw0737@daeucna.com
* @date                 : 09-01-2025
* VERSION              AUTHOR                DATE          Description
*   1.0         kdw0737@daeucna.com     09/01/2025      Initial Version
*/
@isTest
private class KOR_IF_HP_027_Test {

    @testSetup
    static void setupData() {
        Contact donor = new Contact(
            LastName = 'Test Donor',
            sescore__Supporter_Id__c = 'SUP-027'
        );
        insert donor;

        sescore__Mandate__c mandate = new sescore__Mandate__c(
            sescore__Contact__c = donor.Id,
            sescore__Payment_Method__c = 'Card',
            KOR_Bank_Card_Holder_Name__c = 'Test Donor',
            KOR_Bank_Card_Name__c = 'a1nJO000000a7w0YAA', 
            KOR_Account_Card_Number__c = '1234567890123456',
            KOR_Resident_Registration_Number__c = '900101',
            KOR_Card_Expiry__c = '202812'
        );
        insert mandate;
    }

    @isTest
    static void getPaymentMethod() {
        // given
        KOR_IF_ValueObject vo = new KOR_IF_ValueObject();
        vo.addMap(new Map<String, Object>{
            'donor_id' => 'SUP-027'
        });

        // when
        System.Test.startTest();
        Map<String, Object> result = new KOR_IF_HP_027().execute(vo, new List<String>());
        System.Test.stopTest();

        // then
        System.assertEquals('00', result.get('resultCode'), 'Expected success resultCode');
        System.assertEquals('성공', result.get('resultMsg'));

        List<Map<String, Object>> payments = (List<Map<String, Object>>) result.get('list_payment');
        System.assertEquals(1, payments.size(), 'Expected one payment record');

        Map<String, Object> payment = payments[0];
        System.assertEquals('Card', payment.get('payment_type'), 'Payment type mismatch');
        System.assertEquals('Test Donor', payment.get('owner_name'), 'Owner name mismatch');
        System.assertEquals('1234567890123456', payment.get('payment_number'), 'Payment number mismatch');
        System.assertEquals('900101', payment.get('registration_number'), 'Registration number mismatch');
        System.assertEquals('202812', payment.get('expired_date'), 'Expiry date mismatch');
    }

    @isTest
    static void failByNotFound() {
        // given
        KOR_IF_ValueObject vo = new KOR_IF_ValueObject();
        vo.addMap(new Map<String, Object>{
            'donor_id' => 'SUP-NOT-FOUND'
        });

        // when
        System.Test.startTest();
        Map<String, Object> result = new KOR_IF_HP_027().execute(vo, new List<String>());
        System.Test.stopTest();

        // then
        System.assertEquals('01', result.get('resultCode'), 'Expected failure resultCode');
        System.assertEquals('일치하는 후원자 정보를 찾을 수 없습니다.', result.get('resultMsg'));
    }
}