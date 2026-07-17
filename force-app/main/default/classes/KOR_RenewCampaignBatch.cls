/**
 * @description : create next year Campaign records
 * @author      : thanhdang.nguyen@daeunextier.com
 * @date        : Oct-23-2025
 * @modLogs:
    ver     date            author                              modification
    1.0     Oct-23-2025     thanhdang.nguyen@daeunextier.com    created
 */
public class KOR_RenewCampaignBatch implements Database.Batchable<sObject>, Database.Stateful {
    private String campaignLevel;
    private String currentYear;
    private String nextYear;
    private Map<String, String> parentIdMap;
    private static final String LEVEL_1         = 'Level 1';
    private static final String LEVEL_2         = 'Level 2';
    private static final String LEVEL_3         = 'Level 3';
    private static final Integer BATCH_SIZE     = 200;

    public KOR_RenewCampaignBatch(String campaignLevel, Map<String, String> parentIdMap) {
        this.campaignLevel  = campaignLevel;
        this.parentIdMap    = parentIdMap != null ? parentIdMap : new Map<String, String>();

        Integer year        = Date.today().year();
        this.currentYear    = String.valueOf(year);
        this.nextYear       = String.valueOf(year + 1);
    }

    /**
     * @description : get Campaign records from which next-year records will be created
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Oct-23-2025
     * @modLogs:
        ver     date            author                              modification
        1.0     Oct-23-2025     thanhdang.nguyen@daeunextier.com    created
    */
    public Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator([
            SELECT Id
                ,Name
                ,KOR_Year__c
                ,sescore__Aim__c
                ,IsActive
                ,Description
                ,KOR_Auto_Generate__c
                ,ParentId
                ,sescore__Campaign_Objective__c
                ,sescore__Channel__c
                ,KOR_Department__c
                ,sescore__Fund_Earmarking__c
                ,KOR_Sponsorship_Type__c
                ,KOR_Statutory_Designated__c
                // ,StartDate
                // ,EndDate
                ,sescore__Program_Thematic__c
                ,KOR_Convert_Campaign__c
                ,sescore__Campaign_Level__c
                ,KOR_Campaign_Type__c
                ,KOR_Statutory_Start_Date__c
                ,KOR_Statutory_End_Date__c
                ,KOR_TM_Outbound_Type__c
                ,KOR_CMPN_RESULT__c
                ,KOR_Management_Status__c
                ,KOR_Category__c
                ,KOR_Capacity__c
                ,KOR_Winner_Result_Visibility__c
                ,KOR_On_Site_Attendance__c
                ,KOR_Share_With_Agency__c
                ,KOR_Place__c
                ,KOR_Remark__c
            FROM Campaign
            WHERE KOR_Year__c = :currentYear
                AND KOR_Auto_Generate__c = true
                AND sescore__Campaign_Level__c = :campaignLevel
        ]);
    }

    /**
     * @description : execute
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Oct-23-2025
     * @modLogs:
        ver     date            author                              modification
        1.0     Oct-23-2025     thanhdang.nguyen@daeunextier.com    created
    */
    public void execute(Database.BatchableContext bc, List<Campaign> campaigns) {
        List<Campaign> nextYearCampaigns = new List<Campaign>();
        Database.SaveResult[] saveResult;

        // generate new campaigns from current campaigns
        for (Campaign cmp : campaigns) {
            Campaign newCampaign = cmp.clone(false, false, false, false);
            newCampaign.KOR_Year__c = nextYear;
            // newCampaign.StartDate = cmp.StartDate != null ? cmp.StartDate.addYears(1) : null;
            // newCampaign.EndDate = cmp.EndDate != null ? cmp.EndDate.addYears(1) : null;

            if (this.campaignLevel == LEVEL_1) {
                nextYearCampaigns.add(newCampaign);

            } else if ( (this.campaignLevel == LEVEL_2 || this.campaignLevel == LEVEL_3)
                        && parentIdMap.containsKey(cmp.ParentId)) {

                newCampaign.ParentId = parentIdMap.get(cmp.ParentId);
                nextYearCampaigns.add(newCampaign);
            }
        }

        // create new campaigns
        saveResult = Database.insert(nextYearCampaigns, false);

        if (this.campaignLevel == LEVEL_1 || this.campaignLevel == LEVEL_2) {
            this.parentIdMap = new Map<String, String>(); // reset map

            // generate parentId map (for next campaign levels)
            for (Integer i = 0; i < saveResult.size(); i++) {
                Database.SaveResult sr = saveResult[i];
                Boolean isSaveSuccess = sr.isSuccess();

                if (isSaveSuccess) {
                    String correspondCampaignId = campaigns[i].Id;
                    this.parentIdMap.put(correspondCampaignId, sr.getId());
                }
                // else {
                //     System.debug(sr.getErrors()[0].getMessage());
                // }
            }
        }
    }

    /**
     * @description : finish
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Oct-23-2025
     * @modLogs:
        ver     date            author                              modification
        1.0     Oct-23-2025     thanhdang.nguyen@daeunextier.com    created
    */
    public void finish(Database.BatchableContext bc) {
        if (this.campaignLevel == LEVEL_1) {
            KOR_RenewCampaignBatch campaignBatch = new KOR_RenewCampaignBatch(LEVEL_2, this.parentIdMap);
            Database.executeBatch(campaignBatch, BATCH_SIZE);

        } else if (this.campaignLevel == LEVEL_2) {
            KOR_RenewCampaignBatch campaignBatch = new KOR_RenewCampaignBatch(LEVEL_3, this.parentIdMap);
            Database.executeBatch(campaignBatch, BATCH_SIZE);
        }
    }
}