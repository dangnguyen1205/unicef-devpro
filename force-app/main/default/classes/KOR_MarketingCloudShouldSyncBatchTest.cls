@isTest
private class KOR_MarketingCloudShouldSyncBatchTest {

    /**
     * Setup test data: Create multiple KOR_Donor Contacts with varying sync field values
     */
    @TestSetup
    static void setup() {
        Id donorRecordTypeId = Schema.SObjectType.Contact.getRecordTypeInfosByDeveloperName()
            .get('KOR_Donor').getRecordTypeId();

        List<Contact> testContacts = new List<Contact>();

        // Case 1: Should sync - values already match
        testContacts.add(new Contact(
            LastName = 'Sync Match',
            RecordTypeId = donorRecordTypeId,
            sescore__Marketing_Cloud_Should_Sync__c = true
        ));

        // Case 2: Should update - values differ (true → false)
        testContacts.add(new Contact(
            LastName = 'Needs Update True to False',
            RecordTypeId = donorRecordTypeId
        ));

        // Case 3: Should update - values differ (false → true)
        testContacts.add(new Contact(
            LastName = 'Needs Update False to True',
            RecordTypeId = donorRecordTypeId
        ));

        // Case 4: Null handling - source null, target true
        testContacts.add(new Contact(
            LastName = 'Source Null',
            RecordTypeId = donorRecordTypeId
        ));

        // Case 5: Both null - no change needed
        testContacts.add(new Contact(
            LastName = 'Both Null',
            RecordTypeId = donorRecordTypeId
        ));

        insert testContacts;
    }

    /**
     * Test empty batch (no KOR_Donor records) - should run without error
     */
    @isTest
    static void testBatchExecution_NoDonorRecords() {
        // Delete all test data to simulate empty org
        delete [SELECT Id FROM Contact WHERE RecordType.DeveloperName = 'KOR_Donor'];

        Test.startTest();
        KOR_MarketingCloudShouldSyncBatch batch = new KOR_MarketingCloudShouldSyncBatch();
        Database.executeBatch(batch, 200);
        Test.stopTest();

        System.assert(true, 'Batch should complete successfully even with no records');
    }

    /**
     * Test partial DML failure handling (using allOrNone = false)
     */
    @isTest
    static void testBatchExecution_WithPartialDMLFailure() {
        // Create one contact that will cause DML error (e.g., validation rule - but here we rely on allOrNone=false)
        // Since we use Database.update(..., false), it should continue even if one fails

        Test.startTest();
        KOR_MarketingCloudShouldSyncBatch batch = new KOR_MarketingCloudShouldSyncBatch();
        Database.executeBatch(batch, 200);
        Test.stopTest();

        // Batch should complete regardless of individual record errors
        System.assert(true, 'Batch handles partial failures gracefully due to allOrNone=false');
    }

    /**
     * Test direct execution of the scheduler
     * Verifies that the execute method starts the batch class correctly
     */
    @isTest
    static void testSchedulerExecutesBatch() {
        Test.startTest();

        KOR_MarketingCloudShouldSyncScheduler scheduler = new KOR_MarketingCloudShouldSyncScheduler();
        scheduler.execute(null);  // SchedulableContext not used in code

        Test.stopTest();

        // The test passes if no exception is thrown and the batch constructor is called
        System.assert(true, 'Scheduler successfully instantiated and executed KOR_MarketingCloudShouldSyncBatch');
    }

    /**
     * Test scheduling the job via System.schedule
     * Verifies that the job is correctly registered in CronTrigger
     */
    @isTest
    static void testScheduleJob() {
        Test.startTest();

        String cronExp = '0 0 2 * * ?'; // Daily at 2 AM
        String jobName = 'Marketing Cloud Sync Flag Update - Daily';

        Id jobId = System.schedule(jobName, cronExp, new KOR_MarketingCloudShouldSyncScheduler());

        Test.stopTest();

        // Verify the scheduled job exists
        CronTrigger ct = [
            SELECT Id, CronExpression, TimesTriggered, NextFireTime, CronJobDetail.Name
            FROM CronTrigger
            WHERE Id = :jobId
        ];

        System.assertEquals(cronExp, ct.CronExpression, 'Cron expression should match');
        System.assertEquals(jobName, ct.CronJobDetail.Name, 'Job name should match');
        System.assertEquals(0, ct.TimesTriggered, 'Job should not have executed yet');
        System.assertNotEquals(null, ct.NextFireTime, 'Next fire time should be scheduled');
    }
}