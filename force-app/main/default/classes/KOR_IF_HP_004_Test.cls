/*
* @description          : KOR_IF_HP_004 Test Class
* @author               : kdw0737@daeucna.com
* @date                 : 08-22-2025
* VERSION              AUTHOR                DATE          Description
*   1.0         kdw0737@daeucna.com     08/22/2025      Initial Version
*/
@isTest
private with sharing class KOR_IF_HP_004_Test {

    @testSetup
    static void setupData() {
        Contact donor = new Contact(
            LastName = 'Test Donor',
            sescore__Supporter_Id__c = 'SUP-004',
            Birthdate = Date.newInstance(1990, 1, 1)
        );
        insert donor;

        sescore__Mandate__c mandate = new sescore__Mandate__c(
            sescore__Contact__c = donor.Id,
            sescore__Payment_Method__c = 'Card',
            KOR_Account_Card_Number__c = '1234567809123456',
            KOR_Bank_Card_Holder_Name__c = 'Test Donor',
            KOR_Bank_Card_Name__c = 'a1nJO000000a7w0YAA',
            KOR_Card_Expiry__c = '202803'
        );
        insert mandate;

        npe03__Recurring_Donation__c pledge = new npe03__Recurring_Donation__c(
            Name = 'Test Pledge',
            npe03__Amount__c = 10000,
            npsp__PaymentMethod__c = 'Credit Card',
            sescore__Mandate__c = mandate.Id,
            KOR_Pledge_Id__c = 'PL-001',
            npe03__Contact__c = donor.Id
        );
        insert pledge;
    }

    @isTest
    static void getMypageDonationInfo() {
        // given
        KOR_IF_ValueObject vo = new KOR_IF_ValueObject();
        vo.addMap(new Map<String, Object>{ 'donor_id' => 'SUP-004' });

        // when
        System.Test.startTest();
        Map<String, Object> result = new KOR_IF_HP_004().execute(vo, new List<String>());
        System.Test.stopTest();

        // then : resultCode validation
        System.assertEquals('00', result.get('resultCode'), 'Result code mismatch');

        // then : list_mandate validation
        List<Map<String, Object>> mandates = (List<Map<String, Object>>) result.get('list_mandate');
        System.assertEquals(1, mandates.size(), 'Mandate count mismatch');
 
        Map<String, Object> mandate = mandates[0];
        System.assertEquals('Card', mandate.get('payment_type'), 'Mandate payment_type mismatch');
        System.assertEquals('1234567809123456', mandate.get('payment_number'), 'Mandate payment_number mismatch');
        System.assertEquals('Test Donor', mandate.get('holder_name'), 'Mandate holder_name mismatch');

        String birthdateStr = String.valueOf(mandate.get('birthdate'));
        System.assertEquals('1990-01-01', birthdateStr.substring(0, 10), 'Mandate birthdate mismatch');

        System.assertEquals('202803', mandate.get('card_expiry'), 'Mandate card_expiry mismatch');

        // then: list_pledge validation
        List<Map<String, Object>> pledges = (List<Map<String, Object>>) result.get('list_pledge');
        System.assertEquals(1, pledges.size(), 'Pledge count mismatch');

        Map<String, Object> pledge = pledges[0];
        System.assertEquals('PL-001', pledge.get('pledge_id'));
        System.assertEquals('Credit Card', pledge.get('payment_method'), 'Pledge payment_method mismatch');

        System.assertEquals('10000.00', pledge.get('amount'), 'Pledge amount mismatch');
    }
}