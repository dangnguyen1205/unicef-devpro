// 주석 헤더
public without sharing class KOR_RD_PledgeCancelController {
    // 정기후원 중단 처리 (예외처리할 케이스 생각 필요)
    @AuraEnabled
    public static void doCancelPledge(List<Id> listTargetIds, Map<String, Object> paramMap){
        system.debug('listTargetIds? : ' + listTargetIds);
        system.debug('paramMap? : ' + paramMap);

        // 중단 대상 정기후원 조회
        List<npe03__Recurring_Donation__c> listCancelPledge = getRecurringDonations(listTargetIds);
        system.debug('listCancelPledge? : ' + !listCancelPledge.isEmpty());

        // 중단 대상 정기후원이 존재할 경우 
        if(!listCancelPledge.isEmpty()) {
            system.debug('debug test 1');
            // 중단 관련 정기후원 필드 업데이트
            doCancelUpdatePledge(listCancelPledge, paramMap);
            system.debug('debug test 2');
            // 해당 약정의 결제수단이 은행계좌였을 경우, 동일 은행계좌의 유효 약정이 존재하지 않으면 EB11(해지데이터) 전송한다. 
            List<Id> listMandateId = new List<Id>();
            for(npe03__Recurring_Donation__c objRD : listCancelPledge) {
                // 은행계좌 결제수단일 경우에만 대상 선정
                if(objRD.npsp__PaymentMethod__c == 'Bank Transfer') {
                    listMandateId.add(objRD.sescore__Mandate__c);
                }
            }
            // 동일 결제수단에 대하여 유효한 정기약정 조회
            List<npe03__Recurring_Donation__c> listSameMandateRD = getRecurringDonations(listMandateId);
            // 동일 은행계좌 결제수단으로 유효 정기후원이 없을 경우 
            if(listSameMandateRD.isEmpty()) {
                //해지 데이터 전송한다.
                doSendEB11(listMandateId);
            }
        }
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
    
    // 중단 대상 정기후원 조회
    @AuraEnabled
    public static List<npe03__Recurring_Donation__c> getRecurringDonations(List<Id> listTargetIds) {
        system.debug('getRecurringDonations access');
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
                 , KOR_Cancel_Due_Date__c
            FROM   npe03__Recurring_Donation__c
            WHERE  npsp__Status__c NOT IN ('Cancelled', 'Rejected') 
            AND    (Id IN :listTargetIds OR npe03__Contact__c IN :listTargetIds OR sescore__Mandate__c IN :listTargetIds)
        ];
        for(npe03__Recurring_Donation__c rd : recurringDonations){
            system.debug('rd : ' + rd);   
        }
        return recurringDonations;
    }

    // 정기후원 중단 관련 필드 업데이트
    public static void doCancelUpdatePledge(List<npe03__Recurring_Donation__c> recurringDonations, Map<String, Object> paramMap)  {
        system.debug('doCancelUpdatePledge access');
        Date endDate = Date.valueOf(((String) paramMap.get('endDate')).substring(0,10));
        String cancelReason  = (String) paramMap.get('cancelReason'); 
        String cancelChannel = (String) paramMap.get('cancelChannel'); 
        String cancelIssue   = (String) paramMap.get('cancelIssue');  
 
        system.debug('today   : ' + System.today());
        system.debug('endDate : ' + endDate);

        for(npe03__Recurring_Donation__c objRD : recurringDonations){
            system.debug('loop access');
            // 후원 종료일이 후원종료 요청 당일과 같을 경우, 즉시 후원 종료 처리한다.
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
        }
        update recurringDonations;
    }

    // 해당 스프린트에 개발
    public static void doSendEB11(List<Id> targetMandates){
        // 해지 데이터 전송
        // 필요 Mandate Field 조건?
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