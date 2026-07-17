/**
 * Created by hy.Park on 2025-07-09.
 */

@IsTest
public with sharing class KOR_CAM_StatutoryDonationUpdater_BaTest {
    @isTest
    static void testStatutoryDonationUpdate() {
        // 테스트용 Campaign 생성 (법정관리 기간 포함)
        Campaign testCampaign = new Campaign(
                Name = '법정 캠페인',
                StartDate = System.today().addDays(-30),
                EndDate = System.today().addDays(30),
                KOR_Statutory_Start_Date__c = System.today().addDays(-10),
                KOR_Statutory_End_Date__c = System.today().addDays(10),
                KOR_Statutory_Designated__c = 'Statutory' // 예상값
        );
        insert testCampaign;

        // 캠페인과 연결된 Opportunity 생성 (기간 내)
        Opportunity listOppty1 = new Opportunity(
                Name = '기부금1',
                StageName = 'Closed Won',
                CloseDate = System.today(),
                Amount = 10000,
                CampaignId = testCampaign.Id
        );

        // 기간 외 Opportunity
        Opportunity listOppty2 = new Opportunity(
                Name = '기부금2',
                StageName = 'Closed Won',
                CloseDate = System.today().addDays(20), // 관리 종료일 이후
                Amount = 20000,
                CampaignId = testCampaign.Id,
                KOR_Is_Statutory_Donation__c = 'Statutory' // 원래 값
        );

        insert new List<Opportunity>{ listOppty1, listOppty2 };

        // 배치 실행
        Test.startTest();
        Set<Id> campaignIds = new Set<Id>{ testCampaign.Id };
        KOR_CAM_StatutoryDonationUpdater_Ba batch = new KOR_CAM_StatutoryDonationUpdater_Ba(campaignIds);
        Database.executeBatch(batch, 50);
        Test.stopTest();

        // 결과 검증
        List<Opportunity> listUpdatedOppties = [
                SELECT Id, KOR_Is_Statutory_Donation__c, CloseDate
                FROM Opportunity
                WHERE Id IN :new List<Id>{ listOppty1.Id, listOppty2.Id }
        ];

        for (Opportunity objOppty : listUpdatedOppties) {
            if (objOppty.CloseDate >= testCampaign.KOR_Statutory_Start_Date__c &&
                    objOppty.CloseDate <= testCampaign.KOR_Statutory_End_Date__c) {
                System.assertEquals('Statutory', objOppty.KOR_Is_Statutory_Donation__c,
                        '법정 기간 내에 있는 후원금은 Statutory로 설정되어야 합니다.');
            } else {
                System.assertEquals('Designated', objOppty.KOR_Is_Statutory_Donation__c,
                        '법정 기간 외 후원금은 Designated로 설정되어야 합니다.');
            }
        }
    }
}