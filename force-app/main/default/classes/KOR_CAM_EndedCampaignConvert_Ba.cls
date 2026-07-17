// 종료일과 청구일 관련해서는 어떻게 관리하는지?
global without sharing class KOR_CAM_EndedCampaignConvert_Ba implements Database.Batchable<SObject>, Database.Stateful{
    
    Map<Id, Campaign> mapOriginCampaign = new Map<Id, Campaign>();

    global KOR_CAM_EndedCampaignConvert_Ba(Date endDate){
        Map<Id, Campaign> mapOriginCampaign = new Map<Id, Campaign>();

         mapOriginCampaign.putAll([
                SELECT Id, EndDate, Status, KOR_Convert_Campaign__c
                FROM   Campaign
                WHERE  EndDate =: endDate
                AND    IsActive = true
                AND    KOR_Convert_Campaign__c != null 
                AND    KOR_Convert_Campaign__R.IsActive = true
         ]);
        this.mapOriginCampaign = mapOriginCampaign;
    }

	global database.querylocator start(Database.BatchableContext BC){
		return Database.getQueryLocator([
                SELECT  Id // Id
                      , npe03__Amount__c
                      , npe03__Date_Established__c
                      , npsp__StartDate__c
                      , KOR_Sponsorship_Type__c
                      , npsp__PaymentMethod__c
                      , sescore__Mandate__c
                      , npe03__Recurring_Donation_Campaign__c
                      , npsp__Day_of_Month__c
                      , npsp__Status__c
                      , KOR_Cancel_Channel__c
                      , npsp__ClosedReason__c
                      , npe03__Open_Ended_Status__c
                      , npsp__EndDate__c
                      , npe03__Contact__c
                      , npe03__Last_Payment_Date__c
                      , KOR_Cancel_Due_Date__c
                FROM    npe03__Recurring_Donation__c
                WHERE   npe03__Recurring_Donation_Campaign__c IN: mapOriginCampaign.keySet()
                AND     npsp__Status__c IN ('New', 'Verified', 'Enrollment_In_Progress', 'Active', 'Enrolled_Manual', 'Paused')
        ]);
	}

    global void execute(Database.BatchableContext BC, List<npe03__Recurring_Donation__c> scope){

        List<npe03__Recurring_Donation__c> listUpsertRD = new List<npe03__Recurring_Donation__c>();
        npe03__Recurring_Donation__c newRD = new npe03__Recurring_Donation__c();

        Campaign originCampaign = null;
        Date refineDate = null;

        for(npe03__Recurring_Donation__c oldRD : scope) {
            originCampaign = mapOriginCampaign.get(oldRD.npe03__Recurring_Donation_Campaign__c);

            // 신규 전환 Pledge 생성 
            newRD = new npe03__Recurring_Donation__c();
            newRD.npe03__Amount__c           = oldRD.npe03__Amount__c;// 후원금액
            newRD.KOR_Sponsorship_Type__c    = oldRD.KOR_Sponsorship_Type__c;// 후원종류
            newRD.npsp__PaymentMethod__c     = oldRD.npsp__PaymentMethod__c;// 결제방식
            newRD.sescore__Mandate__c        = oldRD.sescore__Mandate__c;// 결제방법
            newRD.npsp__Day_of_Month__c      = oldRD.npsp__Day_of_Month__c;// 약정일
            newRD.npe03__Contact__c          = oldRD.npe03__Contact__c; // 후원자
            newRD.npsp__Status__c            = oldRD.npsp__Status__c; // 약정상태
            newRD.npe03__Date_Established__c = originCampaign.EndDate;// 후원신청일 
            newRD.npsp__StartDate__c         = (oldRD.npe03__Last_Payment_Date__c != null && originCampaign.EndDate < oldRD.npe03__Last_Payment_Date__c) ? oldRD.npe03__Last_Payment_Date__c : originCampaign.EndDate; // 후원시작일
            newRD.npe03__Recurring_Donation_Campaign__c = originCampaign.KOR_Convert_Campaign__c;// 캠페인

            // 기존 약정 종료 혹은 종료 예약 처리
            oldRD.npsp__ClosedReason__c  = '416.계획중단(계획기간만료)'; // 중단 사유
            oldRD.KOR_Cancel_Channel__c  = 'STCH56'; // 중단 채널 : 56.후원기간설정
            if(!(oldRD.npe03__Last_Payment_Date__c != null && originCampaign.EndDate < oldRD.npe03__Last_Payment_Date__c)) {
                oldRD.npsp__Status__c  = 'Cancelled'; // 약정 상태
                oldRD.npe03__Open_Ended_Status__c = 'Closed';
                oldRD.npsp__EndDate__c = originCampaign.EndDate; // 후원 종료일
            }
            else {
                oldRD.KOR_Cancel_Due_Date__c = oldRD.npe03__Last_Payment_Date__c;
            }

            
            listUpsertRD.add(oldRD);
            listUpsertRD.add(newRD);
        }

        upsert listUpsertRD;
    }

	global void finish(Database.BatchableContext BC){
        List<Campaign> listEndCampaign = new List<Campaign>();
        Campaign newCampaign;

        for(Id campaignId : mapOriginCampaign.keySet()) {
            newCampaign = new Campaign();
            newCampaign.Id = campaignId;
            newCampaign.Status = 'Completed';
            newCampaign.IsActive = false;
            listEndCampaign.add(newCampaign);
        }
        update listEndCampaign;
    }

}