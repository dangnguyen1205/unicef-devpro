/*
* ===============================================================
* File Name   : KOR_RD_RecurringDonations_TDTM1.cls
* Author      : Jieun.Lee
* Date        : 2025.05.08
* Description : 유니세프 한국위원회 전용 정기후원 트리거 핸들러 (Only Before Action)
* Modification Log
* ===============================================================
* Ver     Date        Author          Modification
* ===============================================================
* 1.0     2025.05.08  Jieun.Lee       Create
* 1.1     2025.07.25  Hoyeon.Park     Modified
* todo Sprint1 후원 생성 및 변경 시, 관련된 Donation의 Ask Date(원청구일자) 변경
* todo Sprint3 후원 Close Won 시, Close Date 를 오늘날짜로 변경하는 것으 Default 로 해야하는데, 각 Action 별로 넣을지 확인필요
* ===============================================================
*/

global class KOR_RD_RecurringDonations_TDTM1 extends npsp.TDTM_RunnableMutable {


    private List<npe03__Recurring_Donation__c> listNew {get;set;}
    private List<npe03__Recurring_Donation__c> listOld {get;set;}
    private Map<Id, npe03__Recurring_Donation__c> mapNew  {get;set;}
    private Map<Id, npe03__Recurring_Donation__c> mapOld  {get;set;}

    private Boolean isBeforeInsertActionPass = false;
    private Boolean isBeforeUpdateActionPass = false;
    private Boolean isBeforeDeleteActionPass = false;

    global override void run(List<SObject> listNew, List<SObject> listOld, npsp.TDTM_Runnable.Action triggerAction, Schema.DescribeSObjectResult objResult, npsp.TDTM_Runnable.DmlWrapper dmlWrapper) {

        this.listNew = (List<npe03__Recurring_Donation__c>) listNew;
        this.listOld = (List<npe03__Recurring_Donation__c>) listOld;

        if (listNew != null) {
            mapNew = new Map<Id, npe03__Recurring_Donation__c>();
            mapNew.putAll(this.listNew);
        }

        if (listOld != null) {
            mapOld = new Map<Id, npe03__Recurring_Donation__c>();
            mapOld.putAll(this.listOld);
        }

        // BEFORE INSERT Action
        if (triggerAction == npsp.TDTM_Runnable.Action.BeforeInsert) {
            setRDIdNumAndDonationName();
            changedMandateStatus();
        }
        // BEFORE UPDATE Action
        if (triggerAction == npsp.TDTM_Runnable.Action.BeforeUpdate) {
            setPledgeName();
            changedPledgeStatus();
            changedMandateStatus();
        }
        // BEFORE UPDATE Action
        if (triggerAction == npsp.TDTM_Runnable.Action.BeforeDelete) {
            // 필요 시 관련 로직 기재
        }
    }
    /*
    * @description : Pledge Id 체번
    * @see KS-524
    * @param
    * @return Name 필드 PD{0000000} Custom Setting 내 KOR_Pledge_Id_Seq__c(Object)  의 Seq__c 사용
    *
    */
    private void setRDIdNumAndDonationName() {
        List<npe03__Recurring_Donation__c> listInsertRDId = new List<npe03__Recurring_Donation__c>();
        Set<Id> setSponsorTypeIds = new Set<Id>();

        for(npe03__Recurring_Donation__c obj : listNew) {
            //250605 Default Value Setup by. Yubin
            obj.npsp__InstallmentFrequency__c = 1;
            listInsertRDId.add(obj);
            if(obj.KOR_Sponsorship_Type__c != null) {
                setSponsorTypeIds.add(obj.KOR_Sponsorship_Type__c);
            }
        }
        setRDIdNumber(listInsertRDId, 0, setSponsorTypeIds);
    }

    private static List<npe03__Recurring_Donation__c> setRDIdNumber(List<npe03__Recurring_Donation__c> records , Integer loopCount, Set<Id> setSponsorTypeIds) {
        //최대 10번 반복
        if (loopCount < 10) {
            try {
                // Custom setting 에 병렬 처리 될 경우 Exception 처리를 위해 record lock 을 걸어준다.
                List<KOR_Pledge_Id_Seq__c> listSeq = new List<KOR_Pledge_Id_Seq__c>([
                        SELECT Id, Name, Seq__c
                        FROM KOR_Pledge_Id_Seq__c
                        FOR UPDATE
                ]);

                KOR_Pledge_Id_Seq__c objSeq = !listSeq.isEmpty() ? listSeq.get(0) : new KOR_Pledge_Id_Seq__c(Name = 'seq', Seq__c = 0);
                Double objPledgeIdSeq  = objSeq.Seq__c;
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

                for (npe03__Recurring_Donation__c objRD : records) {
                    objPledgeIdSeq += 1;
                    objRD.KOR_Pledge_Id__c = 'PD' + String.valueOf(Integer.valueOf(objPledgeIdSeq)).leftPad(7, '0');
                    objRD.Name = objRD.KOR_Pledge_Id__c;
                    if(objRD.KOR_Sponsorship_Type__c != null) {
                        objRD.Name = objRD.Name + ' ' + mapSponsorShipTypeByIds.get(objRD.KOR_Sponsorship_Type__c).Name;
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
    * @description : Pledge Naming Rule
    * @see KS-524
    * @param
    * @return Name 필드 sescore__Pledge_Id__c + ' ' + KOR_Sponsorship_Type__c.Name
    *
    */
    private void setPledgeName() {
        List<npe03__Recurring_Donation__c> listRDUpsertNames = new List<npe03__Recurring_Donation__c>();
        Set<Id> setSponsorTypeIds = new Set<Id>();
        for(npe03__Recurring_Donation__c newRD : listNew) {
            //Update
            if(mapOld != null &&  mapOld.get(newRD.Id).KOR_Pledge_Id__c != newRD.KOR_Pledge_Id__c ||
                                  mapOld.get(newRD.Id).KOR_Sponsorship_Type__c != newRD.KOR_Sponsorship_Type__c ) {
                //Target
                listRDUpsertNames.add(newRD);
                //Null 이 아닐 때만, 조회
                if(newRD.KOR_Sponsorship_Type__c != null) {
                    setSponsorTypeIds.add(newRD.KOR_Sponsorship_Type__c);
                }
            }
        }

        if(!listRDUpsertNames.isEmpty()) {
            Map<Id, KOR_Common_Code__c> mapSponsorShipTypeByIds = new Map<Id, KOR_Common_Code__c>();
            if(!setSponsorTypeIds.isEmpty()) {
                mapSponsorShipTypeByIds.putAll([
                        SELECT Id, Name
                        FROM   KOR_Common_Code__c
                        WHERE  Id IN : setSponsorTypeIds
                ]);
            }
            List<npe03__Recurring_Donation__c> listRDUpsertTargets = new List<npe03__Recurring_Donation__c>();
            for(npe03__Recurring_Donation__c objTarget : listRDUpsertNames) {
                objTarget.Name = objTarget.KOR_Pledge_Id__c;
                if(objTarget.KOR_Sponsorship_Type__c != null) {
                    objTarget.Name = objTarget.Name + ' ' + mapSponsorShipTypeByIds.get(objTarget.KOR_Sponsorship_Type__c).Name;
                }
            }

            if (!listRDUpsertTargets.isEmpty()) {
                update listRDUpsertTargets;
            }
        }
    }

    private void changedMandateStatus() {
        List<npe03__Recurring_Donation__c> listRD = new List<npe03__Recurring_Donation__c>();
        Set<Id> setMandateIds = new Set<Id>();

        System.debug('listNew' + listNew);
        System.debug('mapOld' + mapOld);

        for(npe03__Recurring_Donation__c newRD : listNew) {
            // Mandate 가 변경되었을 때, 생성되었을 때
            if((mapOld != null && mapOld.get(newRD.Id).sescore__Mandate__c != newRD.sescore__Mandate__c && newRD.sescore__Mandate__c != null ) ||  (mapOld == null && newRD.sescore__Mandate__c != null)) {
                System.debug('changedMandateStatus start');
                // Target 설정
                listRD.add(newRD);
                setMandateIds.add(newRD.sescore__Mandate__c);
            }
        }
        if(!listRD.isEmpty()) {
            // Mandate 조회
            Map<Id, sescore__Mandate__c> mapMandates = new Map<Id, sescore__Mandate__c>([
                    SELECT Id, sescore__Is_Active__c, sescore__Payment_Method__c, KOR_Mandate_Status__c
                    FROM sescore__Mandate__c
                    WHERE Id IN :setMandateIds
            ]);

            // Pledge 상태 변경
            for (npe03__Recurring_Donation__c objRD : listRD) {
                System.debug('mapMandates.get(obj.sescore__Mandate__c).sescore__Payment_Method__c > ' + mapMandates.get(objRD.sescore__Mandate__c).sescore__Payment_Method__c);
                System.debug('mapMandates.get(obj.sescore__Mandate__c).KOR_Mandate_Status__c > ' + mapMandates.get(objRD.sescore__Mandate__c).KOR_Mandate_Status__c);
                System.debug('mapMandates.get(obj.sescore__Mandate__c).sescore__Is_Active__c > ' + mapMandates.get(objRD.sescore__Mandate__c).sescore__Is_Active__c);
                // 계좌이체일 때
                if (mapMandates.get(objRD.sescore__Mandate__c).sescore__Payment_Method__c == 'CMS') {
                    System.debug('CMS 진입');
                    if (mapMandates.get(objRD.sescore__Mandate__c).KOR_Mandate_Status__c == 'Rejected') {
                        objRD.npsp__Status__c = 'Enrollment_Rejected';
                        System.debug(objRD.npsp__Status__c);

                    } else if (mapMandates.get(objRD.sescore__Mandate__c).sescore__Is_Active__c == true && (mapMandates.get(objRD.sescore__Mandate__c).KOR_Mandate_Status__c == 'Processing' || mapMandates.get(objRD.sescore__Mandate__c).KOR_Mandate_Status__c == 'New')) {
                        System.debug('Processing / New ::: ' + objRD.npsp__Status__c);
                        objRD.npsp__Status__c = 'Enrollment_In_Progress';
                        System.debug(objRD.npsp__Status__c);
                    } else if (mapMandates.get(objRD.sescore__Mandate__c).KOR_Mandate_Status__c == 'Enrolled') {
                        objRD.npsp__Status__c = 'Active';
                        System.debug(objRD.npsp__Status__c);
                    }
                // 카드 또는 네이버페이일 때
                } else if(mapMandates.get(objRD.sescore__Mandate__c).sescore__Payment_Method__c == 'Card' || mapMandates.get(objRD.sescore__Mandate__c).sescore__Payment_Method__c == 'Naver Pay') {
                    if(mapMandates.get(objRD.sescore__Mandate__c).KOR_Mandate_Status__c == 'Rejected') {
                        objRD.npsp__Status__c = 'Enrollment_Rejected';
                    } else if(mapMandates.get(objRD.sescore__Mandate__c).KOR_Mandate_Status__c == 'Enrolled') {
                        objRD.npsp__Status__c = 'Active';
                    }
                }
            }
        }
    }

    private void changedPledgeStatus() {
        List<npe03__Recurring_Donation__c> listRD = new List<npe03__Recurring_Donation__c>();
        Set<Id> setMandateIds = new Set<Id>();

        for(npe03__Recurring_Donation__c newRD : listNew) {
            // Pledge의 상태가 Active에서 변경되었을 때
            // 업데이트 , 상태값이 이전과 다르고 , 이전값이 acive 이고, 바뀐값이 ~~~ 일 때
            if((mapOld != null && mapOld.get(newRD.Id).npsp__Status__c != newRD.npsp__Status__c && newRD.npsp__Status__c != null && mapOld.get(newRD.Id).npsp__Status__c == 'Active'
                && (newRD.npsp__Status__c == 'Burnt'|| newRD.npsp__Status__c == 'Rejected_Burnt' || newRD.npsp__Status__c == 'Rejected' || newRD.npsp__Status__c == 'Cancelled_Burnt' || newRD.npsp__Status__c == 'Cancelled' || newRD.npsp__Status__c == 'Paused'))) {
                System.debug('changedPledgeStatus start');
                // Target 설정
                listRD.add(newRD);
                setMandateIds.add(newRD.sescore__Mandate__c);
            }
        }
        if(!listRD.isEmpty()) {

            // Mandate 관련 Gift 조회 - 일시 후원, 결제 대기
            List<Opportunity> listGift = [
                    SELECT Id, sescore__Opportunity_Mandate__c, KOR_Pledge_Oneoff__c, StageName
                    FROM Opportunity
                    WHERE sescore__Opportunity_Mandate__c IN :setMandateIds
                    AND KOR_Pledge_Oneoff__c = 'One-off'    // 일시후원
                    AND StageName = 'Pledged'               // 결제대기
            ];

            // Mandate - Gift 매핑
            Map<Id, List<Opportunity>> mapMandateToGifts = new Map<Id, List<Opportunity>>();
            for (Opportunity gift : listGift) {
                Id mandateId = gift.sescore__Opportunity_Mandate__c;
                if (!mapMandateToGifts.containsKey(mandateId)) {
                    mapMandateToGifts.put(mandateId, new List<Opportunity>());
                }
                mapMandateToGifts.get(mandateId).add(gift);
            }

            // Mandate 관련 Pledge 조회 - 상태 = Active
            List<npe03__Recurring_Donation__c> listActiveRD = [
                    SELECT Id, sescore__Mandate__c, npsp__Status__c
                    FROM npe03__Recurring_Donation__c
                    WHERE sescore__Mandate__c IN :setMandateIds
                    AND npsp__Status__c = 'Active'
            ];

            // Mandate - Pledge 매핑
            Map<Id, List<npe03__Recurring_Donation__c>> mapMandateToActiveRD = new Map<Id, List<npe03__Recurring_Donation__c>>();
            for (npe03__Recurring_Donation__c objRD : listActiveRD) {
                Id mandateId = objRD.sescore__Mandate__c;
                if (!mapMandateToActiveRD.containsKey(mandateId)) {
                    mapMandateToActiveRD.put(mandateId, new List<npe03__Recurring_Donation__c>());
                }
                mapMandateToActiveRD.get(mandateId).add(objRD);
            }
            // Mandate의 pledge = Active 1개도 없고 결제대기&일시 gift가 1개도 없다면, 조건에 해당하는 Mandate의 isActive == false
            List<sescore__Mandate__c> mandatesToUpdate = new List<sescore__Mandate__c>();
            for (Id mandateId : setMandateIds) {
                if (!mapMandateToGifts.containsKey(mandateId) && !mapMandateToActiveRD.containsKey(mandateId)) {
                    sescore__Mandate__c mandateToUpdate = new sescore__Mandate__c(
                            Id = mandateId,
                            sescore__Is_Active__c = false
                    );
                    mandatesToUpdate.add(mandateToUpdate);
                }
            }
            // Mandate Update
            if (!mandatesToUpdate.isEmpty()) {
                try {
                    update mandatesToUpdate;
                } catch (DmlException e) {
                    System.debug('Mandate 상태 업데이트 실패: ' + e.getLineNumber() + e.getMessage());
                }
            }
        }
    }
}