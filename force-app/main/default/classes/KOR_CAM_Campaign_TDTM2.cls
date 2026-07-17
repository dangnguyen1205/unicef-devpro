/************************************************************************************
 * File Name   		: KOR_CAM_Campaign_TDTM2
 * Author	  		: Jieun.Lee
 * Date				: 2025-07-09
 * Tester	  		:
 * Description 		:
 * Modification Log
 * ===================================================================================
 * Ver      Date            Author          Modification
 * ===================================================================================
 *  1.0     2025-07-09      Jieun.Lee       Create
 *  1.1     2025-07-09      hy.Park         Modified
 * **********************************************************************************/
global class KOR_CAM_Campaign_TDTM2 extends npsp.TDTM_RunnableMutable {

    private List<Campaign>    listNew {get;set;}
    private List<Campaign>    listOld {get;set;}
    private Map<Id, Campaign> mapNew  {get;set;}
    private Map<Id, Campaign> mapOld  {get;set;}

    global override void run(List<SObject> listNew, List<SObject> listOld, npsp.TDTM_Runnable.Action triggerAction, Schema.DescribeSObjectResult objResult, npsp.TDTM_Runnable.DmlWrapper dmlWrapper) {

        // 변수 초기화
        this.listNew = (List<Campaign>) listNew;
        this.listOld = (List<Campaign>) listOld;
        
        if (listOld != null) {
            mapOld = new Map<Id, Campaign>();
            mapOld.putAll(this.listOld);
        }

        // AFTER UPDATE Action
        if (triggerAction == npsp.TDTM_Runnable.Action.AfterUpdate) {
            // 필요 시 관련 로직 기재
            setRelatedDonationSatutoryUpdate();
            setRelatedDonationSponsorTypeUpdate();
        }
    }
    /**
     * @description
     *   Campaign의 법정관리 기간(법정 시작일/법정 종료일)이 변경된 경우,
     *   해당 Campaign과 연결된 모든 후원금(Opportunity)의
     *   법정/지정 구분(KOR_Is_Statutory_Donation__c)을 일괄 재계산하기 위해
     *   배치(KOR_CAM_StatutoryDonationUpdater_Ba)를 호출합니다.
     *
     * @trigger-context
     *   - After Update on Campaign
     *
     * @processing
     *   1) listNew / mapOld 비교 → KOR_Statutory_Start_Date__c 또는 KOR_Statutory_End_Date__c 값이 변경된 Campaign 선별
     *   2) 변경된 Campaign Id 집합을 Batch 클래스에 전달
     *   3) Database.executeBatch 호출하여 대량의 Opportunity 레코드 업데이트 수행
     *
     * @notes
     *   - 연결된 후원금이 많을 수 있으므로 Batch Apex 사용
     *   - 스코프 크기는 180 (필요 시 조정 가능)
     *   - Campaign 날짜 값이 동일하면 배치 호출하지 않음
     *   - oldCampaign == null인 경우를 먼저 체크하여 NPE 방지
     */
    // 법정관리 시작일, 법정관리 종료일이 변경되었을 경우, 연결된 후원금을 조회하여 법정/지정 여부를 일괄 업데이트하는 배치를 호출한다.
    private void setRelatedDonationSatutoryUpdate () {
        if (listOld == null || listOld.isEmpty()) return;
        Campaign oldCampaign = null;
        Set<Id> setCampaignIds = new Set<Id>();
        // 대상 캠페인 판별
        for(Campaign newCampaign : listNew) { // 업데이트 된 캠페인 레코드 리스트를 for 문 내에서 대상 판단한다.
            oldCampaign = (mapOld != null) ? mapOld.get(newCampaign.Id) : null;
            if (oldCampaign == null) continue;

            // 법정관리시작일 혹은 법정관리종료일 필드 값이 변경되었는가?
            if(oldCampaign.KOR_Statutory_Start_Date__c != newCampaign.KOR_Statutory_Start_Date__c || oldCampaign.KOR_Statutory_End_Date__c != newCampaign.KOR_Statutory_End_Date__c) {
                // 변경되었을 경우 대상 데이터로 판단한다.
                setCampaignIds.add(newCampaign.Id);
            }
        }
        // 처리 대상 데이터가 존재할 경우
        if(!setCampaignIds.isEmpty()) {
            // 배치 호출한다.
            Database.executeBatch(new KOR_CAM_StatutoryDonationUpdater_Ba(setCampaignIds), 180);
        }
    }
    /**
     * @description
     *   Campaign의 후원종류(KOR_Sponsorship_Type__c)가 변경된 경우,
     *   해당 Campaign과 연결된 모든 후원금(Opportunity)의 후원종류를 일괄 동기화하기 위해
     *   배치(KOR_CAM_SponsorTypeDonationUpdater_Ba)를 호출합니다.
     *
     * @trigger-context
     *   - After Update on Campaign
     *
     * @processing
     *   1) listNew / mapOld 비교 → KOR_Sponsorship_Type__c 값이 변경된 Campaign만 선별
     *   2) 변경된 Campaign Id 집합을 Batch 클래스에 전달
     *   3) Database.executeBatch 호출하여 대량 Opp 업데이트 수행
     *
     * @notes
     *   - 대량의 Opportunity를 안전하게 처리하기 위해 Batch Apex 사용
     *   - 스코프 크기는 180 (필요 시 조정 가능)
     *   - Campaign 값이 동일하면 배치 호출하지 않음
     */
    // 캠페인의 후원종류 변경되었을 경우, 연결된 후원금을 조회하여 후원종류를 일괄 업데이트하는 배치를 호출한다.
    private void setRelatedDonationSponsorTypeUpdate () {
        if (listOld == null || listOld.isEmpty()) return;
        Campaign oldCampaign = null;
        Set<Id> setCampaignIds = new Set<Id>();
        // 대상 캠페인 판별
        for(Campaign newCampaign : listNew) { // 업데이트 된 캠페인 레코드 리스트를 for 문 내에서 대상 판단한다.
            oldCampaign = (mapOld != null) ? mapOld.get(newCampaign.Id) : null;
            if (oldCampaign == null) continue;

            // 후원종류 필드 값이 변경되었는가?
            if(oldCampaign.KOR_Sponsorship_Type__c != newCampaign.KOR_Sponsorship_Type__c) {
                // 변경되었을 경우 대상 데이터로 판단한다.
                setCampaignIds.add(newCampaign.Id);
            }
        }
        // 처리 대상 데이터가 존재할 경우
        if(!setCampaignIds.isEmpty()) {
            // 배치 호출한다.
            Database.executeBatch(new KOR_CAM_SponsorTypeDonationUpdater_Ba(setCampaignIds), 180);
        }
    }
}