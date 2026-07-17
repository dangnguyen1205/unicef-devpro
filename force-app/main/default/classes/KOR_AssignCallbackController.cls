public class KOR_AssignCallbackController {
	public class ResultDto  {
        @AuraEnabled public Boolean isSuccess {get; set;}
        @AuraEnabled public String message {get; set;}
    }

    @AuraEnabled
    public static ResultDto assignCallBack(Id recordId, String gb){
        try {

            ResultDto resDto = new ResultDto();

            resDto.isSuccess = false;

            Contact rec = [SELECT Id, Mobilephone, 
                           KOR_Assigned_Agent__r.KOR_CTI_ID__c
                           FROM Contact WHERE Id =: recordId];


                
            Map<String, Schema.SObjectField> mandateDescFields = Schema.SObjectType.sescore__Mandate__c.fields.getMap();   
            
            List<String> fieldEmptys = new List<String>();
            if (String.isBlank(rec.MobilePhone)) {
                fieldEmptys.add(mandateDescFields.get('MobilePhone').getDescribe().getLabel());
            }
            
            if (String.isBlank(rec.KOR_Assigned_Agent__c) && (gb == 'D')) {
                fieldEmptys.add(mandateDescFields.get('KOR_Assigned_Agent__c').getDescribe().getLabel());
            }
            
            String assignAgent = null;
            if (gb != 'D') {
                List<User> users = [SELECT Id, KOR_CTI_ID__c FROM User WHERE Id = :UserInfo.getUserId()];
                assignAgent = users[0].KOR_CTI_ID__c;
            }
            
            // JSON body
            String jsonBody = JSON.serialize(new Map<String, String>{
                'gb' => gb,
                    'projCd' => 'UCI',
                    'phone' => rec.Mobilephone?.replaceAll('-', ''),
                    'memo' => '',
                    'userId' => (gb == 'D' ? rec.KOR_Assigned_Agent__r?.KOR_CTI_ID__c : assignAgent)
                    });
            HttpResponse res = new KOR_IF_UTIL('IF_CTI_014').webCallout(null, null, jsonBody, null, 10000, true);
            
            if (res.getStatusCode() == 200) {
                Map<String, Object> resMap = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
                if (resMap.containsKey('code')) {
                    if ((String)resMap.get('code') == 'OK') {
                        resDto.isSuccess = true; 
                        Contact updateRec = new Contact(Id = recordId);
                        updateRec.KOR_Assigned_Agent__c =  (gb == 'D' ? null : UserInfo.getUserId());
                        update updateRec;
                    } 
                }
                
                if (resMap.containsKey('message')) {
                    resDto.message = (String)resMap.get('message');                    
                }
                
                
            }
            
            return resDto;
        } catch (Exception e) {
            throw new CustomException(e.getMessage());
        }
    }
}