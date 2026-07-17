/**
 * @description : Controller for SoftPhone Component
 * @author : Tony
 * @date : 2025-06-05
 * @see : 
 */
public with sharing class KOR_SoftphoneController {
    
    /** 
	 * @description get contacts by Phone Number
     * @see
     * @param String Phone Number
	 * @return Map<String, Object> Case and Contacts information
	 */
    @AuraEnabled
    public static Map<String, Object> getContact(String sPhoneNo){
        Map<String, Object> resultMap = new Map<String, Object>();
        List<Contact> listCont = new List<Contact>();
        if(String.isNotBlank(sPhoneNo)){

            List<String> sPhoneNoList = new List<String>();
            sPhoneNoList.add(sPhoneNo);
            if (sPhoneNo != formatPhone(sPhoneNo)) {
                sPhoneNoList.add(formatPhone(sPhoneNo));
            }

            listCont = [SELECT Id, Name, MobilePhone FROM Contact WHERE MobilePhone IN :sPhoneNoList ORDER BY LastModifiedDate DESC];
        }

        if (listCont.isEmpty()) {
            // Create new Case
            Case newCase = new Case();
            newCase.Status = 'New';
            newCase.sescore__Type__c = 'TM Outbound';
            newCase.sescore__Source_Channel__c = 'Phone';
            newCase.Status = 'New';
            newCase.Subject = 'Outbound - No Contact';
            newCase.KOR_Call_Recipient__c = 'Self';
            insert newCase;
            resultMap.put('objCase', newCase);
        }
        
        resultMap.put('listCont', listCont);
        return resultMap;
    }


    /** 
	 * @description get omni channel status
     * @see  
     * @param None
	 * @return Map<String, String> Omni Channel Status Map
	 */
    @AuraEnabled
    public static Map<String, String> getOmniChannelStatus(){
        Map<String, String> result = new Map<String, String>();

        //for (ServicePresenceStatus obj : [SELECT Id, DeveloperName FROM ServicePresenceStatus]) {
          //  result.put(obj.DeveloperName, obj.Id.toString().substring(0,15));
        //}

        return result;
    }

    /** 
	 * @description create Inbound TM Case
     * @see  
     * @param String Phone Number
	 * @return Map<String, Object> Case and Contacts information
	 */
    @AuraEnabled
    public static Map<String, Object> createIBCase(String sPhoneNo, String callId){
        Map<String, Object> resultMap = new Map<String, Object>();
        List<Contact> listCont = new List<Contact>();
		Case newCase;
        List<Case> listCase = [SELECT Id, ContactId, Contact.Name, Contact.MobilePhone, KOR_Call_ID__c FROM Case WHERE KOR_Call_ID__c = :callId];
        
        List<String> sPhoneNoList = new List<String>();
        sPhoneNoList.add(sPhoneNo);
        if (sPhoneNo != formatPhone(sPhoneNo)) {
            sPhoneNoList.add(formatPhone(sPhoneNo));
        }
        
		if(String.isNotBlank(sPhoneNo)){
        	listCont = [SELECT Id, Name, MobilePhone FROM Contact WHERE MobilePhone IN :sPhoneNoList ORDER BY LastModifiedDate DESC];
        }
        
        if (listCase.isEmpty()) {
            
            // Create new Case
            newCase = new Case();
            newCase.sescore__Type__c = 'TM Inbound';
            newCase.sescore__Source_Channel__c = 'Phone';
            newCase.Status = 'New';
            newCase.Subject = 'TM Inbound - Potential Donor';
            newCase.KOR_Call_Recipient__c = 'Self';
            newCase.KOR_Call_ID__c = callId;
            if(listCont.size() == 1) {
                newCase.Subject = newCase.sescore__Type__c + ' - ' + listCont[0].Name;
                newCase.ContactId = listCont[0].Id;
            } else if (listCont.isEmpty()) {
                // Insert new Contact
                Contact newContact = new Contact();
                newContact.LastName = 'Inbound - Potential Donor';
                newContact.MobilePhone = formatPhone(sPhoneNo);
                newContact.KOR_Donor_Type__c = 'IN';
                newContact.KOR_Complaint_Grade__c = 'Level 1';
                insert newContact;
                newCase.ContactId = newContact.Id;
            }
            
            insert newCase;
            resultMap.put('sCallType', 'Inbound Call');
        } else {
            resultMap.put('sCallType', 'Transfer Call');
            newCase = listCase[0];
            if (String.isNotBlank(newCase.ContactId)) {
                listCont = new List<Contact>{newCase.Contact};
            }
        }
        
        resultMap.put('objCase', newCase);
        resultMap.put('listCont', listCont);

        return resultMap;
    }
    
    /* @description check login information in salesofrce
     * @see  
     * @param String CTI ID
     * @param String CTI Phone Number
	 * @return String login result
	 */
    @AuraEnabled
    public static String checkLoginInfo(String ctiId){
        User userRec = [SELECT Id, Name,  KOR_CTI_ID__c, KOR_CTI_Phone__c FROM User WHERE Id = :UserInfo.getUserId()];
        return (userRec.KOR_CTI_ID__c == ctiId) ? userRec.KOR_CTI_Phone__c : null;
    }

    /* @description create Outbound TM Case
     * @see  
     * @param String Phone Number
	 * @return String caseId
	 */
    @AuraEnabled
    public static String createOBCase(String contactId, String caseId){
        List<Contact> contacts = [SELECT Id, Name, AccountId FROM Contact WHERE Id = :contactId];
        if (contacts.isEmpty()) {
            return null;
        }

        Case newCase = new Case(Id = caseId);
        newCase.sescore__Type__c = 'TM Outbound';
        newCase.sescore__Source_Channel__c = 'Phone';
        newCase.Status = 'New';
        newCase.Subject = 'TM Outbound - ' + contacts.get(0).Name;
        newCase.KOR_Call_Recipient__c = 'Self';
        newCase.ContactId = contactId;
        newCase.AccountId = contacts.get(0).AccountId;

        upsert newCase;

        return newCase.Id;
    }

    /* @description update call start time
     * @see  
     * @param String caseId
	 */
    @AuraEnabled
    public static void updateCallStartTime(String caseId){
        if(String.isBlank(caseId)) {
            return;
        }
        Case newCase = new Case(Id = caseId, KOR_Call_Start_Time__c = Datetime.now());
        update newCase;
    }

    /* @description update call end infor
     * @see  
     * @param String caseId
	 */
    @AuraEnabled
    public static void doEndCall(String caseId, String mandateId, String fileName){

        try {
            if (String.isNotBlank(mandateId)) {
                
                    // JSON body
                String jsonBody = JSON.serialize(new Map<String, String>{
                    'cmd' => 'saveCallRecs',
                    'file' => fileName.replaceAll('.mp3', ''),
                    'type' => 'asp',
                    'famFile' => ''
                });

                HttpResponse res = new KOR_IF_UTIL('IF_CTI_003').webCallout(null, null, jsonBody, null, 10000, true);

                if (res.getStatusCode() == 200) {
                    sescore__Mandate__c rec = new sescore__Mandate__c(Id = mandateId, KOR_File_Saved__c = true);
                    update rec;
                }
            }

            if(String.isNotBlank(caseId)) {
                Case newCase = new Case(Id = caseId, KOR_Call_End_Time__c = Datetime.now());
                update newCase;
            }
        } catch (Exception e) {
            throw new CustomException(e.getMessage());
        }
    }

    /* @description get Donor Id
     * @see  
     * @param String caseId
     * @return String donorId
	 */
    @AuraEnabled
    public static String getDonorId(String caseId){
        if(String.isBlank(caseId)) {
            return null;
        }
        List<Case> listCase = [SELECT Id, ContactId, Contact.sescore__Supporter_Id__c FROM Case WHERE Id = :caseId];
        
        if(listCase.isEmpty()) {
            return null;
        }

        return listCase[0]?.Contact?.sescore__Supporter_Id__c;
    }

    @AuraEnabled
    public static String getRecPathFileName(String callId) {
        if (String.isBlank(callId)) {
            return null;
        }

        Map<String, List<String>> requestParams = new Map<String, List<String>>();
        requestParams.put('format', new List<String>{'json'});
        requestParams.put('cmd', new List<String>{'getCallRecs'});
        requestParams.put('uid', new List<String>{callId});

		
        HttpResponse response = new KOR_IF_UTIL('IF_CTI_002').webCallout(null, requestParams, null, null, 10000, true);
        if (response.getStatusCode() == 200) {

            Map<String, Object> result = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
            if (result != null && result.containsKey('file')) {
                return (String) result.get('file');
            }
        }

        return null;
    }

    /* @description update call Id
     * @see  
     * @param String caseId
     * @param String callId
	 */
    @AuraEnabled
    public static void updateCallId(String caseId, String callId){
        if(String.isBlank(caseId)) {
            return;
        }
        Case newCase = new Case(Id = caseId, KOR_Call_ID__c = callId);
        update newCase;
    }



    /** 
	 * @description format phone number
     * @see  
     * @param String Phone Number
	 * @return String formatted phone number
	 */
    public static String formatPhone(String sPhoneNo) {
        if ((sPhoneNo.length() == 10 || sPhoneNo.length() == 11) && sPhoneNo.startsWith('01')) {
            String prefix = sPhoneNo.substring(0, 3);
            String middle = '';
            String last = sPhoneNo.substring(sPhoneNo.length() - 4);

            if (sPhoneNo.length() == 10) {
                middle = sPhoneNo.substring(3, 6);
            } else {
                middle = sPhoneNo.substring(3, 7);
            }

            return prefix + '-' + middle + '-' + last;
        }
        return sPhoneNo;
    }
	
    
    /** 
	 * @description Link Case to contact
     * @see
     * @param Id Id of Case
     * @param Id Id of Contact
	 * @return None
	 */
    @AuraEnabled
    public static void linkCaseToContact(Id caseId, Id contactId) {
        
        if (String.isBlank(caseId) || String.isBlank(contactId)) {
            throw new CustomException('Both caseId and contactId are required.');
        }

        List<Contact> contacts = [SELECT Id, Name, AccountId FROM Contact WHERE Id =: contactId];

        if (!contacts.isEmpty()) {
            Case updatedCase = new Case(Id = caseId);
            updatedCase.Subject = 'TM Inbound - ' + contacts[0].Name;
            updatedCase.ContactId = contactId;
            updatedCase.AccountId = contacts[0].AccountId;
            update updatedCase;
        }
    }

    /* @description create sub case
     * @see  
     * @param String caseId
     * @param String Phone Number
	 * @return String caseId
	 */
    @AuraEnabled
    public static String createSubCase(String caseId, String phoneNumber){
        
        phoneNumber = phoneNumber.replaceAll('-','');

        Case caseRec = [SELECT Id, KOR_Call_Number__c, ContactPhone,  ParentId, KOR_Incoming_Call_Number__c, sescore__Type__c, sescore__Contact_Date_Field__c FROM Case WHERE Id = :caseId];
        
        if (phoneNumber == caseRec.KOR_Incoming_Call_Number__c 
            || caseRec.ContactPhone == phoneNumber
            || caseRec.ParentId != null
            || caseRec.sescore__Type__c != 'Call Back') {
            return caseId;
        }

        List<Case> childCase = [SELECT Id FROM Case WHERE ParentId = :caseId];

        if (!childCase.isEmpty()) {
            return childCase[0].Id;
        }

        Id DonorRecordTypeId = Schema.SObjectType.Contact.getRecordTypeInfosByDeveloperName().get('KOR_Donor').getRecordTypeId();

        String formattedPhoneNumber = formatPhone(phoneNumber);
        List<Contact> contacts = [SELECT Id, Name, AccountId FROM Contact WHERE MobilePhone = : formattedPhoneNumber];
        Contact contactRec = null;

        Boolean isCreateCampaignMember = false;

        if (contacts.isEmpty()) {
            contactRec = new Contact();
            contactRec.RecordTypeId = DonorRecordTypeId;
            contactRec.LastName = 'Call Back- Potential Donor';
            contactRec.MobilePhone = formattedPhoneNumber;
            contactRec.KOR_Donor_Type__c = 'IN'; 
            contactRec.KOR_Complaint_Grade__c = 'Level 1';
            insert contactRec;
            isCreateCampaignMember = true;
        } else {
            contactRec = contacts[0];
            List<CampaignMember> cms = [SELECT Id, CampaignId, ContactId FROM CampaignMember WHERE ContactId = :contactRec.Id AND Campaign.Name = 'Call Back'];
            if (cms.isEmpty()) {
                isCreateCampaignMember = true;
            }
        }
        List<Campaign> cams = [SELECT Id FROM Campaign WHERE Name = 'Call Back'];

        if (isCreateCampaignMember && !cams.isEmpty()) {
            CampaignMember cm = new CampaignMember();
            cm.CampaignId = cams[0].Id;
            cm.ContactId = contactRec.Id;
            insert cm;
        }

        Case c = new Case();
        c.sescore__Type__c = 'Call Back';
        if (!cams.isEmpty()) {
            c.sescore__Campaign__c = cams[0].Id;
        }
        c.Subject = 'Call Back 요청';
        c.Status = 'New';
        c.Priority = 'High';
        c.KOR_Consultation_Details__c = 'Call back : 하위 상담이력';
        c.ParentId = caseId;
        c.ContactId = contactRec.Id;

        insert c;

        return c.Id;
    }

}