global class KOR_CAM_EndedCampaignConvert_Ba_sc implements Schedulable {

    global void execute(SchedulableContext sc) {
        KOR_CAM_EndedCampaignConvert_Ba convertBatch = new KOR_CAM_EndedCampaignConvert_Ba(system.today()); 
        Database.executeBatch(convertBatch);
    }
}