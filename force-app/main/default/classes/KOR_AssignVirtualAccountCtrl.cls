/**
 * @description : controler for lwc.kor_assignVirtualAccount
 * @author      : thanhdang.nguyen@daeunextier.com
 * @date        : Sep-03-2025
 * @modLogs:
    ver     date            author                              modification
    1.0     Sep-03-2025     thanhdang.nguyen@daeunextier.com    created
 */
public with sharing class KOR_AssignVirtualAccountCtrl {

    @AuraEnabled
    public static Boolean assignVirtualAccount(Id contactId, String bankCode) {
        try {
            List<KOR_Virtual_Account__c> virtualAccounts = [SELECT Id
                                                                ,KOR_Virtual_Account_Number__c
                                                                ,Name
                                                                ,KOR_Bank_Code__c
                                                                ,KOR_Transaction_Number__c
                                                            FROM KOR_Virtual_Account__c
                                                            WHERE KOR_Bank_Code__c = :bankCode
                                                                AND KOR_Type__c = 'Fixed'
                                                                AND KOR_Contact__c = null
                                                            LIMIT 1];

            if (virtualAccounts.isEmpty()) {
                return false;
            }

            virtualAccounts[0].KOR_Contact__c   = contactId;
            virtualAccounts[0].KOR_Use_Date__c  = Date.today();
            virtualAccounts[0].KOR_Use_Pers__c  = UserInfo.getUserId();
            virtualAccounts[0].KOR_Use_YN__c    = true;
            update virtualAccounts[0];

            // update contact after account assigning
            Contact contact = [SELECT Id FROM Contact WHERE Id = :contactId LIMIT 1];
            contact.KOR_Last_Virtual_Account_Number__c = virtualAccounts[0].Id;
            update contact;

            return true;
        } catch (Exception e) {
            throw new KOR_AssignVirtualAccountCtrlException(e.getMessage(), e);
        }
    }

    /**
     * custom exception
     */
    public class KOR_AssignVirtualAccountCtrlException extends Exception {}
}