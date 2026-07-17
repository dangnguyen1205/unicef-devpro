/************************************************************************************
 * File Name   		: 
 * Author	  		: sj.Kang
 * Date				: 2025-06-12
 * Tester	  		: 
 * Description 		: 
 * Modification Log
 * ===================================================================================
 * Ver      Date            Author          Modification
 * ===================================================================================
 *  1.0      2025-06-12        sj.Kang            Create
 * **********************************************************************************/
public with sharing class KOR_Mandates_AccountValidationController {

    //커밋 테스트
    @AuraEnabled
    public static sescore__Mandate__c doInit(String recordId) {
        System.debug('doInit Start :' + recordId);
        //계좌 검증 키값
        System.debug('dev test commit 확인');
        sescore__Mandate__c objMandate = new sescore__Mandate__c();
        objMandate = [
                SELECT Id,Name, sescore__Contact__c, sescore__Contact__r.Name,sescore__Payment_Method__c,sescore__Bank_Account_Number__c,sescore__Is_Active__c,KOR_Mandate_Status__c,KOR_Ownership_Type__c,
                        KOR_Bank_Card_Name__r.Name,KOR_Bank_Card_Name__r.KOR_KCPCode__c ,KOR_Bank_Card_Name__r.KOR_Code__c, KOR_Resident_Registration_Number__c,KOR_Bank_Card_Holder_Name__c, KOR_Account_Card_Number__c,KOR_Bank_Card_Name__c,
                        toLabel(KOR_Ownership_Type__c) OwnershipTypeLabel
                FROM   sescore__Mandate__c
                WHERE  Id =: recordId
        ];
        return objMandate;
    }

    @AuraEnabled
    public static String doValidation(sescore__Mandate__c objMandate, String recordId) {
        KOR_PAYM_UTIL.ValidateAccountRequestWrapper reqBody = new KOR_PAYM_UTIL.ValidateAccountRequestWrapper();
        reqBody.mod_depositor = objMandate.KOR_Bank_Card_Holder_Name__c;
        reqBody.mod_bankcode = objMandate.KOR_Bank_Card_Name__r.KOR_KCPCode__c;
        reqBody.mod_account = objMandate.KOR_Account_Card_Number__c;

        Map<String, String> resultMap = KOR_PAYM_UTIL.validationAccount(reqBody);


        if(resultMap.get('isSuccess') == 'true') {
            objMandate.KOR_Is_Auth_Account__c = true;
            objMandate.KOR_Auth_Acc_Fail_Reason__c = null;
        } else {
            objMandate.KOR_Auth_Acc_Fail_Reason__c = resultMap.get('failReason');
            objMandate.sescore__Is_Active__c = false;
        }
        update objMandate;


        return resultMap.get('resultMsg');
    }
}