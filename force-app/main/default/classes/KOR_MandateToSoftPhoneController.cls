public with sharing class KOR_MandateToSoftPhoneController {

    public static final Map<String, String> STATUS_MAP = new Map<String, String>{
            '신청대기' => 'Pending Application',
            '신청중'  => 'Applying',
            '신청실패' => 'Application Failed',
            '신청완료' => 'Application Completed'
    };
        
    @AuraEnabled
    public static sescore__Mandate__c doInit(Id recordId) {
        try {
            return [SELECT Id, sescore__Payment_Method__c FROM sescore__Mandate__c WHERE Id = :recordId LIMIT 1];
        } catch(Exception e) {
            throw new CustomException(e.getMessage());
        }
    }

    @AuraEnabled
    public static void doSave(sescore__Mandate__c mandateRec) {
        try {
            update mandateRec;
        } catch(Exception e) {
            throw new CustomException(e.getMessage());
        }
    }

    public class ResultDto  {
        @AuraEnabled public Boolean isSuccess {get; set;}
        @AuraEnabled public String message {get; set;}
    }

    @AuraEnabled
    public static ResultDto activeInstantPayment(Id recordId){
        try {

            ResultDto resDto = new ResultDto();

            resDto.isSuccess = true;

            sescore__Mandate__c rec = [SELECT Id, KOR_Mandate_Id__c, KOR_Bank_Card_Holder_Name__c, KOR_Holder_Mobile__c, 
                                       KOR_Immediate_CMS_Status__c, KOR_Immediate_CMS_Key__c, KOR_Evidence_Path__c,
                                       KOR_Resident_Registration_Number__c, KOR_Immediate_CMS_Register_Status__c,
                                       KOR_Bank_Card_Name__r.KOR_Code__c, KOR_Account_Card_Number__c
                                       FROM sescore__Mandate__c WHERE Id =: recordId];

            if (rec.KOR_Immediate_CMS_Status__c != 'Application Completed') {
                resDto.isSuccess = false;
                
                Map<String, Schema.SObjectField> mandateDescFields = Schema.SObjectType.sescore__Mandate__c.fields.getMap();   
                
                List<String> fieldEmptys = new List<String>();
                if (String.isBlank(rec.KOR_Mandate_Id__c)) {
                    fieldEmptys.add(mandateDescFields.get('KOR_Mandate_Id__c').getDescribe().getLabel());
                }
                
                if (String.isBlank(rec.KOR_Bank_Card_Holder_Name__c)) {
                    fieldEmptys.add(mandateDescFields.get('KOR_Bank_Card_Holder_Name__c').getDescribe().getLabel());
                }
                
                if (String.isBlank(rec.KOR_Holder_Mobile__c)) {
                    fieldEmptys.add(mandateDescFields.get('KOR_Holder_Mobile__c').getDescribe().getLabel());
                }
                
                if (String.isBlank(rec.KOR_Bank_Card_Name__c)) {
                    fieldEmptys.add(mandateDescFields.get('KOR_Bank_Card_Name__c').getDescribe().getLabel());
                }
                
                if (String.isBlank(rec.KOR_Resident_Registration_Number__c)) {
                    fieldEmptys.add(mandateDescFields.get('KOR_Resident_Registration_Number__c').getDescribe().getLabel());
                }

                if (String.isBlank(rec.KOR_Account_Card_Number__c)) {
                    fieldEmptys.add(mandateDescFields.get('KOR_Account_Card_Number__c').getDescribe().getLabel());
                }
                
                
                if (!fieldEmptys.isEmpty()) {
                    throw new CustomException(System.Label.KOR_MSG_REQUIRED_FIELDS + ' ' + String.join(fieldEmptys, ', '));
                }

                // JSON body
                String jsonBody = JSON.serialize(new Map<String, String>{
                    'memberId' => rec.KOR_Mandate_Id__c,
                    'memberName' => rec.KOR_Bank_Card_Holder_Name__c,
                    'phone' => rec.KOR_Holder_Mobile__c?.replaceAll('-', ''),
                    'paymentKind' => 'REALCMS',
                    'paymentCompany' => rec.KOR_Bank_Card_Name__r.KOR_Code__c, 
                    'paymentNumber' => rec.KOR_Account_Card_Number__c,
                    'payerName' => rec.KOR_Bank_Card_Holder_Name__c,
                    'payerNumber' => rec.KOR_Resident_Registration_Number__c
                });
                HttpResponse res = new KOR_IF_UTIL('IF_CMS_003').webCallout(null, null, jsonBody, null, 10000, true);
                sescore__Mandate__c updateRec = new sescore__Mandate__c(Id = recordId);
                if (res.getStatusCode() == 200) {
                    Map<String, Object> resMap = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
                    if (resMap.containsKey('member')) {
                        Map<String, Object> resData = (Map<String, Object>) resMap.get('member');
                        if (resData.containsKey('status')) {
                            updateRec.KOR_Immediate_CMS_Status__c = STATUS_MAP.get((String)resData.get('status'));
                            if (resData.get('status') == '신청완료') {
                                updateRec.KOR_Immediate_CMS_Consent_DateTime__c = Datetime.now();
                                updateRec.KOR_Immediate_CMS_Member_Id__c = rec.KOR_Mandate_Id__c;
                                updateRec.KOR_Immediate_CMS_Payment_Number__c = rec.KOR_Account_Card_Number__c;
                                resDto.isSuccess = true;
                            }
                            update updateRec;
                        }
                    } else if (resMap.containsKey('error')) {
                        Map<String, Object> resData = (Map<String, Object>) resMap.get('error');
                        if (resData.containsKey('message')) {
                            resDto.message = (String)resData.get('message');
                        }
                    }
                }
            }

            return resDto;
        } catch (Exception e) {
            throw new CustomException(e.getMessage());
        }
    }

    @AuraEnabled
    public static ResultDto registInstantPayment(Id recordId){

        try {

            ResultDto resDto = new ResultDto();

            resDto.isSuccess = true;

            sescore__Mandate__c rec = [SELECT Id, KOR_Mandate_Id__c, KOR_Bank_Card_Holder_Name__c, KOR_Holder_Mobile__c, 
                                       KOR_Immediate_CMS_Status__c, KOR_Immediate_CMS_Key__c, KOR_Evidence_Path__c, 
                                       KOR_Immediate_CMS_Register_Status__c
                                       FROM sescore__Mandate__c WHERE Id =: recordId];

            if (rec.KOR_Immediate_CMS_Status__c == 'Application Completed' &&
                rec.KOR_Immediate_CMS_Register_Status__c != 'Registration') {
                resDto.isSuccess = false;
                    
                Map<String, Schema.SObjectField> mandateDescFields = Schema.SObjectType.sescore__Mandate__c.fields.getMap();   
                
                List<String> fieldEmptys = new List<String>();
                if (String.isBlank(rec.KOR_Mandate_Id__c)) {
                    fieldEmptys.add(mandateDescFields.get('KOR_Mandate_Id__c').getDescribe().getLabel());
                }
                
                if (String.isBlank(rec.KOR_Evidence_Path__c)) {
                    fieldEmptys.add(mandateDescFields.get('KOR_Evidence_Path__c').getDescribe().getLabel());
                }
                
                if (!fieldEmptys.isEmpty()) {
                    throw new CustomException(System.Label.KOR_MSG_REQUIRED_FIELDS + ' ' + String.join(fieldEmptys, ', '));
                }
                // JSON body
                String jsonBody = JSON.serialize(new Map<String, String>{
                    'memberId' => rec.KOR_Mandate_Id__c,
                    'fileName' => rec.KOR_Evidence_Path__c,
                    'filePath' => '/homes/callcenter/automon/test' + rec.KOR_Evidence_Path__c
                });
                HttpResponse res = new KOR_IF_UTIL('IF_CMS_001').webCallout(null, null, jsonBody, null, 10000, true);
                sescore__Mandate__c updateRec = new sescore__Mandate__c(Id = recordId);
                if (res.getStatusCode() == 200) {
                    Map<String, Object> resMap = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
                    if (resMap.containsKey('agreementFile')) {
                        Map<String, Object> resData = (Map<String, Object>) resMap.get('agreementFile');
                        if (resData.containsKey('registerStatus')) {
                            if (resData.get('registerStatus') == '등록') {
                                updateRec.KOR_Immediate_CMS_Evidence_Path__c = '/homes/callcenter/automon/test' + rec.KOR_Evidence_Path__c;
                                updateRec.KOR_Immediate_CMS_Register_Status__c = 'Registration';
                                updateRec.KOR_Immediate_CMS_Key__c = rec.KOR_Mandate_Id__c;
                                resDto.isSuccess = true;
                            } else {
                                updateRec.KOR_Immediate_CMS_Register_Status__c = 'Failed';
                            }
                            update updateRec;
                        }
                    } else if (resMap.containsKey('error')) {
                        Map<String, Object> resData = (Map<String, Object>) resMap.get('error');
                        if (resData.containsKey('message')) {
                            resDto.message = (String)resData.get('message');
                        }
                    }
                }
            }

            return resDto;

        } catch (Exception e) {
            throw new CustomException(e.getMessage());
        }
    }

    


}