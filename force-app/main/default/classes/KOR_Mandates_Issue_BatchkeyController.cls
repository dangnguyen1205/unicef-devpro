/************************************************************************************
 * File Name   		: 
 * Author	  		: sj.Kang
 * Date				: 2025-06-20
 * Tester	  		: 
 * Description 		: 
 * Modification Log
 * ===================================================================================
 * Ver      Date            Author          Modification
 * ===================================================================================
 *  1.0      2025-06-20        sj.Kang            Create
 * **********************************************************************************/
public with sharing class KOR_Mandates_Issue_BatchkeyController {

    @AuraEnabled
    public static sescore__Mandate__c doInit(String recordId) {
        sescore__Mandate__c objMandate = new sescore__Mandate__c();
        objMandate = [
                SELECT Id, Name, sescore__Contact__c, sescore__Contact__r.Name, sescore__Payment_Method__c, sescore__Is_Active__c, KOR_Mandate_Status__c,KOR_Bank_Card_Name__r.Name,
                        KOR_Account_Card_Number__c, KOR_Card_Expiry__c, sescore__Card_Token__c,KOR_Resident_Registration_Number__c,KOR_Bank_Card_Name__c,KOR_Bank_Card_Holder_Name__c
                ,KOR_Bank_Card_Name__r.KOR_Code__c, KOR_Card_Token_Issuance_Result__c, KOR_Card_Token_Fail_Reason__c
                FROM   sescore__Mandate__c
                WHERE  Id =: recordId
        ];

        return objMandate;
    }

    @AuraEnabled
    public static String getBatchKey(String recordId, sescore__Mandate__c objMandates) {

        KOR_PAYM_UTIL.BatchKeyRequestWrapper reqBody = new KOR_PAYM_UTIL.BatchKeyRequestWrapper();
        reqBody.card_no = objMandates.KOR_Account_Card_Number__c;
        String expiryVal = objMandates.KOR_Card_Expiry__c;
        if (!String.isBlank(expiryVal) && expiryVal.length() == 6) {
            reqBody.card_expiry = expiryVal.substring(2);
        } else {
            reqBody.card_expiry = expiryVal;
        }
        reqBody.card_taxno = objMandates.KOR_Resident_Registration_Number__c;
        reqBody.ordr_idxx = 'ISSUEBATCHKEY' + Datetime.now().format('yyyyMMddHHmmssSSS');
        System.debug('reqBody.ordr_idxx > ' + reqBody.ordr_idxx);
        Map<String, String> resultMap = KOR_PAYM_UTIL.doCreateBatchKey(reqBody);
        System.debug('resultMap >' + resultMap);

        if(resultMap.get('isSuccess') == 'true') {
            //order No, Batch Key 인입
            objMandates.sescore__Card_Token__c = resultMap.get('batchKey');
            objMandates.sescore__Is_Active__c = true;
            objMandates.KOR_Mandate_Status__c = 'Enrolled';
            objMandates.sescore__Payment_Gateway__c = 'NHN KCP';
            objMandates.KOR_Card_Token_Issuance_Result__c = '성공';
            objMandates.KOR_Card_Token_Fail_Reason__c = null;
        } else {
            objMandates.KOR_Card_Token_Issuance_Result__c = '실패';
            objMandates.KOR_Card_Token_Fail_Reason__c = resultMap.get('failReason');
        }
        update objMandates;

        return resultMap.get('resultMsg');
    }
}