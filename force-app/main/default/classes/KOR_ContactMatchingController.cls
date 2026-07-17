/**
 * @description : Controller for Match Contact Button
 * @author : Tony
 * @date : 2025-06-05
 * @see : 
 */
public class KOR_ContactMatchingController {
    
    
    /** 
	 * @description Link Case to contact
     * @see
     * @param Id Id of Case
     * @param Id Id of Contact
	 * @return None
	 */
    @AuraEnabled
    public static Map<String, String> getFieldsLabel() {
        
        Map<String, String> fieldLabels = new Map<String, String>();
        
        // Top-level Contact fields
        Schema.DescribeSObjectResult contactDesc = Schema.SObjectType.Contact;
        Map<String, Schema.SObjectField> contactFields = contactDesc.fields.getMap();
        
        fieldLabels.put('Id', contactFields.get('Id').getDescribe().getLabel());
        fieldLabels.put('Name', contactFields.get('Name').getDescribe().getLabel());
        fieldLabels.put('MobilePhone', contactFields.get('MobilePhone').getDescribe().getLabel());
        fieldLabels.put('Email', contactFields.get('Email').getDescribe().getLabel());
        fieldLabels.put('AccountId', contactFields.get('AccountId').getDescribe().getLabel());
        fieldLabels.put('KOR_Donor_Potential_Donor__c', contactFields.get('KOR_Donor_Potential_Donor__c').getDescribe().getLabel());
        fieldLabels.put('KOR_Complaint_Grade__c', contactFields.get('KOR_Complaint_Grade__c').getDescribe().getLabel());
        fieldLabels.put('sescore__Gender__c', contactFields.get('sescore__Gender__c').getDescribe().getLabel());
        fieldLabels.put('sescore__Age__c', contactFields.get('sescore__Age__c').getDescribe().getLabel());
		return fieldLabels;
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
            updatedCase.ContactId = contactId;
            updatedCase.AccountId = contacts[0].AccountId;
            update updatedCase;
        }
    }
    
    
    /** 
	 * @description Search Contact Information
     * @see
     * @param String search information
     * @param Integer pageSize
     * @param Integer pageNumber
	 * @return contacts search result
	 */
	@AuraEnabled
    public static Map<String, Object> doSearch(String searchText, Integer pageSize, Integer pageNumber) {
		String searchKey = '%' + searchText + '%';
        Integer offsetValue = (pageNumber - 1) * pageSize;
        List<Contact> contacts = [
            SELECT Id, Name, MobilePhone, Email,
            Account.Name,
            AccountId,
            KOR_Donor_Potential_Donor__c,
            KOR_Complaint_Grade__c,
            sescore__Gender__c,
            sescore__Age__c
            FROM Contact
            WHERE Name LIKE :searchKey OR MobilePhone LIKE :searchKey OR Email LIKE :searchKey 
            LIMIT :pageSize
            OFFSET :offsetValue
        ];
        
        System.debug(contacts);

        Integer totalRecords = [
                SELECT COUNT()
                FROM Contact
                WHERE Name LIKE :searchKey OR MobilePhone LIKE :searchKey OR Email LIKE :searchKey 
        ];

        Map<String, Object> result = new Map<String, Object>();
        result.put('records', contacts);
        result.put('total', totalRecords);

        return result;
    }
}