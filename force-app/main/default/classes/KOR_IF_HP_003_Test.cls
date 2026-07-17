/*
* @description          : KOR_IF_HP_003 Test Class
* @author               : kdw0737@daeucna.com
* @date                 : 09-02-2025
* VERSION              AUTHOR                DATE          Description
*   1.0         kdw0737@daeucna.com     09/02/2025      Initial Version
*/
@isTest
private class KOR_IF_HP_003_Test {

    @testSetup
    static void setupData() {
        Contact donor = new Contact(
            LastName = 'Test Donor',
            sescore__Supporter_Id__c = 'SUP-003',
            KOR_Web_Id__c = 'WEB-003',
            npo02__FirstCloseDate__c = Date.newInstance(2020, 1, 1),
            KOR_Total_Amount_Of_Donation__c = 50000
        );
        insert donor;

        Opportunity opp = new Opportunity(
            Name = 'Donation Test',
            StageName = 'Closed Won',
            CloseDate = Date.today(),
            Amount = 10000,
            sescore__Donation_Id__c = 'D0000041',
            sescore__Payment_Method__c = 'Card',
            ContactId = donor.Id,
            KOR_Commemorate_Story__c =  Date.newInstance(2022, 5, 10),
            KOR_Commemorate_Date__c = Date.newInstance(2022, 5, 10)  
        );
        insert opp;

        KOR_Inspired_Gift_Order__c giftOrder = new KOR_Inspired_Gift_Order__c(
            KOR_Gift__c = opp.Id,
            KOR_Quantity__c = 2,
            KOR_Total_Amount__c = 20000
        );
        insert giftOrder;
    }

    @isTest
    static void getDonationHistory() {
        // given
        KOR_IF_ValueObject vo = new KOR_IF_ValueObject();
        vo.addMap(new Map<String, Object>{
            'donor_id' => 'SUP-003',
            'sponsorship_type' => null,
            'start_date' => null,
            'end_date' => null
        });

        // when
        System.Test.startTest();
        Map<String, Object> result = new KOR_IF_HP_003().execute(vo, new List<String>());
        System.Test.stopTest();

        // then
        System.assertEquals('00', result.get('resultCode'), 'Expected success');
        System.assertEquals('성공', result.get('resultMsg'));

        Map<String, Object> donorInfo = (Map<String, Object>) result.get('info_donor');
        System.assertEquals('SUP-003', donorInfo.get('donor_id'));
        System.assertEquals('WEB-003', donorInfo.get('web_id'));

        List<Map<String, Object>> donations = (List<Map<String, Object>>) result.get('list_donation');
        System.assert(!donations.isEmpty(), '기부 내역이 있어야 합니다.');
        System.assertEquals('D0000041', donations[0].get('donation_id'));
        System.assertEquals('Card', donations[0].get('payment_type'));

        String expectedDate = String.valueOf(Date.today());
        String actualDate = (String) donations[0].get('close_date');
        System.assertEquals(expectedDate,actualDate);
    }

    @isTest
    static void searchWithDateRange() {
        KOR_IF_ValueObject vo = new KOR_IF_ValueObject();
        vo.addMap(new Map<String, Object>{
            'donor_id' => 'SUP-003',
            'sponsorship_type' => null,
            'start_date' => String.valueOf(Date.today().addDays(-30)),
            'end_date' => String.valueOf(Date.today().addDays(30))
        });

        System.Test.startTest();
        Map<String, Object> result = new KOR_IF_HP_003().execute(vo, new List<String>());
        System.Test.stopTest();

        System.assertEquals('00', result.get('resultCode'));
        List<Map<String, Object>> donations = (List<Map<String, Object>>) result.get('list_donation');
    }

    @isTest
    static void searchWithSponsorshipType() {
        KOR_IF_ValueObject vo = new KOR_IF_ValueObject();
        vo.addMap(new Map<String, Object>{
            'donor_id' => 'SUP-003',
            'sponsorship_type' => 'D302',
            'start_date' => null,
            'end_date' => null
        });

        System.Test.startTest();
        Map<String, Object> result = new KOR_IF_HP_003().execute(vo, new List<String>());
        System.Test.stopTest();

        System.assertEquals('00', result.get('resultCode'));
    }

    @isTest
    static void failByNotFound() {
        KOR_IF_ValueObject vo = new KOR_IF_ValueObject();
        vo.addMap(new Map<String, Object>{
            'donor_id' => 'NOT_EXISTING',
            'sponsorship_type' => null,
            'start_date' => null,
            'end_date' => null
        });

        System.Test.startTest();
        Map<String, Object> result = new KOR_IF_HP_003().execute(vo, new List<String>());
        System.Test.stopTest();

        System.assertEquals('01', result.get('resultCode'));
        System.assert(((String)result.get('resultMsg')).contains('일치하는 후원자 정보를 찾을 수 없습니다.'));
    }
}