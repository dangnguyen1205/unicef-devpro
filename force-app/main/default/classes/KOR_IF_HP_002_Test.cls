/*
* @description          : KOR_IF_HP_002 Test Class
* @author               : kdw0737@daeucna.com
* @date                 : 08-21-2025
* VERSION              AUTHOR                DATE          Description
*   1.0         kdw0737@daeucna.com     08/21/2025      Initial Version
*/
@isTest
private with sharing class KOR_IF_HP_002_Test {
    @testSetup
    static void setupData() {
        Contact donor = new Contact(
            LastName = 'Test Donor',
            KOR_Web_Id__c = 'WEB-123',
            sescore__Supporter_Id__c = 'SUP-123',
            KOR_Total_Amount_Of_Donation__c = 5000
        );
        insert donor;

        npe03__Recurring_Donation__c pledge = new npe03__Recurring_Donation__c(
            Name = 'Recurring Donation Test',
            npe03__Amount__c = 1000,
            npe03__Contact__c = donor.Id
        );
        insert pledge;

        List<Opportunity> opportunityList = new List<Opportunity>{
            new Opportunity(
                Name = 'Donation Opportunity 1',
                CloseDate = Date.newInstance(2025, 8, 5),
                StageName = 'Pending',
                Amount = 1000,
                ContactId = donor.Id,
                npe03__Recurring_Donation__c = pledge.Id
            ),
            new Opportunity(
                Name = 'Donation Opportunity 2',
                CloseDate = Date.newInstance(2025, 9, 15),
                StageName = 'Pledged',
                Amount = 1000,
                ContactId = donor.Id,
                npe03__Recurring_Donation__c = pledge.Id
            )
        };
        insert opportunityList;
    }

    @isTest
    static void getMypageMainInfo() {
        //given
        KOR_IF_ValueObject vo = new KOR_IF_ValueObject();
        vo.addMap(new Map<String, Object>{
            'donor_id' => 'SUP-123'
        });

        //when
        System.Test.startTest();
        Map<String, Object> result = new KOR_IF_HP_002().execute(vo, new List<String>());
        System.Test.stopTest();

        // --- Assertions on response root ---
        System.assertEquals('00', result.get('resultCode'), 'Expected success code');
        System.assertEquals('성공', result.get('resultMsg'));

        // --- Assertions on donor info ---
        Map<String, Object> donorInfo = (Map<String, Object>) result.get('info_donor');
        System.assertEquals('SUP-123', donorInfo.get('donor_id'));
        System.assertEquals('Test Donor', donorInfo.get('donor_name'));
        System.assertEquals('5000', donorInfo.get('total_amount'));

        // --- Assertions on pledge info ---
        Map<String, Object> pledgeInfo = (Map<String, Object>) result.get('info_pledge');
        System.assertEquals('1000.00', pledgeInfo.get('pledge_amount'));

        // --- Assertions on pledge donations ---
        List<Map<String, Object>> pledgeList = (List<Map<String, Object>>) result.get('list_pledge_donation');
        System.assertEquals(3, pledgeList.size(), 'Expected 3 opportunities');

        // Validate first record
        Map<String, Object> firstOpp = pledgeList[1];
        System.assertEquals('Pending', firstOpp.get('stage_name'));
        System.assertEquals('1000.00', firstOpp.get('amount'));
        System.assertEquals(String.valueOf(Date.newInstance(2025, 8, 5)), firstOpp.get('opportunity_date'));

        // Validate second record
        Map<String, Object> secondOpp = pledgeList[2];
        System.assertEquals('Pledged', secondOpp.get('stage_name'));
        System.assertEquals('1000.00', secondOpp.get('amount'));
        System.assertEquals(String.valueOf(Date.newInstance(2025, 9, 15)), secondOpp.get('opportunity_date'));
    }
}