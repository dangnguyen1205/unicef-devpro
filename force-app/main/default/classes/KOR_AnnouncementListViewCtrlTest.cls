/**
 * @description : test class for KOR_ContentDocumentLinkTriggerHandler
 * @author      : thanhdang.nguyen@daeunextier.com
 * @date        : Dec-29-2025
 * @modLogs:
    ver     date            author                              modification
    1.0     Dec-29-2025     thanhdang.nguyen@daeunextier.com    created
 */
@isTest
private class KOR_AnnouncementListViewCtrlTest {

    /**
     * Setup test data: creates 10 announcement records for use in all test methods
     */
    @TestSetup
    static void setup() {
        List<KOR_CTI_Announcement__c> announcements = new List<KOR_CTI_Announcement__c>();
        for (Integer i = 0; i < 10; i++) {
            announcements.add(new KOR_CTI_Announcement__c(
                Name = 'Test Announcement ' + i,
                KOR_Importance__c = (i < 3 ? true : false)
            ));
        }
        insert announcements;
    }

    /**
     * Tests initData() method under normal conditions
     */
    @isTest
    static void testInitData_Success() {
        Test.startTest();
        Map<String, Object> result = KOR_AnnouncementListViewCtrl.initData(5, 0);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result map should not be null');
        System.assert(result.containsKey('domain'), 'Result should contain domain key');
        System.assert(result.containsKey('username'), 'Result should contain username key');
        System.assert(result.containsKey('announcements'), 'Result should contain announcements key');
        System.assert(result.containsKey('announcementObjectLabel'), 'Result should contain object label');
        System.assert(result.containsKey('announcementObjectLabelPlural'), 'Result should contain plural label');
        System.assert(result.containsKey('recordTypeInfos'), 'Result should contain recordTypeInfos key');

        List<KOR_CTI_Announcement__c> annList = (List<KOR_CTI_Announcement__c>) result.get('announcements');
        System.assertEquals(5, annList.size(), 'Should return exactly the specified limit of 5 records');

        // IS_COMMUNITY should be false in standard test context
        System.assertEquals(false, KOR_AnnouncementListViewCtrl.IS_COMMUNITY,
            'In test context, execution is not in a community');
    }

    /**
     * Tests deleteAnnouncementsById() - successful deletion of existing records
     */
    @isTest
    static void testDeleteAnnouncementsById_Success() {
        List<KOR_CTI_Announcement__c> announcements = [SELECT Id FROM KOR_CTI_Announcement__c LIMIT 3];
        List<String> idList = new List<String>();
        for (KOR_CTI_Announcement__c ann : announcements) {
            idList.add(ann.Id);
        }

        Test.startTest();
        KOR_AnnouncementListViewCtrl.deleteAnnouncementsById(idList);
        Test.stopTest();

        List<KOR_CTI_Announcement__c> remaining = [SELECT Id FROM KOR_CTI_Announcement__c WHERE Id IN :idList];
        System.assertEquals(0, remaining.size(), 'All specified records should have been deleted');
    }

    /**
     * Tests deleteAnnouncementsById() with non-existent IDs - should not throw error
     */
    @isTest
    static void testDeleteAnnouncementsById_NonExistentIds() {
        List<String> fakeIds = new List<String>{'a0A000000000000AAA', 'a0A000000000001AAA'};

        Test.startTest();
        KOR_AnnouncementListViewCtrl.deleteAnnouncementsById(fakeIds); // Should execute silently
        Test.stopTest();

        System.assert(true, 'Method should handle non-existent IDs without exception');
    }

    /**
     * Tests exception handling - forces a query error and verifies custom exception is thrown
     */
    @isTest
    static void testExceptionHandling() {
        String invalidFilter = 'NonExistentField__c = \'value\''; // Will cause query exception

        Exception caughtEx;
        Test.startTest();
        try {
            KOR_AnnouncementListViewCtrl.queryRecords(5, 0, invalidFilter, 'Name');
        } catch (Exception e) {
            caughtEx = e;
        }
        Test.stopTest();

        System.assertNotEquals(null, caughtEx, 'An exception should be caught');
        System.assert(caughtEx instanceof KOR_AnnouncementListViewCtrl.KOR_AnnouncementListViewCtrlException,
            'Exception should be wrapped in the custom controller exception');
    }

    /**
     * Indirectly tests private getRecordTypeInfos() via initData()
     */
    @isTest
    static void testGetRecordTypeInfos_ViaInitData() {
        Map<String, Object> data = KOR_AnnouncementListViewCtrl.initData(1, 0);
        List<Object> recordTypes = (List<Object>) data.get('recordTypeInfos');

        System.assertNotEquals(null, recordTypes, 'Record type information should be returned');
    }

    /**
     * Tests DOMAIN_URL property in internal (non-community) context
     */
    @isTest
    static void testDomainUrl_InternalContext() {
        String domain = KOR_AnnouncementListViewCtrl.DOMAIN_URL;
        System.assert(domain.contains('salesforce.com') || domain.contains('lightning.force.com'),
            'In test context, domain should be the org domain URL');
    }
}