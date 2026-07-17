/*
* ===============================================================
* File Name   : KOR_PAYM_Mandates_TDTM1.cls
* Author      : Jieun.Lee
* Date        : 2025.05.07
* Description : 유니세프 한국위원회 전용 결제수단 트리거 핸들러 (Only Before Action)
* Modification Log
* ===============================================================
* Ver     Date        Author          Modification
* ===============================================================
* 1.0     2025.05.07  Jieun.Lee       Create
* ===============================================================
*/

global class KOR_PAYM_Mandates_TDTM1 extends npsp.TDTM_RunnableMutable {

    private static final Integer MANDATE_MAX_SEQ = 8;

    private List<sescore__Mandate__c>    listNew {get;set;}
    private List<sescore__Mandate__c>    listOld {get;set;}
    private Map<Id, sescore__Mandate__c> mapNew  {get;set;}
    private Map<Id, sescore__Mandate__c> mapOld  {get;set;}

    private Boolean isBeforeInsertActionPass = false;
    private Boolean isBeforeUpdateActionPass = false;
    private Boolean isBeforeDeleteActionPass = false;

    global override void run(List<SObject> listNew, List<SObject> listOld, npsp.TDTM_Runnable.Action triggerAction, Schema.DescribeSObjectResult objResult, npsp.TDTM_Runnable.DmlWrapper dmlWrapper) {

        this.listNew = (List<sescore__Mandate__c>) listNew;
        this.listOld = (List<sescore__Mandate__c>) listOld;

        if (listNew != null) {
            mapNew = new Map<Id, sescore__Mandate__c>();
            mapNew.putAll(this.listNew);
        }

        if (listOld != null) {
            mapOld = new Map<Id, sescore__Mandate__c>();
            mapOld.putAll(this.listOld);
        }

        // BEFORE INSERT Action
        if (triggerAction == npsp.TDTM_Runnable.Action.BeforeInsert) {
            if(!isBeforeInsertActionPass) {
                setDefaultValues();
            }
        }
        // BEFORE UPDATE Action
        if (triggerAction == npsp.TDTM_Runnable.Action.BeforeUpdate) {
            if(!isBeforeUpdateActionPass) {
                preventUpdateMandateField();
                resetAuthAccountAndPath();
                changedPaymentPledgeStatus();
                changedMDMethodUpdateRDMethod();
            }
        }
        // BEFORE DELETE Action
        if (triggerAction == npsp.TDTM_Runnable.Action.BeforeDelete) {
            if(!isBeforeDeleteActionPass) {
                // 필요 시 추후 로직 기재
            }
        }
    }

    private void setDefaultValues() {
        Set<Id> setContactIds = new Set<Id>();

        for(sescore__Mandate__c newMandate : listNew) {
            setContactIds.add(newMandate.sescore__Contact__c);
        }
        // 결제수단 번호 세팅
        setMandateId(setContactIds);
    }

    private void setMandateId(Set<Id> setContactIds) {
        Map<Id, Integer> mapMaxSeqByContact = new Map<Id, Integer>();

        Map<Id, Contact> mapContactById = new Map<Id, Contact>([
                SELECT Id
                     , sescore__Supporter_Id__c
                FROM   Contact
                WHERE  Id IN :setContactIds
        ]);

        List<AggregateResult> listContactGroup = [
                SELECT sescore__Contact__c contactId
                     , MAX(KOR_Mandate_Id__c) mandateNo
                FROM   sescore__Mandate__c
                WHERE  sescore__Contact__c IN : setContactIds
                GROUP BY sescore__Contact__c
                ORDER BY sescore__Contact__c
        ];

        Id contactId = null;
        String contactNo = null;
        String mandateNo = null;
        Integer maxMandateNumber = null;

        for(AggregateResult aggResult : listContactGroup) {

            maxMandateNumber = 0;
            contactId = (Id) aggResult.get('contactId'); // Contact Record Id

//            if(aggResult.get('mandateNo') != null) {
//                mandateNo = (String) aggResult.get('mandateNo');
//                maxMandateNumber = Integer.valueOf(mandateNo.substring(MANDATE_MAX_SEQ)); // Mandate Max Sequence
//            }
//            mapMaxSeqByContact.put(contactId, maxMandateNumber);
            if (aggResult.get('mandateNo') != null) {
                mandateNo = (String) aggResult.get('mandateNo');
                System.debug('mandateNo ::: ' + mandateNo);
                if (mandateNo.length() > MANDATE_MAX_SEQ) {
                    maxMandateNumber = Integer.valueOf(mandateNo.substring(MANDATE_MAX_SEQ));
                } else {
                    maxMandateNumber = 0; // 또는 예외 던지거나 기본값 처리
                }
                mapMaxSeqByContact.put(contactId, maxMandateNumber);
            }
        }

        for (sescore__Mandate__c newMandate : listNew) {
            contactId = newMandate.sescore__Contact__c;
            contactNo = mapContactById.get(contactId).sescore__Supporter_Id__c;
            maxMandateNumber = (mapMaxSeqByContact.get(contactId) != null) ?  mapMaxSeqByContact.get(contactId) + 1 : 1;
            newMandate.KOR_Mandate_Id__c = contactNo + 'U' + String.valueOf(maxMandateNumber).leftPad(2, '0');// 2025-06-11 납부자번호 채번 규칙 변경 : 시퀀스 앞에 'U' 추가

            if(newMandate.sescore__Payment_Method__c == 'Bank Transfer') {
                newMandate.KOR_Payer_Number__c = newMandate.KOR_Mandate_Id__c;
            }

            mapMaxSeqByContact.put(contactId, maxMandateNumber);
        }
    }

    // 결제정보 활성화 시, 특정 필드 변경 불가 처리
    private void preventUpdateMandateField() {
        if (listNew == null || mapOld == null) return;

        for (sescore__Mandate__c newMandate : listNew) {
            // 조건: 업데이트인 경우, 활성 상태이며, 인증 상태가 Enrolled 또는 Processing인 경우
            if (mapOld != null && newMandate.sescore__Is_Active__c == true && mapOld.get(newMandate.Id).sescore__Is_Active__c == newMandate.sescore__Is_Active__c && (newMandate.KOR_Mandate_Status__c == 'Enrolled' || newMandate.KOR_Mandate_Status__c == 'Processing')) {

                sescore__Mandate__c oldMandate = mapOld.get(newMandate.Id);

                // 민감 필드 변경 시 예외 발생
                if (newMandate.KOR_Bank_Card_Name__c != oldMandate.KOR_Bank_Card_Name__c ||
                    newMandate.KOR_Account_Card_Number__c != oldMandate.KOR_Account_Card_Number__c ||
                    newMandate.KOR_Bank_Card_Holder_Name__c != oldMandate.KOR_Bank_Card_Holder_Name__c ||
                    newMandate.KOR_Resident_Registration_Number__c != oldMandate.KOR_Resident_Registration_Number__c ||
                    newMandate.sescore__Card_Token__c != oldMandate.sescore__Card_Token__c ||
                    newMandate.KOR_Holder_Mobile__c != oldMandate.KOR_Holder_Mobile__c ||
                    newMandate.KOR_Is_Auth_Account__c != oldMandate.KOR_Is_Auth_Account__c ||
                    newMandate.KOR_Evidence_Path__c != oldMandate.KOR_Evidence_Path__c) {

                    newMandate.addError('현재 상태에서는 결제 정보 변경이 불가합니다.');
                }
            }
        }
    }

    // 자동이체 결제 수단 정보 변경 시, 계좌검증상태 및 증빙파일 초기화
    private void resetAuthAccountAndPath() {
        if (listNew == null || mapOld == null) return;

        for (sescore__Mandate__c newMandate : listNew) {
            // 조건: 업데이트인 경우, Mandate의 상태가 New 또는 Rejected 인 경우에 계좌번호 또는 생년월일 변경 하는 경우
            if (mapOld != null && (newMandate.KOR_Mandate_Status__c == 'New' || newMandate.KOR_Mandate_Status__c == 'Rejected') &&
               (newMandate.KOR_Account_Card_Number__c != mapOld.get(newMandate.Id).KOR_Account_Card_Number__c || newMandate.KOR_Resident_Registration_Number__c != mapOld.get(newMandate.Id).KOR_Resident_Registration_Number__c)) {
                // 계좌검증상태 및 증빙파일 필드 초기화
                newMandate.KOR_Is_Auth_Account__c = false;
                newMandate.sescore__Is_Active__c = false;
                newMandate.KOR_Evidence_Path__c = null;
            }
        }
    }

    // 결제 수단 상태 변경 시, Pledge Status 변경
    private void changedPaymentPledgeStatus() {

        Map<Id, sescore__Mandate__c> mapNewMandate = new Map<Id, sescore__Mandate__c>();
        Map<Id, sescore__Mandate__c> mapOldMandate = new Map<Id, sescore__Mandate__c>();
        Set<Id> setMandateIds = new Set<Id>();
        // 상태가 변경된 Mandate만 필터링
        for (sescore__Mandate__c newMandate : listNew) {
            sescore__Mandate__c oldMandate = mapOld.get(newMandate.Id);
            if (newMandate.sescore__Is_Active__c == true && oldMandate != null && (oldMandate.KOR_Mandate_Status__c != newMandate.KOR_Mandate_Status__c || newMandate.sescore__Card_Token__c != null || (newMandate.KOR_Is_Auth_Account__c == true && newMandate.KOR_Evidence_Path__c != null))) {
                mapNewMandate.put(newMandate.Id, newMandate);
                mapOldMandate.put(newMandate.Id, oldMandate);
                // 결제방법 : 카드 또는 네이버페이 + 토큰 있을 경우
                if ((newMandate.sescore__Payment_Method__c == 'Card' || newMandate.sescore__Payment_Method__c == 'Naver Pay') && newMandate.sescore__Card_Token__c != null) {
                    newMandate.sescore__Is_Active__c = true;
                    newMandate.KOR_Mandate_Status__c = 'Enrolled';
                    setMandateIds.add(newMandate.Id);
                }
                // CMS 방식
                else if (newMandate.sescore__Payment_Method__c == 'CMS') {
                    // 1. isActive == true , Status Enrolled로 변경
                    if (newMandate.sescore__Is_Active__c && newMandate.KOR_Mandate_Status__c == 'Enrolled' && oldMandate.KOR_Mandate_Status__c != 'Enrolled') {
                        setMandateIds.add(newMandate.Id);
                    }
                    // 2. isActive == true , Status Rejected로 변경
                    else if (newMandate.sescore__Is_Active__c && newMandate.KOR_Mandate_Status__c == 'Rejected' && oldMandate.KOR_Mandate_Status__c != 'Rejected') {
                        setMandateIds.add(newMandate.Id);
                    }
                    // 3. 계좌 인증여부, 증빙파일 여부
                    else if (newMandate.KOR_Is_Auth_Account__c == true && newMandate.KOR_Evidence_Path__c != null) {
                        newMandate.sescore__Is_Active__c = true;
                        setMandateIds.add(newMandate.Id);
                    }
                }
            }
        }
        if (!setMandateIds.isEmpty()) {
            // 해당 Mandate에 연결된 Pledge 조회
            List<npe03__Recurring_Donation__c> pledgesToUpdate = new List<npe03__Recurring_Donation__c>();
            for (npe03__Recurring_Donation__c pledge : [
                    SELECT Id, npsp__Status__c, npsp__PaymentMethod__c, sescore__Mandate__c
                    FROM npe03__Recurring_Donation__c
                    WHERE sescore__Mandate__c IN :setMandateIds
            ]) {
                Id mandateId = pledge.sescore__Mandate__c;
                sescore__Mandate__c newMandate = mapNewMandate.get(mandateId);
                sescore__Mandate__c oldMandate = mapOldMandate.get(mandateId);
                if (newMandate == null || oldMandate == null) continue;

                // 결제방법 : 카드 또는 네이버페이 + 토큰 있을 경우
                if ((newMandate.sescore__Payment_Method__c == 'Card' || newMandate.sescore__Payment_Method__c == 'Naver Pay') && newMandate.sescore__Card_Token__c != null) {
                    if (pledge.npsp__Status__c != 'Active') {
                        pledge.npsp__Status__c = 'Active';
                        pledgesToUpdate.add(pledge);
                    }
                }
                // CMS 방식
                else if (newMandate.sescore__Payment_Method__c == 'CMS') {
                    // 1. isActive == true , Status Enrolled로 변경
                    if (newMandate.sescore__Is_Active__c && newMandate.KOR_Mandate_Status__c == 'Enrolled' && oldMandate.KOR_Mandate_Status__c != 'Enrolled') {
                        if (pledge.npsp__Status__c != 'Active') {
                            pledge.npsp__Status__c = 'Active';
                            pledgesToUpdate.add(pledge);
                        }
                    }
                    // 2. isActive == true , Status Rejected로 변경
                    else if (newMandate.sescore__Is_Active__c && newMandate.KOR_Mandate_Status__c == 'Rejected' && oldMandate.KOR_Mandate_Status__c != 'Rejected') {
                        if (pledge.npsp__Status__c != 'Enrollment_Rejected') {
                            pledge.npsp__Status__c = 'Enrollment_Rejected';
                            pledgesToUpdate.add(pledge);
                        }
                    }
                    // 3. 계좌 인증여부, 증빙파일 여부
                    else if (newMandate.KOR_Is_Auth_Account__c == true && newMandate.KOR_Evidence_Path__c != null) {
                        if (pledge.npsp__Status__c != 'Enrollment_In_Progress') {
                            pledge.npsp__Status__c = 'Enrollment_In_Progress';
                            pledgesToUpdate.add(pledge);
                        }
                    }
                }
            }

            // 상태 업데이트
            if (!pledgesToUpdate.isEmpty()) {
                try {
                    update pledgesToUpdate;
                } catch (DmlException e) {
                    System.debug('Pledge 상태 업데이트 실패: ' + e.getLineNumber() + e.getMessage());
                }
            }
        }
    }
    // Mandate의 결제수단 변경 시, Pledge의 결제 수단도 변경.
    private void changedMDMethodUpdateRDMethod() {

        Map<Id, sescore__Mandate__c> mapNewMandate = new Map<Id, sescore__Mandate__c>();
        Map<Id, sescore__Mandate__c> mapOldMandate = new Map<Id, sescore__Mandate__c>();
        Set<Id> setMandateIds = new Set<Id>();
        // 결제정보가 변경된 Mandate만 필터링
        for (sescore__Mandate__c newMandate : listNew) {
            sescore__Mandate__c oldMandate = mapOld.get(newMandate.Id);
            if (oldMandate != null && oldMandate.sescore__Payment_Method__c != newMandate.sescore__Payment_Method__c) {

                setMandateIds.add(newMandate.Id);
                mapNewMandate.put(newMandate.Id, newMandate);
                mapOldMandate.put(newMandate.Id, oldMandate);
            }
        }
        if (!setMandateIds.isEmpty()) {

            // 해당 Mandate에 연결된 Pledge 조회
            List<npe03__Recurring_Donation__c> pledgesToUpdate = new List<npe03__Recurring_Donation__c>();
            for (npe03__Recurring_Donation__c pledge : [
                    SELECT Id, npsp__Status__c, npsp__PaymentMethod__c, sescore__Mandate__c
                    FROM npe03__Recurring_Donation__c
                    WHERE sescore__Mandate__c IN :setMandateIds
            ]) {
                Id mandateId = pledge.sescore__Mandate__c;
                sescore__Mandate__c newMandate = mapNewMandate.get(mandateId);
                if (newMandate == null) continue;

                // 실제 결제 수단이 변경된 경우에만 업데이트
                if (pledge.npsp__PaymentMethod__c != newMandate.sescore__Payment_Method__c) {
                    pledge.npsp__PaymentMethod__c = newMandate.sescore__Payment_Method__c;
                    pledge.npsp__Status__c = 'New';
                    pledgesToUpdate.add(pledge);
                }
            }
            // 결제수단 업데이트
            if (!pledgesToUpdate.isEmpty()) {
                try {
                    update pledgesToUpdate;
                } catch (DmlException e) {
                    System.debug('Pledge 상태 업데이트 실패: ' + e.getLineNumber() + e.getMessage());
                }
            }
        }
    }
}