/********************************************************************************************
* @description Controller class used to support a Lightning Component that retrieves and assigns
*              Case records to agents in a campaign. It provides functionality for querying,
*              filtering, sorting, and assigning Cases.
* @author Tony
* @date [dd/MM/yyyy]
* VERSION   AUTHOR        DATE           DESCRIPTION
*   1.0     [Tony]   [07/10/2025]   Initial version
********************************************************************************************/
public without sharing class KOR_AssignObToAgentController {

    private static String queryString = '';

    /**
     * @description Retrieves a list of Case records based on filter criteria, pagination, and sorting.
     * @param fieldApiNames List of Case field API names to include in the query.
     * @param attemptCount Filter for the number of call attempts.
     * @param ownerId Filter by Case OwnerId.
     * @param campaignId Filter by associated Campaign Id.
     * @param searchText Free-text search across CaseNumber and Contact Name.
     * @param sortBy Field to sort by.
     * @param sortDirection Sorting direction (ASC or DESC).
     * @param offsetSize Offset for pagination.
     * @param limitSize Number of records to return.
     * @return A list of Case records matching the filter and sort criteria.
     */
    @AuraEnabled
    public static Map<String, Object> getCaseData(List<String> fieldApiNames, String attemptCount,
                                        String ownerId, String campaignId, String searchText,
                                        String selectedGroup, String contactStatus, String contactResult,
                                        Date startDate, Date endDate,
                                        String sortBy, String sortDirection, Integer offsetSize, Integer limitSize, String cursorString) {

        Map<String, Schema.SObjectField> fieldMap = Schema.SObjectType.Case.fields.getMap();

        Set<String> selectFields = new Set<String>{ 'Id' };
        Map<String, String> referenceFieldToRelationship = new Map<String, String>();

        for (String apiName : fieldApiNames) {
            if (!fieldMap.containsKey(apiName)) continue;

            Schema.DescribeFieldResult descp = fieldMap.get(apiName).getDescribe();
            if (descp.getType() == Schema.DisplayType.PICKLIST) {
                selectFields.add('toLabel(' + apiName + ')');
            } else {
                selectFields.add(apiName);
            }

            if (descp.getType() == Schema.DisplayType.REFERENCE) {
                List<Schema.SObjectType> refs = descp.getReferenceTo();
                if (!refs.isEmpty()) {
                    String relName = descp.getRelationshipName();
                    if (String.isNotBlank(relName)) {
                        referenceFieldToRelationship.put(apiName, relName);
                        selectFields.add(relName + '.Name');
                    }
                }
            }
        }

        String query = 'SELECT ' + String.join(new List<String>(selectFields), ', ') + ' FROM Case WHERE sescore__Campaign__c = :campaignId ';


        if (String.isNotBlank(ownerId)) {
            query += ' AND OwnerId = :ownerId ';
        }

        String koreaSelectedGroup = null;
        if (String.isNotBlank(selectedGroup)) {

            if (selectedGroup == 'Group 1') {
                koreaSelectedGroup = '1그룹';
            } else if (selectedGroup == 'Group 2') {
                koreaSelectedGroup = '2그룹';
            } else if (selectedGroup == 'Group 3') {
                koreaSelectedGroup = '3그룹';
            }

            query += ' AND (KOR_TM_Group__c = :selectedGroup OR KOR_TM_Group__c = :koreaSelectedGroup) ';
        }


        if (String.isNotBlank(attemptCount)) {
            query += ' AND KOR_Attempt_Count__c = :attemptCount ';
        }

        if (String.isNotBlank(contactStatus)) {
            query += ' AND KOR_Contact_Status__c = :contactStatus ';
        }

        if (String.isNotBlank(contactResult)) {
            query += ' AND KOR_Contact_Result__c = :contactResult ';
        }

        if (startDate != null) {
            query += ' AND sescore__Contact_Date_Field__c >= :startDate ';
        }

        if (endDate != null) {
            query += ' AND sescore__Contact_Date_Field__c <= :endDate ';
        }

        String searchValue = '';
        if (String.isNotBlank(searchText)) {
             searchValue = '%' + String.escapeSingleQuotes(searchText) + '%';
             query += ' AND (CaseNumber LIKE :searchValue OR Contact.Name LIKE :searchValue) ';
        }


        if (!String.isBlank(sortBy)) {
            query += ' ORDER BY ' + sortBy + ' ' + sortDirection;
        }
        // query += ' LIMIT :limitSize OFFSET :offsetSize';
        // return new Map<String, Object> {
        //     'totalRecords'      => 59,
        //     'records'           => Database.query(query)
        // };

        Database.Cursor cursor = cursorString != null
                                ? (Database.Cursor)JSON.deserializeStrict(cursorString, Database.Cursor.Class)
                                : Database.getCursor(query);
        return loadMoreRecords(offsetSize, limitSize, cursor);
    }

    @AuraEnabled(cacheable=false)
    public static Map<String, Object> loadMoreRecords(Integer offset, Integer batchSize, Database.Cursor cursor) {
        try {
            Integer totalRecords = cursor.getNumRecords();
            Integer remainRecords = totalRecords - offset;
            Integer numOfRecordsToObtain = remainRecords > batchSize ? batchSize : remainRecords;

            List<Case> records = cursor.fetch(offset, numOfRecordsToObtain);

            return new Map<String, Object> {
                'totalRecords'      => totalRecords,
                'records'           => records,
                'cursorString'      => JSON.serialize(cursor)
            };
        } catch (Exception e) {
            System.debug(e.getMessage());
            System.debug(e.getStackTraceString());
            throw new AuraHandledException('Error loading records: ' + e.getMessage());
        }
    }

    /**
     * @description Retrieves metadata for a predefined list of Case fields, including label, name, and type.
     * @return A list of FieldInfo objects describing the fields.
     */
    private static List<FieldInfo> getCaseFields() {

        Set<String> caseFields = new Set<String>{
            'casenumber',
            'contactid',
            'kor_fm_age__c',
            'contactphone',
            'status',
            'kor_contact_status__c',
            'priority',
            'sescore__source_channel__c',
            'sescore__type__c',
            'ownerid',
            'kor_reason_for_refusal__c',
            'kor_contact_result__c',
            'kor_reason_for_suspension__c',
            'kor_attempt_count__c',
            'kor_resolved_yn__c',
            'kor_call_recipient__c',
            'kor_change_of_donation_info__c',
            'sescore__case_interaction_satisfaction__c',
            'kor_fm_pledge_amount__c',
            'subject',
            'accountid',
            'sescore__campaign__c',
            'createddate',
            'closeddate',
            'kor_complete_date__c'
        };

        Map<String, Schema.SObjectField> fieldMap = Schema.SObjectType.Case.fields.getMap();
        List<FieldInfo> fieldList = new List<FieldInfo>();
        for (String fieldName : caseFields) {
            Schema.DescribeFieldResult fieldDesc = fieldMap.get(fieldName).getDescribe();
            FieldInfo fieldInfo = new FieldInfo(
                fieldDesc.getLabel(),
                fieldDesc.getName(),
                String.valueOf(fieldDesc.getType())
            );

            if (fieldDesc.getType() == Schema.DisplayType.REFERENCE) {
                fieldInfo.relName = fieldDesc.getRelationshipName();
            }

            if (fieldName == 'casenumber') {
                fieldInfo.type = 'REFERENCE';
            }

            fieldList.add(fieldInfo);

        }

        return fieldList;
    }

    /**
     * @description Initializes data for the Lightning Component, including field metadata and user options.
     * @param campaignId The Id of the campaign used to filter relevant Cases and users.
     * @return A Wrapper object containing field info and picklist options for users and current owners.
     */
    @AuraEnabled
    public static Wrapper doInit(String campaignId) {
        Wrapper w = new Wrapper();

        Campaign c = [SELECT Id, Name FROM Campaign WHERE Id = :campaignId];

        w.isCallBack = c.Name == 'Call Back';
        w.fieldInfos = getCaseFields();
        w.userOptions = new List<SelectOption>();
        for (User u : [SELECT Id, Name, IsActive FROM User WHERE KOR_Case_Team__c = 'TM Outbound']) {
            w.userOptions.add(new SelectOption(u.Id, u.Name));
        }

        w.currentUserOptions = new List<SelectOption>();

        w.currentUserOptions.add(new SelectOption('', '--'));

        Set<Id> ownerIds = new Set<Id>();
        for (AggregateResult ar : [SELECT OwnerId FROM Case WHERE sescore__Campaign__c = :campaignId GROUP BY OwnerId]) {
            ownerIds.add((Id)ar.get('OwnerId'));
        }

        // Query the User/Queue names
        List<SelectOption> options = new List<SelectOption>();
        for (User u : [
            SELECT Id, Name FROM User
            WHERE Id IN :ownerIds
        ]) {
            w.currentUserOptions.add(new SelectOption(u.Id, u.Name));
        }

        // Check for Queues if applicable
        for (Group g : [
            SELECT Id, Name FROM Group
            WHERE Id IN :ownerIds AND Type = 'Queue'
        ]) {
            w.currentUserOptions.add(new SelectOption(g.Id, g.Name));
        }

        // Attempt Count
        Schema.DescribeFieldResult attemptDesc = Case.KOR_Attempt_Count__c.getDescribe();
        w.attemptCountLabel = attemptDesc.getLabel();
        w.attemptCountOptions = new List<SelectOption>();
        for (Schema.PicklistEntry ple : attemptDesc.getPicklistValues()) {
            w.attemptCountOptions.add(new SelectOption(ple.getValue(), ple.getLabel()));
        }

        // Contact Status
        Schema.DescribeFieldResult statusDesc = Case.KOR_Contact_Status__c.getDescribe();
        w.contactStatusLabel = statusDesc.getLabel();
        w.contactStatusOptions = new List<SelectOption>();
        for (Schema.PicklistEntry ple : statusDesc.getPicklistValues()) {
            w.contactStatusOptions.add(new SelectOption(ple.getValue(), ple.getLabel()));
        }

        // Contact Status
        Schema.DescribeFieldResult resultDesc = Case.KOR_Contact_Result__c.getDescribe();
        w.contactResultLabel = resultDesc.getLabel();
        w.contactResultOptions = new List<SelectOption>();
        for (Schema.PicklistEntry ple : resultDesc.getPicklistValues()) {
            w.contactResultOptions.add(new SelectOption(ple.getValue(), ple.getLabel()));
        }

        String contactDateLabel = System.Label.KOR_LBL_CONTACT_DATE;
        w.completedDateLabel = contactDateLabel;

        return w;
    }

    /**
     * @description Reassigns Case records to new owners based on the input list of assignments.
     * @param assignments A list of AssignmentWrapper records mapping Case Ids to Agent Ids.
     */
    @AuraEnabled
    public static void assignCasesToAgents(List<AssignmentWrapper> assignments) {
        Map<Id, Id> caseToOwnerMap = new Map<Id, Id>();

        Map<Id, String> userToDepartmentMap = new Map<Id, String>();

        for (AssignmentWrapper assign : assignments) {
            caseToOwnerMap.put(assign.caseId, assign.agentId);
        }

        for (User u : [SELECT Id, Department FROM User WHERE Id IN :caseToOwnerMap.values()]) {
            userToDepartmentMap.put(u.Id, u.Department);
        }

        List<Case> casesToUpdate = new List<Case>();
        for (Id caseId : caseToOwnerMap.keySet()) {
            casesToUpdate.add(new Case(
                Id = caseId,
                OwnerId = caseToOwnerMap.get(caseId),
                KOR_Owner_Department__c = userToDepartmentMap.get(caseToOwnerMap.get(caseId))
            ));
        }

        update casesToUpdate;
    }


    /**
     * @description Data structure used to associate a Case with an Agent for assignment purposes.
     */
    public class AssignmentWrapper {
        @AuraEnabled public Id caseId  {get;set;}
        @AuraEnabled public Id agentId  {get;set;}
    }

    /**
     * @description Wrapper class for returning initial component data including field metadata
     *              and user picklist values.
     */
    public class Wrapper {
        @AuraEnabled public Boolean isCallBack {get;set;}
        @AuraEnabled public List<FieldInfo> fieldInfos {get;set;}
        @AuraEnabled public List<SelectOption> userOptions {get;set;}
        @AuraEnabled public List<SelectOption> currentUserOptions {get;set;}
        @AuraEnabled public List<SelectOption> attemptCountOptions {get;set;}
        @AuraEnabled public List<SelectOption> contactStatusOptions {get;set;}
        @AuraEnabled public List<SelectOption> contactResultOptions {get;set;}
        @AuraEnabled public String attemptCountLabel {get;set;}
        @AuraEnabled public String contactStatusLabel {get;set;}
        @AuraEnabled public String contactResultLabel {get;set;}
        @AuraEnabled public String completedDateLabel {get;set;}
        @AuraEnabled public Integer totalRecords {get;set;}

    }

    /**
     * @description Lightweight picklist option with label/value pairs for use in Lightning Components.
     */
    public class SelectOption {
        @AuraEnabled public Object label {get;set;}
        @AuraEnabled public Object value {get;set;}

        public SelectOption(Object value, Object label) {
            this.value = value;
            this.label = label;
        }

        public SelectOption() {}
    }

    /**
     * @description Wrapper class used for passing Case data in a map format.
     */
    public class CaseWrapper {
        @AuraEnabled public Map<String, Object> recordData;
    }



    /**
     * @description Metadata class representing the structure and type of a Case field.
     */
    public class FieldInfo {
        @AuraEnabled public String label;
        @AuraEnabled public String value;
        @AuraEnabled public String type;
        @AuraEnabled public String relName;

        public FieldInfo(String label, String value, String type) {
            this.label = label;
            this.value = value;
            this.type = type;
        }
    }

}