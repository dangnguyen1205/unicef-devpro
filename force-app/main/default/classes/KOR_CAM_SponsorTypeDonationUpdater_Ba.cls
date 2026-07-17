/************************************************************************************
 * File Name   		: KOR_CAM_SponsorTypeDonationUpdater_Ba
 * Author	  		: hy.Park
 * Date				: 2025-08-26
 * Tester	  		:
 * Description 		:
 * Campaign 의 KOR_Sponsorship_Type__c이 변경되는 경우, 연결된 Donation 의 KOR_Sponsorship_Type__c 업데이트
 * Modification Log
 * ===================================================================================
 * Ver      Date            Author          Modification
 * ===================================================================================
 *  1.0     2025-07-09      hy.Park          Create
 * **********************************************************************************/
 global with sharing class KOR_CAM_SponsorTypeDonationUpdater_Ba implements Database.Batchable<SObject>, Database.Stateful{
    Set<Id> setCampaignIds = new Set<Id>();

    global KOR_CAM_SponsorTypeDonationUpdater_Ba(Set<Id> setCampaignIds){
        this.setCampaignIds = setCampaignIds;
    }

    global Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator([
                SELECT Id, CampaignId, KOR_Sponsorship_Type__c, Campaign.KOR_Sponsorship_Type__c
                FROM Opportunity
                WHERE CampaignId IN :setCampaignIds
        ]);
    }
    global void execute(Database.BatchableContext bc, List<Opportunity> opportunityList) {
        if (opportunityList == null || opportunityList.isEmpty()) return;

        List<Opportunity> listDonationToUpdate = new List<Opportunity>();

        for (Opportunity objDonation : opportunityList) {
            Campaign campaign = objDonation.Campaign;
            if (campaign == null) continue;

            if (campaign != null && campaign.KOR_Sponsorship_Type__c != null) {
                objDonation.KOR_Sponsorship_Type__c = campaign.KOR_Sponsorship_Type__c;
                listDonationToUpdate.add(objDonation);
            } else if(campaign != null && campaign.KOR_Sponsorship_Type__c == null) {
                objDonation.KOR_Sponsorship_Type__c = null;
                listDonationToUpdate.add(objDonation);
            }
        }

        if (!listDonationToUpdate.isEmpty()) {
            update listDonationToUpdate;
        }
    }

    global void finish(Database.BatchableContext bc) {
        // 배치 종료 후 처리 필요 시 구현
    }
}