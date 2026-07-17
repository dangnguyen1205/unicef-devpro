/**
 * Created by daeu.10 on 2025-07-30.
 */

public with sharing class KOR_BusinessNumberValidationController {
    @AuraEnabled
    public static void validateAndProcess(Id contactId, String businessNumber) {
        System.enqueueJob(new KOR_CON_BusinessNumValidate_Lwc_Qu(contactId, businessNumber));
    }
}