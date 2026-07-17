@isTest
private class KOR_RenewCampaignBatchTest {

    @TestSetup
    static void setup() {
        Integer currentYear = Date.today().year();

        // Create Level 1 Campaigns (parents)
        List<Campaign> level1Campaigns = new List<Campaign>();
        for (Integer i = 0; i < 1; i++) {
            level1Campaigns.add(new Campaign(
                Name = 'Level 1 Campaign ' + i + ' ' + currentYear,
                KOR_Year__c = String.valueOf(currentYear),
                KOR_Auto_Generate__c = true,
                IsActive = true,
                sescore__Aim__c = 'VMAX'
            ));
        }
        insert level1Campaigns;

        // Create Level 2 Campaigns (children of Level 1)
        List<Campaign> level2Campaigns = new List<Campaign>();
        for (Campaign parent : level1Campaigns) {
            for (Integer j = 0; j < 1; j++) {
                level2Campaigns.add(new Campaign(
                    Name = 'Level 2 Sub-Campaign ' + j + ' under ' + parent.Name,
                    KOR_Year__c = String.valueOf(currentYear),
                    KOR_Auto_Generate__c = true,
                    ParentId = parent.Id,
                    IsActive = true,
                    sescore__Aim__c = 'VMAX',
                    sescore__Campaign_Objective__c = 'RU'
                ));
            }
        }
        insert level2Campaigns;

        // Create Level 3 Campaigns (children of Level 2)
        List<Campaign> level3Campaigns = new List<Campaign>();
        for (Campaign parentL2 : level2Campaigns) {
            for (Integer k = 0; k < 1; k++) {
                level3Campaigns.add(new Campaign(
                    Name = 'Level 3 ',
                    KOR_Year__c = String.valueOf(currentYear),
                    KOR_Auto_Generate__c = true,
                    ParentId = parentL2.Id,
                    IsActive = true,
                    sescore__Aim__c = 'VMAX',
                    sescore__Campaign_Objective__c = 'RU',
                    sescore__Channel__c = 'DIG',
                    KOR_Campaign_Type__c = 'Engagement',
                    KOR_Department__c = '전체'
                ));
            }
        }
        insert level3Campaigns;
    }

    /**
     * Test full batch chain: Level 1 → creates next-year Level 1 → triggers Level 2 → triggers Level 3
     */
    @isTest
    static void testRenewCampaignBatch_FullChain() {
        Integer nextYear = Date.today().year() + 1;

        Test.startTest();
        // Start with Level 1 batch
        KOR_RenewCampaignBatch batchLevel1 = new KOR_RenewCampaignBatch('Level 1', null);
        Id batchId = Database.executeBatch(batchLevel1, 200);
        Test.stopTest();

        // Verify Level 1 campaigns created for next year
        List<Campaign> newLevel1 = [SELECT Id, KOR_Year__c, ParentId, StartDate, EndDate FROM Campaign WHERE KOR_Year__c = :String.valueOf(nextYear) AND sescore__Campaign_Level__c = 'Level 1'];
        System.assertEquals(1, newLevel1.size(), '5 new Level 1 campaigns should be created');

        // Verify Level 2 campaigns created and correctly parented
        List<Campaign> newLevel2 = [SELECT Id, ParentId FROM Campaign WHERE KOR_Year__c = :String.valueOf(nextYear) AND sescore__Campaign_Level__c = 'Level 2'];
        System.assertEquals(1, newLevel2.size(), '15 new Level 2 campaigns should be created (3 per original Level 1)');
        for (Campaign c : newLevel2) {
            System.assertNotEquals(null, c.ParentId, 'Level 2 should have a parent from next-year Level 1');
            System.assert(String.valueOf(c.ParentId).startsWith(Campaign.sObjectType.getDescribe().getKeyPrefix()), 'Parent should be a valid Campaign Id');
        }

        // Verify Level 3 campaigns created and correctly parented
        List<Campaign> newLevel3 = [SELECT Id, ParentId FROM Campaign WHERE KOR_Year__c = :String.valueOf(nextYear) AND sescore__Campaign_Level__c = 'Level 3'];
        System.assertEquals(1, newLevel3.size(), '30 new Level 3 campaigns should be created (2 per original Level 2)');
        for (Campaign c : newLevel3) {
            System.assertNotEquals(null, c.ParentId, 'Level 3 should have a parent from next-year Level 2');
        }
    }

    /**
     * Test only Level 1 execution (no chaining if level not matched)
     */
    @isTest
    static void testRenewCampaignBatch_OnlyLevel1() {
        Integer nextYear = Date.today().year() + 1;

        Test.startTest();
        KOR_RenewCampaignBatch batch = new KOR_RenewCampaignBatch('Level 1', null);
        Database.executeBatch(batch, 200);
        Test.stopTest();

        List<Campaign> newCampaigns = [SELECT Id FROM Campaign WHERE KOR_Year__c = :String.valueOf(nextYear)];
        System.assert(newCampaigns.size() > 0, 'Next-year campaigns should be created');
    }

}