public class KOR_TestController {
	@AuraEnabled
    public static void doSave(String recordId, String fileName) {
        try {
            sescore__Mandate__c rec = new sescore__Mandate__c(Id = recordId, KOR_Evidence_Path__c = fileName);
            update rec;
        } catch(Exception e) {
            throw new CustomException(e.getMessage());
        }
    }
}