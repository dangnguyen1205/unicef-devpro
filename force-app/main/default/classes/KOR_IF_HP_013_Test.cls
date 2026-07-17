/*
* @description          : KOR_IF_HP_013 Test Class
* @author               : kdw0737@daeucna.com
* @date                 : 09-01-2025
* VERSION              AUTHOR                DATE          Description
*   1.0         kdw0737@daeucna.com     09/01/2025      Initial Version
*/
@isTest
private class KOR_IF_HP_013_Test {

    @testSetup
    static void setupData() {
        Contact donor = new Contact(
            LastName = 'Test Donor',
            sescore__Supporter_Id__c = 'SUP-013'
        );
        insert donor;

        npe03__Recurring_Donation__c pledge = new npe03__Recurring_Donation__c(
            Name = 'Test Pledge',
            npe03__Amount__c = 5000,
            KOR_Pledge_Id__c = 'PL-TEST-001',
            npe03__Contact__c = donor.Id
        );
        insert pledge;
    }

    @isTest
    static void updatePledgeAmount() {
        // given
        npe03__Recurring_Donation__c pledge = [
            SELECT Id, npe03__Amount__c, KOR_Pledge_Id__c
            FROM npe03__Recurring_Donation__c
            WHERE KOR_Pledge_Id__c = 'PL-TEST-001'
        ];

        KOR_IF_ValueObject vo = new KOR_IF_ValueObject();
        vo.addMap(new Map<String, Object>{
            'pledge_id' => pledge.KOR_Pledge_Id__c,
            'new_amount' => '10000'
        });

        // when
        System.Test.startTest();
        Map<String, Object> result = new KOR_IF_HP_013().execute(vo, new List<String>());
        System.Test.stopTest();

        // then
        System.assertEquals('00', result.get('resultCode'), 'Expected success resultCode');
        System.assertEquals('성공', result.get('resultMsg'));

        npe03__Recurring_Donation__c updatedPledge = [
            SELECT npe03__Amount__c
            FROM npe03__Recurring_Donation__c
            WHERE Id = :pledge.Id
        ];
        System.assertEquals(10000, updatedPledge.npe03__Amount__c, 'Pledge amount should be updated');
    }

    @isTest
    static void updateFailByMissingParams() {
        // given
        KOR_IF_ValueObject vo = new KOR_IF_ValueObject();
        vo.addMap(new Map<String, Object>{
            'pledge_id' => null,
            'new_amount' => null
        });

        // when & then
        System.Test.startTest();
        try {
            new KOR_IF_HP_013().execute(vo, new List<String>());
            System.assert(false, 'Exception should have been thrown for missing params');
        } catch (Exception e) {
            System.assert(e.getMessage().contains('필수 파라미터가 누락되었습니다.'));
        }
        System.Test.stopTest();
    }

    @isTest
    static void updateFailNoRecord() {
        // given
        KOR_IF_ValueObject vo = new KOR_IF_ValueObject();
        vo.addMap(new Map<String, Object>{
            'pledge_id' => 'NOT_EXTISTING',
            'new_amount' => '20000'
        });

        // when
        System.Test.startTest();
        Map<String, Object> result = new KOR_IF_HP_013().execute(vo, new List<String>());
        System.Test.stopTest();

        // then
        System.assertEquals('01', result.get('resultCode'), 'Expected failure code when pledge not found');
        System.assertEquals('일치하는 pledge 정보를 찾을 수 없습니다.', result.get('resultMsg'));
    }
}