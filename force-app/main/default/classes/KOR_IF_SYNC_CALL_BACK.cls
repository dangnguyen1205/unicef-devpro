@RestResource(urlMapping='/UNICEF/sync-call-back')
global without sharing class KOR_IF_SYNC_CALL_BACK {

    global class CallbackWrapper {
        public String total;
        public List<CallbackItem> cbaks;
    }

    global class CallbackItem {
        public String day;
        public String call_id;
        public String ani;
        public String cid;
    }
    
    global class CaseDto {
        public Case rec;
        public Contact contactRec;
        public Boolean isNewCampaignMember;
    }

    @HttpPost
    global static void doPost() {
        RestRequest req = RestContext.request;
        String body = req.requestBody.toString();
        CallbackWrapper payload = (CallbackWrapper) JSON.deserialize(body, CallbackWrapper.class);
        syncCases(payload);
        RestContext.response.statusCode = 200; // Set HTTP status code (e.g., Created)
        RestContext.response.addHeader('Content-Type', 'application/json'); // Set Content-Type header
        RestContext.response.responseBody = Blob.valueOf('{"message": "Synchronise successfully!"}'); 
    }

    public static void syncCases(CallbackWrapper payload) {
        if (payload == null || payload.cbaks == null || payload.cbaks.isEmpty()) {
            return;
        }
        
        Set<String> phoneSet = new Set<String>();
        for (CallbackItem cb : payload.cbaks) {
            String phoneNumber = formatPhone(cb.cid);
            if (String.isNotBlank(phoneNumber)) {
                phoneSet.add(phoneNumber);
            }
        }
        
        Map<String, Contact> contactMap = new Map<String, Contact>();
        Map<String, Contact> newContactMap = new Map<String, Contact>();
        List<Case> newCaseList = new List<Case>();
        List<CampaignMember> newCampaignMemberList = new List<CampaignMember>();
        
        for (Contact contactRec : [SELECT Id, MobilePhone, AccountId FROM Contact WHERE MobilePhone IN :phoneSet ORDER BY KOR_Donor_Potential_Donor__c DESC]) {
            contactMap.put(contactRec.MobilePhone, contactRec);
        }
        
        List<Campaign> cams = [SELECT Id FROM Campaign WHERE Name = 'Call Back'];
        Id DonorRecordTypeId = Schema.SObjectType.Contact.getRecordTypeInfosByDeveloperName().get('KOR_Donor').getRecordTypeId();
        List<Group> groups = [SELECT Id FROM Group where DeveloperName = 'KOR_Call_Back'];
        
        Set<String> existCampaignMemberSet = new Set<String>();
        for (CampaignMember cm : [SELECT Id, ContactId FROM CampaignMember WHERE Campaign.Name = 'Call Back' AND ContactId <> NULL]) {
            existCampaignMemberSet.add(cm.ContactId);
        }
        
        List<CaseDto> caseDtos = new List<CaseDto>();
        
        for (CallbackItem cb : payload.cbaks) {
            String phoneNumber = formatPhone(cb.cid);
            if (String.isNotBlank(phoneNumber)) {
                CaseDto dto = new CaseDto();
                Case c = new Case();
                c.sescore__Type__c = 'Call Back';
                c.KOR_Call_Back_ID__c = cb.call_id;
                c.sescore__Contact_Date_Field__c = parseDate(cb.day);
                c.KOR_Call_Number__c = cb.ani;
                c.KOR_Incoming_Call_Number__c = cb.cid;
                if (!cams.isEmpty()) {
                    c.sescore__Campaign__c = cams[0].Id;
                }
                c.Subject = Datetime.now().format('yyyyMMdd') + ' - Call Back 요청';
                c.Status = 'New';
                c.Priority = 'High';
                c.KOR_Consultation_Details__c = 'Call Back 요청';
                if (!groups.isEmpty()) {
                    c.OwnerId = groups[0].Id;
                }
                
                dto.rec = c;
                dto.isNewCampaignMember = false;
                
                if (contactMap.containsKey(phoneNumber)) {
                    dto.contactRec = contactMap.get(phoneNumber);
                    if (!existCampaignMemberSet.contains(contactMap.get(phoneNumber).Id) && !cams.isEmpty()) {
                        dto.isNewCampaignMember = true;
                        existCampaignMemberSet.add(contactMap.get(phoneNumber).Id);
                    }
                } else {
                    
                    Contact contactRec = null;
                    if (newContactMap.containsKey(phoneNumber)) {
                        contactRec = newContactMap.get(phoneNumber);
                    } else {
                        dto.isNewCampaignMember = true;
                        contactRec = new Contact();
                        contactRec.RecordTypeId = DonorRecordTypeId;
                        contactRec.LastName = 'Call Back- Potential Donor';
                        contactRec.MobilePhone = phoneNumber;
                        contactRec.KOR_Donor_Type__c = 'IN'; 
                        contactRec.KOR_Complaint_Grade__c = 'Level 1';
                        newContactMap.put(phoneNumber, contactRec);
                    }
                    dto.contactRec = contactRec;
                }
                
                caseDtos.add(dto);
            }
        }
        
        if (!newContactMap.values().isEmpty()) {
            insert newContactMap.values();
        }
        
        for (CaseDto dto : caseDtos) {
            dto.rec.ContactId = dto.contactRec.Id;
            dto.rec.AccountId = dto.contactRec.AccountId;
            newCaseList.add(dto.rec);

            if (dto.isNewCampaignMember && !cams.isEmpty()) {
                CampaignMember cm = new CampaignMember();
                cm.CampaignId = cams[0].Id;
                cm.ContactId = dto.contactRec.Id;
                newCampaignMemberList.add(cm);
            }
        }


        if (!newCaseList.isEmpty()) {
            upsert newCaseList KOR_Call_Back_ID__c;
        }

        if (!newCampaignMemberList.isEmpty()) {
            insert newCampaignMemberList;
        }
        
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
        return null;
    }

    private static Date parseDate(String yyyymmdd) {
        if (String.isBlank(yyyymmdd) || yyyymmdd.length() != 8) return null;
        try {
            return Date.newInstance(
                Integer.valueOf(yyyymmdd.substring(0, 4)),
                Integer.valueOf(yyyymmdd.substring(4, 6)),
                Integer.valueOf(yyyymmdd.substring(6, 8))
            );
        } catch (Exception ex) {
            return null;
        }
    }
}