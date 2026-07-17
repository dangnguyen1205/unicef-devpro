/**
 * @description :
 * @author      : thanhdang.nguyen@daeunextier.com
 * @date        : Dec-02-2025
 * @modLogs:
    ver     date            author                              modification
    1.0     Dec-02-2025     thanhdang.nguyen@daeunextier.com    created
 */
global class KOR_MarketingCloudShouldSyncScheduler implements Schedulable {
    global void execute(SchedulableContext sc) {
        Database.executeBatch(new KOR_MarketingCloudShouldSyncBatch());
    }
}