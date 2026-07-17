public without sharing class KOR_MessageSendModalController {

    
    @AuraEnabled 
    public static List<KOR_Template__c> getTemplateList(String templateType, String mainCategory, String subCategory){
        List<KOR_Template__c> listTemplate = new List<KOR_Template__c>();
        listTemplate = [
                SELECT Id
                     , Name
                     , KOR_Template_Code__c
                     , KOR_Template_Number__c
                FROM  KOR_Template__c
                WHERE KOR_Template_Type__c =: templateType
                AND   KOR_Main_Category__c =: mainCategory
                AND   KOR_Sub_Category__c  =: subCategory
                AND   KOR_Is_Active__c = true
        ];

        return listTemplate;
    }


    @AuraEnabled
    public static Map<String, Object> getTemplateInfo (Id recordId, String templateCode){
        Map<String, Object> result = new Map<String, Object>();

        KOR_Template__c template = getTemplate(templateCode);
        List<KOR_Template_Variable__c> listTemplateVariable = getTemplateVariableList(templateCode);

        List<VariableWrapper> listValueMapper = doMappingTemplateVariable(recordId, listTemplateVariable);

        result.put('template', template);
        result.put('listTemplateVariable', listTemplateVariable);
        result.put('listValueMapper', listValueMapper);

        return result;
    }

    public static List<VariableWrapper> doMappingTemplateVariable(Id recordId, List<KOR_Template_Variable__c> listTemplateVariable) {
        Map<String, String> result = new Map<String, String>();

        String sObjectName = recordId.getSobjectType().getDescribe().getName();

        List<String> listField = new List<String>();

        List<VariableWrapper> listValueMapper = new List<VariableWrapper>();
        VariableWrapper wrapper = new VariableWrapper();

        for(KOR_Template_Variable__c variable : listTemplateVariable) {
            wrapper = new VariableWrapper();
            wrapper.label      = variable.KOR_Variable_Label__c;
            wrapper.api        = variable.KOR_Variable_Api__c;
            wrapper.fieldApi   = variable.KOR_Field_Api__c;
            wrapper.sObjectApi = variable.KOR_SObject_Api__c;
            wrapper.value = '';

            if(String.isNotBlank(variable.KOR_Default_Value__c)) {
                wrapper.value = variable.KOR_Default_Value__c;
            }
            
            listValueMapper.add(wrapper);
            
            if(variable.KOR_SObject_Api__c == sObjectName) {
                listField.add(variable.KOR_Field_Api__c);
            }
        }

        system.debug('listValueMapper : ' + listValueMapper);
        system.debug('listField : ' + listField);

        if(!listValueMapper.isEmpty()) {
            String strQuery = 'SELECT ' + String.join(listField, ', ') + ' FROM ' + sObjectName + ' WHERE Id = :recordId';
            system.debug('strQuery : ' + strQuery);
            system.debug('recordId : ' + recordId);
            SObject targetRecord = null;
            if(!listField.isEmpty()) {
                targetRecord = Database.query(strQuery)[0];
            }

            system.debug('targetRecord : ' + targetRecord);
            for(VariableWrapper val : listValueMapper) {
                if(val.sObjectApi == sObjectName && targetRecord != null && targetRecord.get(val.fieldApi) != null) {
                    val.value = String.valueOf(targetRecord.get(val.fieldApi));
                }
            }
        }
        system.debug('after listValueMapper : ' + listValueMapper);

        return listValueMapper;
    }

    // sendDate - 24시 기준으로 보내져야 하는데 12시 기준으로 전달되는 것 같음 
    // > 해당 사항 확인 후 처리

    @AuraEnabled
    public static void doSendMessage(Id recordId, String templateCode, String templateType, String receiverName, String receiverContact, String messageTitle, String messageBody){
        KOR_Template__c template = getTemplate(templateCode);
        system.debug('templateType : ' + templateType);
        
        KOR_UTIL_SendRequest.doSendMessage(recordId, templateCode, templateType, receiverName, receiverContact, messageTitle, messageBody);
    }

    @AuraEnabled
    public static Map<String, String> getContactInfo (Id recordId) {
        Map<String, String> mapContactInfo = new  Map<String, String>();
        
        String sObjectName = recordId.getSobjectType().getDescribe().getName();
        system.debug('sObjectName : ' + sObjectName);

        switch on sObjectName {
            when 'Contact' {
                Contact target = [SELECT Id, Name, MobilePhone, Email FROM Contact WHERE Id =: recordId][0];
                mapContactInfo.put('contactId',    target.Id);
                mapContactInfo.put('contactName',  target.Name);
                mapContactInfo.put('contactEmail', target.Email);
                mapContactInfo.put('contactMobile',  target.MobilePhone);
            }
            when 'Case' {
                Case target = [SELECT ContactId, Contact.Name, Contact.MobilePhone, Contact.Email FROM Case WHERE Id =: recordId][0];
                mapContactInfo.put('contactId',    target.ContactId);
                mapContactInfo.put('contactName',  target.Contact.Name);
                mapContactInfo.put('contactEmail', target.Contact.Email);
                mapContactInfo.put('contactMobile',  target.Contact.MobilePhone);
            }
            when 'Opportunity' {
                Opportunity target = [SELECT npsp__Primary_Contact__c, npsp__Primary_Contact__r.Name, npsp__Primary_Contact__r.MobilePhone, npsp__Primary_Contact__r.Email FROM Opportunity WHERE Id =: recordId][0];
                mapContactInfo.put('contactId',    target.npsp__Primary_Contact__c);
                mapContactInfo.put('contactName',  target.npsp__Primary_Contact__r.Name);
                mapContactInfo.put('contactEmail', target.npsp__Primary_Contact__r.Email);
                mapContactInfo.put('contactMobile',  target.npsp__Primary_Contact__r.MobilePhone);
            }
            when 'npe03__Recurring_Donation__c' {
                npe03__Recurring_Donation__c target = [SELECT npe03__Contact__c, npe03__Contact__r.Name, npe03__Contact__r.MobilePhone, npe03__Contact__r.Email FROM npe03__Recurring_Donation__c WHERE Id =: recordId][0];
                mapContactInfo.put('contactId',    target.npe03__Contact__c);
                mapContactInfo.put('contactName',  target.npe03__Contact__r.Name);
                mapContactInfo.put('contactMobile',  target.npe03__Contact__r.Email);
                mapContactInfo.put('contactEmail', target.npe03__Contact__r.MobilePhone);
            }
            
            when 'KOR_Temp_Pledge__c' {
                KOR_Temp_Pledge__c target = [SELECT Id, KOR_Contact__c, KOR_Contact__r.Name, KOR_Contact__r.MobilePhone, KOR_Contact__r.Email FROM KOR_Temp_Pledge__c WHERE Id =: recordId][0];
                mapContactInfo.put('contactId',    target.Id);
                mapContactInfo.put('contactName',  target.KOR_Contact__r.Name);
                mapContactInfo.put('contactEmail', target.KOR_Contact__r.Email);
                mapContactInfo.put('contactMobile',  target.KOR_Contact__r.MobilePhone);
            }
        }
        return mapContactInfo;        
    }

    @AuraEnabled
    public static Map<String, Object> getInitData(Id recordId, String templateType){
        Map<String, Object> result = new Map<String, Object>();
        List<KOR_Template__c> listTemplate = new List<KOR_Template__c>();
        // try {
            listTemplate = [
                SELECT Id
                     , Name
                     , KOR_Template_Code__c
                     , KOR_Template_Number__c
                FROM  KOR_Template__c
                WHERE KOR_Template_Type__c =: templateType
                AND   KOR_Is_Active__c = true
            ];
        // } catch (Exception e) {
            // throw new AuraHandledException(e.getMessage());
        // }

        result.put('listTemplate', listTemplate);
        result.put('contactInfo', getContactInfo(recordId));
        return result;
    }
        
    public class VariableWrapper {
        @AuraEnabled public String label      {get;set;}
        @AuraEnabled public String api        {get;set;}
        @AuraEnabled public String fieldApi   {get;set;}
        @AuraEnabled public String sObjectApi {get;set;}
        @AuraEnabled public String value      {get;set;}  
    }


    public static KOR_Template__c getTemplate(String templateCode) {
        system.debug('templateCode : ' + templateCode);
        return [
            SELECT Id
                 , Name
                 , KOR_Template_Type__c
                 , KOR_Template_Code__c
                 , KOR_Template_Content__c
                 , KOR_Template_Number__c
                 , KOR_Message_Type__c
                 , KOR_Button_Name1__c
                 , KOR_Button_Name2__c
                 , KOR_Button_Name3__c
                 , KOR_Button_Name4__c
                 , KOR_Button_Type1__c
                 , KOR_Button_Type2__c
                 , KOR_Button_Type3__c
                 , KOR_Button_Type4__c
                 , KOR_Button_Link_PC1__c
                 , KOR_Button_Link_PC2__c
                 , KOR_Button_Link_PC3__c
                 , KOR_Button_Link_PC4__c
                 , KOR_Button_Link_Mobile1__c
                 , KOR_Button_Link_Mobile2__c
                 , KOR_Button_Link_Mobile3__c
                 , KOR_Button_Link_Mobile4__c
            FROM  KOR_Template__c
            WHERE KOR_Template_Code__c =: templateCode
        ][0];
    }

    
    public static List<KOR_Template_Variable__c> getTemplateVariableList(String templateCode) {
        return [
                SELECT Id
                     , Name
                     , KOR_Variable_Label__c
                     , KOR_Variable_Api__c
                     , KOR_Order__c
                     , KOR_Is_Active__c
                     , KOR_SObject_Api__c
                     , KOR_Field_Api__c
                     , KOR_Is_Lookup__c
                     , KOR_Lookup_SObject__c
                     , KOR_Lookup_Field__c
                     , KOR_Is_Validate_Pass__c
                     , KOR_Default_Value__c
                FROM   KOR_Template_Variable__c 
                WHERE  KOR_Template__r.KOR_Template_Code__c =: templateCode
                ORDER BY KOR_Order__c ASC
        ];
    }
 
}