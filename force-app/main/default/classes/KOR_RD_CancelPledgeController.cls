// 주석 헤더
public without sharing class KOR_RD_CancelPledgeController {
    
    // 정기후원 중단 처리 (예외처리할 케이스 생각 필요)
    @AuraEnabled
    public static void doCancelPledge(List<Id> listTargetIds, Map<String, Object> paramMap){
        try {   
            system.debug('listTargetIds : ' + listTargetIds);
            system.debug('paramMap : ' + paramMap);
            String origin = (String) paramMap.get('origin');

            // 중단 대상 정기후원 조회
            List<npe03__Recurring_Donation__c> listCancelPledge = getRecurringDonations(listTargetIds);
            system.debug('listCancelPledge : ' + listCancelPledge);

            // 중단 대상 정기후원이 존재할 경우 
            if(!listCancelPledge.isEmpty()) {
                // 중단 관련 정기후원 필드 업데이트
                doCancelUpdatePledge(listCancelPledge, paramMap);
                // 해당 약정의 결제수단이 은행계좌였을 경우, 동일 은행계좌의 유효 약정이 존재하지 않으면 EB11(해지데이터) 전송한다. 
                List<Id> listMandateId = new List<Id>();
                for(npe03__Recurring_Donation__c objRD : listCancelPledge) {
                    listMandateId.add(objRD.sescore__Mandate__c);
                }
                // 동일 결제수단에 대하여 유효한 정기약정 조회
                List<npe03__Recurring_Donation__c> listSameMandateRD = getRecurringDonations(listMandateId);
                    system.debug('listMandateId : ' + listMandateId);
                // 동일 은행계좌 결제수단으로 유효 정기후원이 없을 경우 
                if(listSameMandateRD.isEmpty()) {
                    system.debug('listSameMandateRD : ' + listSameMandateRD);
                    // 해당 결제수단을 비활성화 처리한다. 
                    doDeactiveMandate(listMandateId);
                }
            }
            // 해당 후원자에 대해 유효 정기후원이 없을 경우 SMS 수신동의를 해제한다. 
            doInactiveContactSMSConsent(origin, listTargetIds);           
        } catch (Exception e) {
            system.debug('doCancelPledge error\n' + e.getStackTraceString());
            throw new CustomException(e.getMessage());
        }         
    }

    @AuraEnabled
    public static Map<String, String> getSObjectInfo(Id recordId){
        Map<String, String> sObjectInfo = new Map<String, String>{
              'objectApiName' =>  recordId.getSObjectType().getDescribe().getName()
            , 'objectLabel'   =>  recordId.getSObjectType().getDescribe().getLabel()
        };
        return sObjectInfo;
    }
    
    // 중단 대상 정기후원 조회
    @AuraEnabled
    public static List<npe03__Recurring_Donation__c> getRecurringDonations(List<Id> listTargetIds) {
        system.debug('getRecurringDonations listTargetIds : ' + listTargetIds);
        List<npe03__Recurring_Donation__c> recurringDonations = new List<npe03__Recurring_Donation__c>();
        recurringDonations = [
            SELECT Id
                 , npe03__Contact__c      
                 , npsp__EndDate__c        
                 , npsp__ClosedReason__c   
                 , KOR_Cancel_Channel__c   
                 , KOR_Cancel_Issue__c     
                 , npsp__PaymentMethod__c 
                 , sescore__Mandate__c    
                 , npsp__Status__c
            FROM   npe03__Recurring_Donation__c
            WHERE  npsp__Status__c NOT IN ('Cancelled', 'Rejected') 
            AND    (Id IN :listTargetIds OR npe03__Contact__c IN :listTargetIds OR sescore__Mandate__c IN :listTargetIds)
        ];
        return recurringDonations;
    }



    // 해당 결제수단에 대하여 유효 정기후원이 없을 경우 결제수단을 비활성화 처리한다.            
    public static void doDeactiveMandate(List<Id> listMandateId){
        try {

            List<sescore__Mandate__c> listDeactiveMandate = [SELECT Id, sescore__Is_Active__c FROM sescore__Mandate__c WHERE Id in : listMandateId];
            for(sescore__Mandate__c target : listDeactiveMandate) {
                system.debug('target : ' + target.Id);
                target.sescore__Is_Active__c = false;
            }

            if(!listDeactiveMandate.isEmpty()) {
                update listDeactiveMandate;
            }
        } catch (Exception e) {
            
            throw new AuraHandledException(e.getMessage());
        }
    }
    
    // 해당 후원자에 대해 유효 정기후원이 없을 경우 SMS 수신동의를 해제한다. 
    private static void doInactiveContactSMSConsent(String origin, List<Id> listTargetIds) {
        String sObjType = origin;
        List<Id> listContactIds = new List<Id>();
        
        if(!sObjType.equals('Contact')) {
            String targetField = '';

            switch on sObjType {
                when 'sescore__Mandate__c' {
                    targetField = 'sescore__Contact__c';
                }
                when 'npe03__Recurring_Donation__c' {
                    targetField = 'npe03__Contact__c';
                }
            }
            String strQuery = 'SELECT ' + targetField + ' FROM ' + sObjType + ' WHERE Id IN :listTargetIds LIMIT 1';
            system.debug('strQuery : ' + strQuery);

            List<SObject> listTarget = Database.query(strQuery);

            if(!listTarget.isEmpty()) {
                for(SObject target : listTarget) {
                    listContactIds.add((Id) target.get(targetField));
                }
            }
        } 
        else  {
            listContactIds = listTargetIds;
        }

        // SMS 수신 동의를 false로 업데이트 한다.
        if(!listContactIds.isEmpty()) {
            List<npe03__Recurring_Donation__c> listActiveRD = getRecurringDonations(listContactIds);
            List<Contact> listUpdateContact = new List<Contact>();
            system.debug('listActiveRD : ' + listActiveRD);

            if(listActiveRD.isEmpty()) {
                for(Id contactId : listContactIds) {

                    Contact updateContact = new Contact();
                    updateContact.Id = contactId;
                    updateContact.sescore__Line_Consent__c      = false;
                    updateContact.sescore__Phone_Consent__c     = false;
                    updateContact.sescore__Sms_Consent__c       = false;
                    updateContact.sescore__Mail_Consent__c      = false;
                    updateContact.sescore__Email_Consent__c     = false;
                    updateContact.sescore__Instagram_Consent__c = false;
                    updateContact.sescore__Twitter_Consent__c   = false;
                    updateContact.sescore__TikTok_Consent__c    = false;
                    updateContact.sescore__Facebook_Consent__c  = false;
                    updateContact.sescore__LinkedIn_Consent__c  = false;

                    listUpdateContact.add(updateContact);
                }
                if(!listUpdateContact.isEmpty()) {
                    update listUpdateContact;
                }
            }
        }
    }

    // 정기후원 중단 관련 필드 업데이트
    private static void doCancelUpdatePledge(List<npe03__Recurring_Donation__c> recurringDonations, Map<String, Object> paramMap)  {
        Date   endDate = Date.valueOf(((String) paramMap.get('endDate')).substring(0,10));
        String cancelReason  = (String) paramMap.get('cancelReason'); 
        String cancelChannel = (String) paramMap.get('cancelChannel'); 
        String cancelIssue   = (String) paramMap.get('cancelIssue');  

        for(npe03__Recurring_Donation__c objRD : recurringDonations){
            if(endDate == System.today()){
                objRD.npsp__EndDate__c = endDate; //후원 종료일
                objRD.npsp__Status__c = 'Cancelled'; // 약정 상태일
                objRD.npe03__Open_Ended_Status__c = 'Closed';  
            }
            // 후원 종료일이 후원종료 요청 당일보다 미래일 경우, 예약일 처리한다.
            else if(endDate > System.today()){ 
                system.debug('cancel due date access');
                objRD.KOR_Cancel_Due_Date__c = endDate; //후원 종료 '예정일'
            }
            objRD.npsp__ClosedReason__c = cancelReason;  // 중단 사유
            objRD.KOR_Cancel_Channel__c = cancelChannel; // 중단 채널
            objRD.KOR_Cancel_Issue__c   = cancelIssue;   // 중단 이슈

            system.debug('objRD : ' + objRD.Id);
        }
        update recurringDonations;
    }

    // 해당 스프린트에 개발
    public static void doSendEB11(List<Id> targetMandates){
        // 해지 데이터 전송
        // 필요 Mandate Field 조건?
    }


    @InvocableMethod(label='Cancel - End Date Arrived Pledge' description='Cancel Due Date Arrived Pledge.' category='KOR Custom Action')
    public static void doCancelPledge(List<npe03__Recurring_Donation__c> listTarget){
        
        List<Id> listTargetIds = new List<Id>();
        for(npe03__Recurring_Donation__c targetRD : listTarget) {
            listTargetIds.add(targetRD.Id);
        }

        Map<String, Object> paramMap = new Map<String, Object> {
            //   'cancelChannel' => 'STCH56'
            // , 'cancelReason'  => '416.계획중단(계획기간만료)'
            'endDate' => String.valueOf(system.today())
            // , 'cancelIssue'   => null
        };

        doCancelPledge(listTargetIds, paramMap);
    }







    /*
    // // 선택 Pledge에 대하여 후원 중단할 경우 처리
    // @AuraEnabled
    // public static string doCancelPledge(Id recordId, Map<String, Object> paramMap){
    //     // 중단 대상 정기후원 정보 조회 
    //     List<npe03__Recurring_Donation__c> listCancelPledge = getRecurringDonations(recordId);
    //     if(!listCancelPledge.isEmpty()) {
    //         // 중단 관련 필드 업데이트
    //         doCancelUpdatePledge(recordId, listCancelPledge);
    //         // 해당 약정의 결제수단이 은행계좌였을 경우, 동일 은행계좌의 유효 약정이 존재하지 않으면 EB11(해지데이터) 전송한다. 
    //         if(listCancelPledge[0].npsp__PaymentMethod__c == 'Bank Transfer' ) {
    //             List<npe03__Recurring_Donation__c> listSameMandateRD = getRecurringDonations(listCancelPledge[0].sescore__Mandate__c);
    //             if(listSameMandateRD.isEmpty()) {

    //             }
    //         }
    //     }
    // }

    // // 해당 결제수단에 연결된 정기후원에 대하여 후원 중단할 경우 처리
    // @AuraEnabled
    // public static string doCancelPledgeByContact(Id recordId, Map<String, Object> paramMap){
    //     // 중단 대상 정기후원 정보 조회 
    //     List<npe03__Recurring_Donation__c> listCancelPledge = getRecurringDonations(recordId);
    //     // 대상 정기후원이 존재할 경우 
    //     if(!listCancelPledge.isEmpty()) {
    //         // 중단 관련 필드 업데이트
    //         doCancelUpdatePledge(recordId, listCancelPledge);
    //         // 해당 약정의 결제수단이 은행계좌였을 경우, 동일 은행계좌의 유효 약정이 존재하지 않으면 EB11(해지데이터) 전송한다. 
    //         Boolean isSendableEB11 = false;
    //         for(npe03__Recurring_Donation__c objRD : listCancelPledge) {
    //             if(objRD.npsp__PaymentMethod__c == 'Bank Transfer' ) {
    //                 isSendableEB11 = true;
    //                 break;
    //             }
    //         }

    //         if(isSendableEB11) {
    //             List<sescore__Mandate__c> targets = [
    //                 SELECT Id // 기타 해지 요청에 필요한 정보들들
    //                 FROM   sescore__Mandate__c
    //                 WHERE  npsp__Contact__c =: recordId
    //             ];

    //             doSendEB11(targets);
    //         }
            
    //     }
    // }

    // // 해당 후원자의 전체 정기후원을 중단할 경우 처리
    // @AuraEnabled
    // public static string doCancelPledgeByMandate(Id recordId, Map<String, Object> paramMap){
    //     // 중단 대상 정기후원 정보 조회 
    //     List<npe03__Recurring_Donation__c> listCancelPledge = getRecurringDonations(recordId);
    //     if(!listCancelPledge.isEmpty()) {
    //         // 중단 관련 필드 업데이트
    //         doCancelUpdatePledge(recordId, listCancelPledge);
    //         // 해당 약정의 결제수단이 은행계좌였을 경우, 동일 은행계좌의 유효 약정이 존재하지 않으면 EB11(해지데이터) 전송한다. 
    //         if(listCancelPledge[0].npsp__PaymentMethod__c == 'Bank Transfer' ) {
    //             doCheckSendableEB13(listCancelPledge[0]);
    //         }
    //     }
    // }
    */
}