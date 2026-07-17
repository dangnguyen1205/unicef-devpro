/*
* @description          : KOR_IF_HP_008 Test Class
* @author               : kdw0737@daeucna.com
* @date                 : 09-01-2025
* VERSION              AUTHOR                DATE          Description
*   1.0         kdw0737@daeucna.com     09/01/2025      Initial Version
*/
@isTest
private class KOR_IF_HP_008_Test {

    @testSetup
    static void setupData() {
        Contact donor = new Contact(
            LastName = 'Test User',
            sescore__Supporter_Id__c = 'SUP-008',
            Email = 'test@example.com'
        );
        insert donor;
    }

    @isTest
    static void testUpdateContact() {
        // given
        KOR_IF_ValueObject vo = new KOR_IF_ValueObject();
        vo.addMap(new Map<String, Object>{
            'donor_id'        => 'SUP-008',
            'withdraw_reason' => '개인사정',
            'enews_consent'   => 'true',
            'opinion'         => '테스트 의견'
        });

        // when
        System.Test.startTest();
        Map<String, Object> result = new KOR_IF_HP_008().execute(vo, new List<String>());
        System.Test.stopTest();

        // then
        System.assertEquals('00', result.get('resultCode'), 'Expected success resultCode');
        System.assertEquals('success', result.get('resultMsg'));

        List<Contact> updatedContact = [
            SELECT KOR_Withdraw_Reason__c, sescore__Email_Consent__c, KOR_Withdraw_Opinion__c
            FROM Contact
            WHERE sescore__Supporter_Id__c = 'SUP-008'
        ];

        System.assertEquals(1, updatedContact.size());
        System.assertEquals('개인사정', updatedContact[0].KOR_Withdraw_Reason__c, 'Withdraw reason mismatch');
        System.assertEquals(true, updatedContact[0].sescore__Email_Consent__c, 'Enews consent mismatch');
        System.assertEquals('테스트 의견', updatedContact[0].KOR_Withdraw_Opinion__c, 'Opinion mismatch');
    }

    @isTest
    static void failByNotFound() {
        // given
        KOR_IF_ValueObject vo = new KOR_IF_ValueObject();
        vo.addMap(new Map<String, Object>{
            'donor_id'        => 'SUP-NOTFOUND',
            'withdraw_reason' => '개인사정',
            'enews_consent'   => 'false',
            'opinion'         => '의견 없음'
        });

        // when
        System.Test.startTest();
        Map<String, Object> result = new KOR_IF_HP_008().execute(vo, new List<String>());
        System.Test.stopTest();

        // then
        System.assertEquals('01', result.get('resultCode'), 'Expected not found resultCode');
        System.assertEquals('일치하는 후원자 정보를 찾을 수 없습니다.', result.get('resultMsg'));
    }

    @isTest
    static void failByMissingParams() {
        // given 
        KOR_IF_ValueObject vo = new KOR_IF_ValueObject();
        vo.addMap(new Map<String, Object>{
            'donor_id'        => null,
            'withdraw_reason' => null,
            'enews_consent'   => null,
            'opinion'         => '의견 없음'
        });

        // when & then
        System.Test.startTest();
        try {
            new KOR_IF_HP_008().execute(vo, new List<String>());
            System.assert(false, 'Expected exception due to missing params');
        } catch (Exception e) {
            System.assert(e.getMessage().contains('필수 파라미터가 누락되었습니다.'), 'Expected missing params exception');
        }
        System.Test.stopTest();
    }
}