public class KOR_ContactToSoftPhoneController {
	
    @AuraEnabled
    public static void doSave(Contact contactRec) {
        try {
            update contactRec;
        } catch(Exception e) {
            throw new CustomException(e.getMessage());
        }
    }
    
    @AuraEnabled 
    public static Boolean checkIndividual(Id recordId) {
        
        try {
            List<Contact> contactRecs = [SELECT Id, KOR_Donor_Type__c FROM Contact WHERE Id = :recordId];
            if (!contactRecs.isEmpty()) {
                return contactRecs[0].KOR_Donor_Type__c == 'IN';
            }
            return false;
        } catch(Exception e) {
            throw new CustomException(e.getMessage());
        }
    }
    
}