/*
* ===============================================================
* File Name   : KOR_OPP_Donations_TDTM1.cls
* Author      : Sungju.Kang
* Date        : 2025.05.07
* Description : 유니세프 한국위원회 전용 후원금(Donation) 트리거 핸들러 (Only Before Action)
* Modification Log
* ===============================================================
* Ver     Date        Author          Modification
* ===============================================================
* 1.0     2025.06.04  Sungju.Kang       Create
* 1.1     2025.06.04  Sungju.Kang       Modify   setDonationsName() 생성
* ===============================================================
*/

global class KOR_OPP_Donations_TDTM1 extends npsp.TDTM_RunnableMutable{

    private static final Integer MANDATE_MAX_SEQ = 8;

    private List<Opportunity>    listNew {get;set;}
    private List<Opportunity>    listOld {get;set;}
    private Map<Id, Opportunity> mapOld  {get;set;}

    private Boolean isBeforeInsertActionPass = false;
    private Boolean isBeforeUpdateActionPass = false;
    private Boolean isBeforeDeleteActionPass = false;

    global override void run(List<SObject> newlist, List<SObject> oldlist, npsp.TDTM_Runnable.Action triggerAction, Schema.DescribeSObjectResult objResult, npsp.TDTM_Runnable.DmlWrapper dmlWrapper) {
        listNew = (List<Opportunity>) newlist;
        listOld = (List<Opportunity>) oldlist;

        if(listOld != null) {
            mapOld = new Map<Id, Opportunity>();
            mapOld.putAll(listOld);
        }

        // BEFORE INSERT Action
        if (triggerAction == npsp.TDTM_Runnable.Action.BeforeInsert) {
            doInsertsetDonationAskDate();
            setSponsorshipTypeByCampaign();
            setStatutoryOrDesignatedByCampaign();
            //setDonationCloseDate();
            setDonationNumAndDonationName();


        }
        // BEFORE UPDATE Action
        if (triggerAction == npsp.TDTM_Runnable.Action.BeforeUpdate) {
            //doUpdatesetDonationCloseDate();
            setSponsorshipTypeByCampaign();
            setPledgeOneoffField();
            setDonationsName();
        }
        // BEFORE DELETE Action
        if (triggerAction == npsp.TDTM_Runnable.Action.BeforeDelete) {
        }
    }
    /*
    * @description : CloseDate = 월분 - 강제 고정용 Trigger
    * After 에서 자기자신을 업데이트하는 Trigger 로 변경 (250829)
    * @see KS-524
    * @param
    * @return Name 필드 D{000000000}
    *
    */
    private void doUpdatesetDonationCloseDate() {
        for(Opportunity obj : listNew) {
            System.debug('현재 askDate 값 ' + obj.npsp__Ask_Date__c);
            System.debug('현재 CloseDate >' + obj.CloseDate);
            if(obj.CloseDate != obj.npsp__Ask_Date__c && obj.CloseDate != null && obj.npsp__Ask_Date__c != null) {
                obj.CloseDate = obj.npsp__Ask_Date__c;
            }
        }
    }

    private void doInsertsetDonationAskDate() {
        for(Opportunity obj : listNew) {
            if(mapOld == null && obj.CloseDate != null) {
                obj.npsp__Ask_Date__c = obj.CloseDate;
            }
        }
    }


    /*
    * @description : Donation Id 체번
    * @see KS-524
    * @param
    * @return Name 필드 D{000000000} Custom Setting 내 KOR_Donation_Id_Seq__c(Object)  의 Seq__c 사용
    *
    */
    private void setDonationNumAndDonationName() {
        List<Opportunity> listInsertOppId = new List<Opportunity>();
        Set<Id> setSponsorTypeIds = new Set<Id>();

        for(Opportunity obj : listNew) {
            listInsertOppId.add(obj);
            if(obj.KOR_Sponsorship_Type__c != null) {
                setSponsorTypeIds.add(obj.KOR_Sponsorship_Type__c);
            }
        }
        setRDIdNumber(listInsertOppId, 0, setSponsorTypeIds);

    }
    private static List<Opportunity> setRDIdNumber(List<Opportunity> records , Integer loopCount, Set<Id> setSponsorTypeIds) {
        //최대 10번 반복
        if (loopCount < 10) {
            try {
                // Custom setting 에 병렬 처리 될 경우 Exception 처리를 위해 record lock 을 걸어준다.
                List<KOR_Donation_Id_Seq__c> listSeq = new List<KOR_Donation_Id_Seq__c>([
                        SELECT Id, Name, Seq__c
                        FROM KOR_Donation_Id_Seq__c
                        FOR UPDATE
                ]);

                KOR_Donation_Id_Seq__c objSeq = !listSeq.isEmpty() ? listSeq.get(0) : new KOR_Donation_Id_Seq__c(Name = 'seq', Seq__c = 0);
                Double objDonationIdSeq  = objSeq.Seq__c;
                // record 개수 만큼 미리 시퀀스를 증가시킨다.
                if (objSeq == null) {
                    objSeq.Seq__c = records.size();
                    insert objSeq;
                } else {
                    objSeq.Seq__c += records.size();
                    update objSeq;
                }
                //후원종류가 존재할 시,
                Map<Id, KOR_Common_Code__c> mapSponsorShipTypeByIds = new Map<Id, KOR_Common_Code__c>();
                if(!setSponsorTypeIds.isEmpty()) {
                    mapSponsorShipTypeByIds.putAll([
                            SELECT Id, Name
                            FROM   KOR_Common_Code__c
                            WHERE  Id IN : setSponsorTypeIds
                    ]);
                }

                for (Opportunity objOpp : records) {
                    objDonationIdSeq += 1;
                    objOpp.KOR_Donation_Id__c = 'D' + String.valueOf(Integer.valueOf(objDonationIdSeq)).leftPad(9, '0');
                    objOpp.Name = objOpp.KOR_Donation_Id__c;
                    if(objOpp.KOR_Sponsorship_Type__c != null) {
                        objOpp.Name = objOpp.Name + ' ' + mapSponsorShipTypeByIds.get(objOpp.KOR_Sponsorship_Type__c).Name;
                    }
                }


            } catch (Exception e) {
                // Record Lock 에 의해 Exception 이 발생할 경우 재귀호출 한다.
                System.debug('Exception :: ' + e.getMessage());
                System.debug('Exception line :: ' + e.getLineNumber());
                loopCount++;
                setRDIdNumber(records, loopCount, setSponsorTypeIds);
            }
        }

        return records;
    }


    /*
    * @description : Donation Naming Rule
    * @see KS-524
    * @param
    * @return Name 필드 KOR_Donation_Id__c + ' ' + KOR_Sponsorship_Type__c.Name
    * Before Insert 문은 NPSP Naming Rule 을 그대로 사용하여 Before 에서 그대로 진행
    */
    private void setDonationsName() {
        List<Opportunity> listOppUpsertNames = new List<Opportunity>();
        Set<Id> setSponsorTypeIds = new Set<Id>();
        for(Opportunity newOpp : listNew) {
            //Target
            listOppUpsertNames.add(newOpp);
            //Null 이 아닐 때만, 조회
            if(newOpp.KOR_Sponsorship_Type__c != null) {
                setSponsorTypeIds.add(newOpp.KOR_Sponsorship_Type__c);
            }
            //Upsert //todo 모든 상황에서 Naming Rule 적용
            System.debug('setDonationName');
            /*if(mapOld == null   ||   (mapOld != null &&  mapOld.get(newOpp.Id).KOR_Donation_Id__c != newOpp.KOR_Donation_Id__c ||
                    mapOld.get(newOpp.Id).KOR_Sponsorship_Type__c != newOpp.KOR_Sponsorship_Type__c) ) {
            }*/
        }

        if(!listOppUpsertNames.isEmpty()) {
            Map<Id, KOR_Common_Code__c> mapSponsorShipTypeByIds = new Map<Id, KOR_Common_Code__c>();
            if(!setSponsorTypeIds.isEmpty()) {
                mapSponsorShipTypeByIds.putAll([
                        SELECT Id, Name
                        FROM   KOR_Common_Code__c
                        WHERE  Id IN : setSponsorTypeIds
                ]);
            }
            for(Opportunity objTarget : listOppUpsertNames) {
                objTarget.Name = objTarget.KOR_Donation_Id__c;
                if(objTarget.KOR_Sponsorship_Type__c != null) {
                    objTarget.Name = objTarget.Name + ' ' + mapSponsorShipTypeByIds.get(objTarget.KOR_Sponsorship_Type__c).Name;
                }
            }
        }
    }
    /**
     * @description
     * 후원금(Opportunity)의 정기/일시 여부를 구분하여 KOR_Pledge_Oneoff__c 필드에 설정합니다.
     *
     * - 정기후원(npe03__Recurring_Donation__c)이 연결되어 있는 경우: 'Pledge'
     * - 정기후원이 연결되어 있지 않은 경우: 'One-off'
     *
     * @note
     * 트리거 context에서 실행되며, 후원금 레코드의 필드값만 업데이트합니다.
     */
    private void setPledgeOneoffField() {
        if (listNew == null) return;

        for (Opportunity newOpportunity : listNew) {
            // npe03__Recurring_Donation__c 값 존재 여부에 따라 설정
            if (newOpportunity.npe03__Recurring_Donation__c != null) {
                newOpportunity.KOR_Pledge_Oneoff__c = 'Pledge';
                System.debug('objOpportunity.KOR_Pledge_Oneoff__c Pledge : ' + newOpportunity.KOR_Pledge_Oneoff__c);
            } else {
                newOpportunity.KOR_Pledge_Oneoff__c = 'One-off';
                System.debug('objOpportunity.KOR_Pledge_Oneoff__c One-off : ' + newOpportunity.KOR_Pledge_Oneoff__c);
            }
        }
    }
    /**
     * @description
     * 연결된 캠페인의 법정/지정 구분 정보를 바탕으로 후원금(Opportunity)의
     * KOR_Is_Statutory_Donation__c 필드를 자동으로 설정합니다.
     *
     * @processing
     * - 캠페인 KOR_Statutory_Designated__c 필드 값에 따라 구분:
     *   - 'Designated'         → 'Designated' 설정
     *   - 'Statutory'          → 'Statutory' 설정
     *   - 'Statutory+Designated':
     *      - 후원일이 캠페인의 법정 기간 내일 경우 → 'Statutory'
     *      - 기간 외일 경우                    → 'Designated'
     *   - 'Other'              → 'Other' 설정
     *
     * @requirement
     * - Opportunity에 CampaignId와 KOR_Gift_Date__c가 존재해야 처리됨
     * - Campaign에서 KOR_Statutory_Designated__c, KOR_Statutory_Start/End_Date__c 활용
     */
    private void setStatutoryOrDesignatedByCampaign() {
        if (listNew == null || listNew.isEmpty()) return;
        Set<Id> setCampaignIds = new Set<Id>();

        for (Opportunity newOpportunity : listNew) {
            if (newOpportunity.CampaignId != null) {
                setCampaignIds.add(newOpportunity.CampaignId);
            }
        }

        if (setCampaignIds.isEmpty()) return;

        Map<Id, Campaign> mapCampaign = new Map<Id, Campaign>([
                SELECT Id, KOR_Statutory_Designated__c, KOR_Statutory_Start_Date__c, KOR_Statutory_End_Date__c
                FROM Campaign
                WHERE Id IN :setCampaignIds
        ]);

        for (Opportunity newOpportunity : listNew) {
            if (newOpportunity.CampaignId == null || newOpportunity.KOR_Gift_Date__c == null) continue;

            Campaign campaign = mapCampaign.get(newOpportunity.CampaignId);
            if (campaign == null || campaign.KOR_Statutory_Designated__c == null) continue;

            String campaignType = campaign.KOR_Statutory_Designated__c;
            Date giftDate = newOpportunity.KOR_Gift_Date__c;
            // 연결된 캠페인이 '지정'인 경우 : '지정'
            if (campaignType == 'Designated') {
                newOpportunity.KOR_Is_Statutory_Donation__c = 'Designated';
            // 연결된 캠페인이 '법정'인 경우 : '법정'
            } else if (campaignType == 'Statutory') {
                newOpportunity.KOR_Is_Statutory_Donation__c = 'Statutory';
            // 연결된 캠페인이 '법정+지정'인 경우
            // (1) 연결된 후원금의 KOR_Gift_Date__c가 캠페인의 법정시작일~법정종료일 사이인 경우 : '법정'
            // (2) 연결된 후원금의 KOR_Gift_Date__c가 캠페인의 법정시작일~법정종료일 기간 외인 경우 '지정'
            } else if (campaignType == 'Statutory+Designated') {
                if (campaign.KOR_Statutory_Start_Date__c != null && campaign.KOR_Statutory_End_Date__c != null && giftDate >= campaign.KOR_Statutory_Start_Date__c && giftDate <= campaign.KOR_Statutory_End_Date__c) {
                    newOpportunity.KOR_Is_Statutory_Donation__c = 'Statutory';
                } else {
                    newOpportunity.KOR_Is_Statutory_Donation__c = 'Designated';
                }
            // 연결된 캠페인이 '기타'인 경우 : '기타'
            } else if(campaignType == 'Other') {
                newOpportunity.KOR_Is_Statutory_Donation__c = 'Other';
            }
        }
    }
    /**
     * @description
     *   신규 후원금(Opportunity) 생성 시, 연결된 캠페인의 후원종류(KOR_Sponsorship_Type__c)를
     *   후원금에도 동일하게 매핑합니다.
     *
     * @trigger-context
     *   - Before Insert on Donation
     *   - Before Update on Donation
     *
     * @processing
     *   1) listNew(신규 Opportunity 목록)에서 CampaignId 수집
     *   2) 해당 Campaign을 조회하여 Sponsorship Type 필드값 가져옴
     *   3) 각 Opportunity의 KOR_Sponsorship_Type__c를 무조건 Campaign 값으로 세팅
     *
     * @notes
     *   - 사용자가 편집 화면에서 입력한 값도 저장 시점에 Campaign 값으로 덮어씀
     *   - Campaign의 KOR_Sponsorship_Type__c 값이 null일 경우 Opp에는 세팅하지 않음
     *   - 벌크 처리를 위해 단일 SOQL 사용
     */
    private void setSponsorshipTypeByCampaign() {
        if (listNew == null || listNew.isEmpty()) return;
        Set<Id> setCampaignIds = new Set<Id>();
        // 대상 캠페인 Add
        for (Opportunity newOpportunity : listNew) {
            if (newOpportunity.CampaignId != null) {
                setCampaignIds.add(newOpportunity.CampaignId);
            }
        }

        if (setCampaignIds.isEmpty()) return;
        // 캠페인 조회
        Map<Id, Campaign> mapCampaign = new Map<Id, Campaign>([
                SELECT Id, KOR_Sponsorship_Type__c
                FROM Campaign
                WHERE Id IN :setCampaignIds
        ]);
        // 캠페인 값이 있는 경우 Gift에 후원종류 덮어씀
        for (Opportunity newOpportunity : listNew) {
            if (newOpportunity.CampaignId == null) continue;

            Campaign campaign = mapCampaign.get(newOpportunity.CampaignId);
            if (campaign == null || campaign.KOR_Sponsorship_Type__c == null) continue;

            // Before Update에서만 CampaignId 변경 시에 세팅
            if (Trigger.isUpdate && mapOld != null) {
                Opportunity oldGift = mapOld.get(newOpportunity.Id);
                // 캠페인이 변경된 경우
                if(oldGift != null && oldGift.CampaignId != newOpportunity.CampaignId) {
                    newOpportunity.KOR_Sponsorship_Type__c = campaign.KOR_Sponsorship_Type__c;
                // 캠페인은 그대로인데 후원종류가 다르게 입력된 경우
                } else if(oldGift != null && oldGift.CampaignId == newOpportunity.CampaignId && oldGift.KOR_Sponsorship_Type__c != newOpportunity.KOR_Sponsorship_Type__c){
                    newOpportunity.KOR_Sponsorship_Type__c = campaign.KOR_Sponsorship_Type__c;
                }
                // 변경 없는 경우
                else if (oldGift != null && oldGift.CampaignId == newOpportunity.CampaignId) {
                    continue; // 변경 없으면 건너뜀
                }
            }

            // Before Insert 연결된 캠페인의 KOR_Sponsorship_Type__c = Donation의 KOR_Sponsorship_Type__c
            if(Trigger.isInsert && campaign.KOR_Sponsorship_Type__c != null) {
                newOpportunity.KOR_Sponsorship_Type__c = campaign.KOR_Sponsorship_Type__c;
            }
        }
    }
}