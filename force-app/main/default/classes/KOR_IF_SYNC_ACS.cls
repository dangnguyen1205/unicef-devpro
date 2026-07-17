/********************************************************************************************
* @description REST API endpoint for syncing ACS (Automated Call System) data.
*              Creates/updates ACS List records and updates mandate evidence paths
*              when calls are completed successfully.
* @author Tony
* @date 01/10/2025
* VERSION   AUTHOR   DATE         DESCRIPTION
*   1.0     Tony     01/10/2025   Initial version with ACS sync functionality
********************************************************************************************/
@RestResource(urlMapping='/UNICEF/sync-acs')
global with sharing class KOR_IF_SYNC_ACS {

    /**
     * @description Wrapper for ACS API response containing pagination and data
     */
    global class ACSWrapper {
        public List<ACSItem> data;
        public String pageNo;
        public String pageRow;
        public String totalRows;
        public String totalPage;
        public String code;
        public String message;
    }

    /**
     * @description Individual ACS call record item
     */
    global class ACSItem {
        public String id;
        public String name;
        public String phone;
        public Decimal trySeq;
        public String donorId;
        public String giftId;
        public String agreeYn;
        public String regiAt;
        public String churiDate;
        public String uid;
        public String userId;
        public String rec;
    }

    /**
     * @description POST endpoint to receive and sync ACS data
     *              Accepts JSON body with ACS call records
     *              Response codes:
     *              - 200: Success (with appropriate message)
     *              - 400: Invalid JSON
     */
    @HttpPost
    global static void doPost() {
        RestRequest req = RestContext.request;
        String body = req.requestBody.toString();

        ACSWrapper payload;
        
        // Deserialize and validate JSON
        try {
            payload = (ACSWrapper) JSON.deserialize(body, ACSWrapper.class);
        } catch (Exception ex) {
            RestContext.response.statusCode = 400;
            RestContext.response.responseBody = Blob.valueOf('{"message": "Invalid JSON"}');
            return;
        }

        // Handle empty data
        if (payload == null || payload.data == null || payload.data.isEmpty()) {
            RestContext.response.statusCode = 200;
            RestContext.response.responseBody = Blob.valueOf('{"message": "No records to sync"}');
            return;
        }

        // Sync ACS records
        syncACS(payload);

        // Return success response
        RestContext.response.statusCode = 200;
        RestContext.response.addHeader('Content-Type', 'application/json');
        RestContext.response.responseBody = Blob.valueOf('{"message": "ACS Synchronised successfully!"}');
    }

    /**
     * @description Syncs ACS call records to Salesforce.
     *              Creates/updates KOR_ACS_List__c records via upsert on KOR_ACS_ID__c.
     *              Updates Mandate evidence paths when agreeYn = '완료'.
     * @param payload ACSWrapper containing list of ACS items to sync
     */
    public static void syncACS(ACSWrapper payload) {
        List<KOR_ACS_List__c> upsertList = new List<KOR_ACS_List__c>();
        Map<String, sescore__Mandate__c> mandateUpdates = new Map<String, sescore__Mandate__c>();

        // Collect IDs for lookups
        Set<String> giftIds   = new Set<String>();
        Set<String> donorIds  = new Set<String>();

        for (ACSItem item : payload.data) {
            if (String.isNotBlank(item.giftId))  giftIds.add(item.giftId);
            if (String.isNotBlank(item.donorId)) donorIds.add(item.donorId);
        }

        // Query Mandates by giftId (KOR_Mandate_Id__c)
        Map<String, sescore__Mandate__c> mandateMap = new Map<String, sescore__Mandate__c>();
        for (sescore__Mandate__c m : [
            SELECT Id, KOR_Mandate_Id__c, KOR_Evidence_Path__c, KOR_Bank_Account_Number_Encrypted__c,
            KOR_Bank_Card_Name__r.Name, KOR_Resident_Registration_Number__c
            FROM sescore__Mandate__c 
            WHERE KOR_Mandate_Id__c IN :giftIds
        ]) {
            mandateMap.put(m.KOR_Mandate_Id__c, m);
        }

        // Query Contacts by donorId (Supporter ID)
        Map<String, Id> contactMap = new Map<String, Id>();
        for (Contact c : [
            SELECT Id, sescore__Supporter_Id__c 
            FROM Contact 
            WHERE sescore__Supporter_Id__c IN :donorIds
        ]) {
            contactMap.put(c.sescore__Supporter_Id__c, c.Id);
        }

        // Build ACS List records
        for (ACSItem item : payload.data) {
            if (String.isNotBlank(item.id)) {
                KOR_ACS_List__c rec = new KOR_ACS_List__c();

                // External Id for upsert
                rec.KOR_ACS_Call_ID__c        = item.uid;
                rec.KOR_ACS_ID__c             = item.id;
                
                // Direct fields
                rec.KOR_Donor_Name__c         = item.name;
                rec.KOR_Donor_Phone_Number__c = item.phone;
                rec.KOR_ACS_Attempt_Count__c  = item.trySeq;
                rec.KOR_ACS_Outcome__c        = item.agreeYn;
                rec.KOR_User_Id__c            = item.userId;
                rec.KOR_ACS_File_Name__c      = item.rec;
                rec.KOR_ACS_DonorID__c        = item.donorId;

                // Lookup: Mandate and related fields
                if (String.isNotBlank(item.giftId) && mandateMap.containsKey(item.giftId)) {
                    rec.KOR_ACS_Mandate__c = mandateMap.get(item.giftId).Id;
                    
                    // Update mandate evidence if call completed successfully
                    if (item.agreeYn == '완료' && String.isNotBlank(item.rec) && !mandateUpdates.containsKey(item.giftId)) {
                        sescore__Mandate__c mUpdate = new sescore__Mandate__c(
                            Id = mandateMap.get(item.giftId).Id,
                            KOR_Evidence_Path__c = '/test/' +  item.churiDate.substring(0, 8) + '/' + item.rec,
                            KOR_File_Saved__c = true
                        );
                        mandateUpdates.put(item.giftId, mUpdate);
                    }
                    
                    // Copy mandate fields to ACS record
                    rec.KOR_ACS_Account_Number__c = mandateMap.get(item.giftId).KOR_Bank_Account_Number_Encrypted__c;
                    rec.KOR_ACS_Bank_Name__c = mandateMap.get(item.giftId).KOR_Bank_Card_Name__r.Name;
                    rec.KOR_ACS_Birthdate__c = mandateMap.get(item.giftId).KOR_Resident_Registration_Number__c;
                }

                // Lookup: Contact
                if (String.isNotBlank(item.donorId) && contactMap.containsKey(item.donorId)) {
                    rec.KOR_Contact__c = contactMap.get(item.donorId);
                }

                // Parse and set dates
                if (String.isNotBlank(item.regiAt)) {
                    rec.KOR_ACS_Created_Date__c = parseDateTime(item.regiAt);
                }
                if (String.isNotBlank(item.churiDate)) {
                    rec.KOR_Processed_Date__c = parseDateTime(item.churiDate);
                }

                upsertList.add(rec);
            }
        }

        // Upsert ACS List records
        if (!upsertList.isEmpty()) {
            upsert upsertList KOR_ACS_ID__c;
        }

        // Update mandates with evidence paths
        if (!mandateUpdates.values().isEmpty()) {
            update mandateUpdates.values();
        }
    }
    
    /**
     * @description Parses datetime string in yyyyMMddHHmmss format
     * @param yyyymmddHHmmss Datetime string (14 characters)
     * @return Datetime Parsed datetime or null if invalid
     */
    @TestVisible
    private static Datetime parseDateTime(String yyyymmddHHmmss) {
        try {
            if (String.isBlank(yyyymmddHHmmss) || yyyymmddHHmmss.length() != 14) return null;
            Integer year   = Integer.valueOf(yyyymmddHHmmss.substring(0,4));
            Integer month  = Integer.valueOf(yyyymmddHHmmss.substring(4,6));
            Integer day    = Integer.valueOf(yyyymmddHHmmss.substring(6,8));
            Integer hour   = Integer.valueOf(yyyymmddHHmmss.substring(8,10));
            Integer minute = Integer.valueOf(yyyymmddHHmmss.substring(10,12));
            Integer second = Integer.valueOf(yyyymmddHHmmss.substring(12,14));
            return Datetime.newInstance(year, month, day, hour, minute, second);
        } catch (Exception ex) {
            return null;
        }
    }
}