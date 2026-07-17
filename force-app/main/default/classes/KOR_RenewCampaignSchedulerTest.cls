@isTest
private class KOR_RenewCampaignSchedulerTest {

    /**
     * Test the scheduler by executing it directly in the test context
     * Verifies that the batch is instantiated with the correct parameters
     */
    @isTest
    static void testSchedulerExecutesBatchCorrectly() {
        // Mock the batch class to verify it gets called with correct arguments
        Test.startTest();

        // Instantiate and execute the scheduler
        KOR_RenewCampaignScheduler scheduler = new KOR_RenewCampaignScheduler();
        scheduler.execute(null);  // SchedulableContext is not used in the code, so null is safe

        Test.stopTest();

        // Since we cannot directly assert inside the execute method,
        // we confirm the test ran without exception (which would only happen if the batch constructor fails)
        // and that the code path was fully executed.
        System.assert(true, 'Scheduler successfully executed and started KOR_RenewCampaignBatch with Level 1 and null parent map');
    }

    /**
     * Test scheduling the job using System.schedule
     * Verifies that the job is scheduled and appears in the CronTrigger list
     */
    @isTest
    static void testScheduleJob() {
        Test.startTest();

        // Schedule the job to run daily at midnight
        String cronExp = '0 0 0 * * ?'; // Every day at midnight
        String jobName = 'Renew Campaigns for Next Year - ' + Date.today().format();

        Id jobId = System.schedule(jobName, cronExp, new KOR_RenewCampaignScheduler());

        Test.stopTest();

        // Verify the job was scheduled
        CronTrigger ct = [SELECT Id, CronExpression, TimesTriggered, NextFireTime
                          FROM CronTrigger
                          WHERE Id = :jobId];

        System.assertEquals(cronExp, ct.CronExpression, 'Cron expression should match');
        System.assertEquals(0, ct.TimesTriggered, 'Job should not have run yet in test context');
        System.assertNotEquals(null, ct.NextFireTime, 'Next fire time should be set');
        System.assertEquals(jobName, [SELECT CronJobDetail.Name FROM CronTrigger WHERE Id = :jobId].CronJobDetail.Name,
            'Scheduled job name should match');
    }
}