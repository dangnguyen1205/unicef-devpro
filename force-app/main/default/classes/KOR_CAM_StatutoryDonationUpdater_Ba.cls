/************************************************************************************
 * File Name   		: KOR_CAM_StatutoryDonationUpdater_Ba
 * Author	  		: hy.Park
 * Date				: 2025-07-09
 * Tester	  		:
 * Description 		:
 * [Case 1] CloseDate >= KOR_Statutory_Start_Date__c && CloseDate <= KOR_Statutory_End_Date__c
 * 후원금(Oppty)의 KOR_Is_Statutory_Donation__c 필드 값에 해당 캠페인의 ‘Statutory’(법정) 필드 값을 세팅한다.
 * [Case 2] 그 외 (후원금(Oppty)의 Opportunity.CloseDate가 관리 기간에 해당하지 않는 경우)
 * KOR_Is_Statutory_Donation__c 필드 값을 ‘Designated’ (지정)으로 변경한다. 해당 필드 값이 이미 ‘지정’인 경우 처리하지 않는다.
 *
 * Modification Log
 * ===================================================================================
 * Ver      Date            Author          Modification
 * ===================================================================================
 *  1.0     2025-07-09      hy.Park          Create
 * **********************************************************************************/

global without sharing class KOR_CAM_StatutoryDonationUpdater_Ba implements Database.Batchable<SObject>, Database.Stateful{
    Set<Id> setCampaignIds = new Set<Id>();
    Set<String> validDonationTypes = new Set<String>{'Statutory', 'Designated', 'Other'};

    global KOR_CAM_StatutoryDonationUpdater_Ba(Set<Id> setCampaignIds){
        this.setCampaignIds = setCampaignIds;
    }

    global Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator([
                SELECT Id, CampaignId, KOR_Gift_Date__c, KOR_Is_Statutory_Donation__c,
                       Campaign.KOR_Statutory_Start_Date__c, Campaign.KOR_Statutory_End_Date__c, Campaign.KOR_Statutory_Designated__c
                FROM Opportunity
                WHERE CampaignId IN :setCampaignIds
        ]);
    }
    global void execute(Database.BatchableContext bc, List<Opportunity> opportunityList) {
        if (opportunityList == null || opportunityList.isEmpty()) return;
        List<Opportunity> listOpptyToUpdate = new List<Opportunity>();

        for (Opportunity objOppty : opportunityList) {
            Campaign campaign = objOppty.Campaign;
            if (campaign == null) continue;

            Date startDate = campaign.KOR_Statutory_Start_Date__c;
            Date endDate = campaign.KOR_Statutory_End_Date__c;
            // 법정관리시작일, 법정관리종료일, 종료일이 Null이 아니고 종료일이 법정관리시작일과 같거나 이후, 종료일이 법정관리종료일과 같거나 이전인 경우
            Boolean isWithinPeriod = (startDate != null && endDate != null &&
                    objOppty.KOR_Gift_Date__c != null &&
                    objOppty.KOR_Gift_Date__c >= startDate &&
                    objOppty.KOR_Gift_Date__c <= endDate);
            System.debug('isWithinPeriod :: ' + isWithinPeriod);
            if (isWithinPeriod) {
                String campaignValue = campaign.KOR_Statutory_Designated__c;
                // Case 1: 법정관리 기간 내에 속함 → 해당 캠페인의 KOR_Statutory_Designated__c 필드 세팅
                if (validDonationTypes.contains(campaignValue)) {
                    objOppty.KOR_Is_Statutory_Donation__c = campaignValue;
                } else {
                    objOppty.KOR_Is_Statutory_Donation__c = 'Statutory';
                }
                System.debug('objOppty Statutory:: ' + objOppty);
                listOpptyToUpdate.add(objOppty);
            } else {
                // Case 2: 기간 외 → 'Designated'로 고정 (단, 이미 Designated인 경우 제외)
                if (objOppty.KOR_Is_Statutory_Donation__c != 'Designated') {
                    objOppty.KOR_Is_Statutory_Donation__c = 'Designated';
                    System.debug('objOppty Designated:: ' + objOppty);
                    listOpptyToUpdate.add(objOppty);
                }
            }
        }

        if (!listOpptyToUpdate.isEmpty()) {
            update listOpptyToUpdate;
        }
    }

    global void finish(Database.BatchableContext bc) {
        // 배치 종료 후 처리 필요 시 구현
    }
}