/*
* @description          : KOR_IF_HP_015 Test Class
* @author               : kdw0737@daeucna.com
* @date                 : 09-01-2025
* VERSION              AUTHOR                DATE          Description
*   1.0         kdw0737@daeucna.com     09/01/2025      Initial Version
*/

@isTest
private class KOR_IF_HP_015_Test {

    @testSetup
    static void setupData() {
        Contact donor = new Contact(
            LastName = 'Test Donor',
            sescore__Supporter_Id__c = 'SUP-015',
            MobilePhone = '010-1234-5678',
            npo02__FirstCloseDate__c = Date.newInstance(2024, 1, 1),
            KOR_Total_Amount_Of_Donation__c = 5000
        );
        insert donor;

        Opportunity opportunity = new Opportunity(
            Name = 'Donation Opportunity 1',
            CloseDate = Date.today(),
            StageName = 'Closed Won',
            Amount = 1000,
            ContactId = donor.Id,
            sescore__Payment_Method__c = 'Card',
            KOR_Donation_Id__c = 'DON-015-001'
        );
        insert opportunity;
    }

    @isTest
    static void getDonations() {
        // given
        Contact donor = [
            SELECT Id, sescore__Supporter_Id__c, LastName, MobilePhone
            FROM Contact
            WHERE sescore__Supporter_Id__c = 'SUP-015'
        ];

        KOR_IF_ValueObject vo = new KOR_IF_ValueObject();
        vo.addMap(new Map<String, Object>{
            'donor_id'    => donor.sescore__Supporter_Id__c,
            'donor_name'  => donor.LastName,
            'mobile_phone'=> donor.MobilePhone
        });

        // when
        System.Test.startTest();
        Map<String, Object> result = new KOR_IF_HP_015().execute(vo, new List<String>());
        System.Test.stopTest();

        // then
        System.assertEquals('00', result.get('resultCode'), 'Expected success code');
        System.assertEquals('성공', result.get('resultMsg'));

        Map<String, Object> donorInfo = (Map<String, Object>) result.get('info_donor');
        System.assertEquals('SUP-015', donorInfo.get('donor_id'));
        System.assertEquals('Test Donor', donorInfo.get('donor_name'));

        List<Map<String, Object>> donations = (List<Map<String, Object>>) result.get('list_donation');
        System.assertEquals(1, donations.size(), 'Expected 1 donation');
        System.assertEquals('DON-015-001', donations[0].get('donation_id'));
        System.assertEquals('Card', donations[0].get('payment_method'));
        System.assertEquals('Closed Won', donations[0].get('stage_name'));
    }

    @isTest
    static void failByMissingParams() {
        // given
        KOR_IF_ValueObject vo = new KOR_IF_ValueObject();
        vo.addMap(new Map<String, Object>{
            'donor_id'    => null,
            'donor_name'  => null,
            'mobile_phone'=> null
        });

        // when & then
        System.Test.startTest();
        try {
            new KOR_IF_HP_015().execute(vo, new List<String>());
            System.assert(false, 'Expected exception for missing params');
        } catch (Exception e) {
            System.assert(e.getMessage().contains('필수 파라미터가 누락되었습니다.'));
        }
        System.Test.stopTest();
    }
}