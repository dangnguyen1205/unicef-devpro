public class KOR_EncryptedFieldController {

    @AuraEnabled
    public static List<FieldData> doInit(Id recordId, String reason) {
        
        List<FieldData> fieldDatas = new List<FieldData>();
        
        String objType = recordId.getSObjectType().getDescribe().getName();
        if (objType == 'Contact') {
            Map<String, Schema.SObjectField> contactFields = Schema.SObjectType.Contact.fields.getMap();
            Contact record = [SELECT KOR_Business_Number__c, KOR_ResidentRegistrationNumber_Encrypted__c FROM Contact WHERE Id = :recordId LIMIT 1];
            //fieldDatas.add(new FieldData(contactFields.get('KOR_Business_Number__c').getDescribe().getLabel(), record.KOR_Business_Number__c));
            fieldDatas.add(new FieldData(contactFields.get('KOR_ResidentRegistrationNumber_Encrypted__c').getDescribe().getLabel(), record.KOR_ResidentRegistrationNumber_Encrypted__c));
            
        } else if (objType == 'sescore__Mandate__c') {
            
            Map<String, Schema.SObjectField> mandateFields = Schema.SObjectType.sescore__Mandate__c.fields.getMap();
            sescore__Mandate__c  record = [SELECT KOR_Account_Card_Number__c FROM sescore__Mandate__c WHERE Id = :recordId LIMIT 1];
            fieldDatas.add(new FieldData(mandateFields.get('KOR_Account_Card_Number__c').getDescribe().getLabel(), record.KOR_Account_Card_Number__c));
        }
        
        return fieldDatas;
    }
    
    @AuraEnabled
    public static void doSubmit(Id recordId, String reason) {
        
        
        KOR_Encrypted_Data_Log__c log = new KOR_Encrypted_Data_Log__c();
        log.KOR_Reason__c = reason;
        String objType = recordId.getSObjectType().getDescribe().getName();
        if (objType == 'Contact') {
            log.KOR_Contact__c = recordId;
        } else if (objType == 'sescore__Mandate__c') {
            log.KOR_Mandate__c = recordId;
        }
        
        insert log;
    }
    
    public class FieldData {
        @AuraEnabled
        public String label { get; set; }
        @AuraEnabled
        public String value { get; set; }
        @AuraEnabled
        public String encryptedValue {
            get {
                if (String.isBlank(value)) {
                    return '';
                }
                
                Integer len = value.length();
                if (len <= 4) {
                    // If value has 4 or fewer characters, return as-is
                    return value;
                }
                
                String masked = '';
                for (Integer i = 0; i < len - 4; i++) {
                    masked += '*';
                }
                masked += value.substring(len - 4, len);
                return masked;
            }
            private set; // Prevent external updates
        }
        
        public FieldData() {}
        
        // Constructor
        public FieldData(String label, String value) {
            this.label = label;
            this.value = value;
        }
    }
    
    
}