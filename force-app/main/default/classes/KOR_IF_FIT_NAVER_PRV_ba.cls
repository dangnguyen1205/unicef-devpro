/************************************************************************************
 * File Name   		: 
 * Author	  		: sj.Kang
 * Date				: 2025-08-28
 * Tester	  		: 
 * Description 		: 
 * Modification Log
 * ===================================================================================
 * Ver      Date            Author          Modification
 * ===================================================================================
 *  1.0      2025-08-28        sj.Kang            Create
 * **********************************************************************************/

/* XXX Query Example
SELECT Id,
       npe01__Opportunity__c
FROM   npe01__OppPayment__c
WHERE  npe01__Opportunity__r.CloseDate = TODAY
AND    sescore__Mandate__c != NULL
AND    npe01__Opportunity__c != NULL
AND    sescore__Status__c = 'Awaiting Payment'
AND    npe01__Payment_Method__c = 'Naver Pay'
AND    sescore__Mandate__r.sescore__Payment_Method__c = 'Naver Pay'
AND    sescore__Mandate__r.sescore__Is_Active__c = TRUE
AND    npe01__Opportunity__r.npe03__Recurring_Donation__r.npsp__Status__c = 'Active'
AND    sescore__Mandate__r.KOR_Mandate_Status__c = 'Enrolled'
AND    (npe01__Payment_Amount__c != NULL AND npe01__Payment_Amount__c > 0)
AND    npe01__Opportunity__r.StageName IN ('Closed Lost' , 'Pledged')
AND    sescore__Mandate__r.sescore__Card_Token__c != NULL
AND    npe01__Opportunity__r.npe03__Recurring_Donation__r.KOR_Is_Test__c = TRUE


*
*
*/


global class KOR_IF_FIT_NAVER_PRV_ba implements Database.Batchable<SObject>, Database.AllowsCallouts, Database.Stateful {
        //KOR_Is_Test__c
    //sescore__Card_Token__c = '20250827RE1206469279WFRyR3'
    //GIFT CloseDate 재청구일자에는 재청구
    final String PAYMENT_METHOD = 'Naver Pay';
    final String STATUS_AWAITING = 'Awaiting Payment';
    final String STATUS_FAILED = 'Payment Failed';
    final String FILE_ID = 'NA01';
    final String STAGENAME_LOST = 'Closed Lost';

    Date targetCloseDate;
    Date targetRealDate;
    String targetReRequestYN;
    Datetime targetWorkDate;
    Id strBDMBillingDeposit;

    //에러처리
    Integer iError = 0;

    //paramCloseDate : 원청구일자
    //ParamRealDate : 실청구일자(오늘날짜)
    //paramReRequestYN : 재청구여부
    //paramWorkDate : 작업일자(현재일시) - Master 별 재처리 로직 진행 시 사용
    public KOR_IF_FIT_NAVER_PRV_ba (Date paramCloseDate, Date paramRealDate, Datetime paramWorkDate){
        this.strBDMBillingDeposit = Schema.SObjectType.KOR_Billing_Deposit_Master__c.getRecordTypeInfosByDeveloperName().get('KOR_Billing_Deposit').getRecordTypeId();
        this.targetCloseDate = paramCloseDate;
        this.targetRealDate = paramRealDate;
        //String paramReRequestYN
        //this.targetReRequestYN = paramReRequestYN;
        this.targetWorkDate = paramWorkDate;
    }

    global Database.QueryLocator start(Database.BatchableContext bc) {
        Date targetCloseDate = this.targetCloseDate;
        Date targetRealDate = this.targetRealDate;
        Datetime targetWorkDate = this.targetWorkDate;

        String strQuery ='';
        strQuery =  '   SELECT ';
        strQuery += '        Id,';
        strQuery += '        npe01__Opportunity__c,';
        strQuery += '        KOR_Contact__c,';
        strQuery += '        npe01__Payment_Amount__c,';
        strQuery += '        sescore__Mandate__c,';
        strQuery += '        sescore__Mandate__r.sescore__Card_Token__c';

        strQuery += '    FROM       npe01__OppPayment__c ';
        strQuery += '    WHERE      sescore__Mandate__c != NULL';
        strQuery += '    AND        npe01__Opportunity__c != NULL';
        strQuery += '    AND        sescore__Status__c =\'' + this.STATUS_AWAITING + '\'' ;
        strQuery += '    AND        npe01__Payment_Method__c =\'' + this.PAYMENT_METHOD + '\'';
        strQuery += '    AND        npe01__Opportunity__r.CloseDate =: targetCloseDate';
        strQuery += '    AND        npe01__Opportunity__r.npe03__Recurring_Donation__r.KOR_Is_Test__c = TRUE';
        strQuery += '    AND        npe01__Opportunity__r.npe03__Recurring_Donation__r.npsp__Status__c = \'Active\'';
        strQuery += '    AND        npe01__Opportunity__r.StageName IN (\'Closed Lost\' , \'Pledged\')';
        strQuery += '    AND        sescore__Mandate__r.sescore__Payment_Method__c =\'' + this.PAYMENT_METHOD + '\'';
        strQuery += '    AND        sescore__Mandate__r.sescore__Is_Active__c = TRUE';
        strQuery += '    AND        sescore__Mandate__r.KOR_Mandate_Status__c = \'Enrolled\'';
        strQuery += '    AND        sescore__Mandate__r.sescore__Card_Token__c != NULL';
        strQuery += '    AND        npe01__Payment_Amount__c != NULL AND npe01__Payment_Amount__c > 0';


        /*List<npe01__OppPayment__c> listPayment = new List<npe01__OppPayment__c>();
        listPayment = [
                SELECT Id,
                        npe01__Opportunity__c
                FROM   npe01__OppPayment__c

                WHERE  sescore__Mandate__c != NULL
                AND    npe01__Opportunity__c != NULL
                AND    sescore__Status__c =: this.STATUS_AWAITING
                AND    npe01__Payment_Method__c =: this.PAYMENT_METHOD
                AND    npe01__Opportunity__r.CloseDate =: this.targetCloseDate
                AND    npe01__Opportunity__r.npe03__Recurring_Donation__r.KOR_Is_Test__c = TRUE
                AND    npe01__Opportunity__r.npe03__Recurring_Donation__r.npsp__Status__c = 'Active'
                AND    npe01__Opportunity__r.StageName IN ('Closed Lost' , 'Pledged')
                AND    sescore__Mandate__r.sescore__Payment_Method__c =: this.PAYMENT_METHOD
                AND    sescore__Mandate__r.sescore__Is_Active__c = TRUE
                AND    sescore__Mandate__r.KOR_Mandate_Status__c = 'Enrolled'
                AND    sescore__Mandate__r.sescore__Card_Token__c != NULL
                AND    (npe01__Payment_Amount__c != NULL AND npe01__Payment_Amount__c > 0)
        ];*/
        //return listPayment;
        System.debug('strQuery > ' + strQuery);
        return Database.getQueryLocator(strQuery);
    }

    global void execute(Database.BatchableContext bc, List<npe01__OppPayment__c> listOppPayments) {

        System.debug('listOppPayments.size() > ' + listOppPayments.size());
        this.iError = this.iError + 1;
        Date targetCloseDate = this.targetCloseDate;
        Date targetRealDate = this.targetRealDate;
        Datetime targetWorkDate = this.targetWorkDate;

        Set<Id> setContactIds = new Set<Id>();
        for(npe01__OppPayment__c obj: listOppPayments) {
            setContactIds.add(obj.KOR_Contact__c);
        }

        List<KOR_Billing_Deposit_Master__c> listBDM = new List<KOR_Billing_Deposit_Master__c>();
        listBDM = [
                SELECT Id,
                        Contact__c,
                        Mandate__c
                FROM   KOR_Billing_Deposit_Master__c
                WHERE  Contact__c =: setContactIds
                AND    KOR_Recurring_Payment_File_Name__c =: FILE_ID
                AND    KOR_Recurring_Payment_File_CreatedDate__c =: targetWorkDate
                AND    KOR_Billing_Date__c =: targetRealDate
        ];

        Map<String, KOR_Billing_Deposit_Master__c> mapBDMbyContactKeys = new Map<String, KOR_Billing_Deposit_Master__c>();
        for(KOR_Billing_Deposit_Master__c obj : listBDM) {
            String contactKey = obj.Contact__c + '_' + obj.Mandate__c;
            //Key : contactKey , Value : BDM Row
            mapBDMbyContactKeys.put(contactKey, obj);
        }

        for(npe01__OppPayment__c obj : listOppPayments) {
            String contactKey = obj.KOR_Contact__c + '_' + obj.sescore__Mandate__c;
            KOR_Billing_Deposit_Master__c objBDM = mapBDMbyContactKeys.get(contactKey);
            if (objBDM == null) {
                objBDM = new KOR_Billing_Deposit_Master__c();
                objBDM.RecordTypeId = this.strBDMBillingDeposit;
                objBDM.Contact__c = obj.KOR_Contact__c;
                objBDM.KOR_Status__c = STATUS_AWAITING;
                objBDM.KOR_Recurring_Payment_File_CreatedDate__c = targetWorkDate;
                objBDM.KOR_Recurring_Payment_File_Name__c = FILE_ID;
                objBDM.Payment_Method__c = PAYMENT_METHOD;
                objBDM.KOR_Billing_Date__c = targetRealDate;
                objBDM.KOR_Billing_Amount__c = Decimal.valueOf(KOR_PAYM_UTIL.ifNull(String.valueOf(obj.npe01__Payment_Amount__c), '0'));
                objBDM.KOR_Card_Token__c = obj.sescore__Mandate__r.sescore__Card_Token__c;
                objBDM.Mandate__c = obj.sescore__Mandate__c;
            } else {

            }
        }


    }

    global void finish(Database.BatchableContext bc) {

    }

}