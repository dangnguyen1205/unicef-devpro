/**
 * @description : update the sescore__Marketing_Cloud_Should_Sync__c field of all Contacts
 *                with RecordType.DeveloperName = 'KOR_Donor' to match KOR_fm_Marketing_Cloud_Should_Synce__c
 * @author      : thanhdang.nguyen@daeunextier.com
 * @date        : Dec-02-2025
 * @modLogs:
    ver     date            author                              modification
    1.0     Dec-02-2025     thanhdang.nguyen@daeunextier.com    created
 */
global class KOR_MarketingCloudShouldSyncBatch implements Database.Batchable<sObject> {

    /**
     * @description : get all contacts that have RecordType.DeveloperName = KOR_Donor
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Dec-02-2025
     * @modLogs:
        ver     date            author                              modification
        1.0     Dec-02-2025     thanhdang.nguyen@daeunextier.com    created
    */
    global Database.QueryLocator start(Database.BatchableContext bc) {
        String query = 'SELECT Id, sescore__Marketing_Cloud_Should_Sync__c, KOR_fm_Marketing_Cloud_Should_Sync__c FROM Contact WHERE RecordType.DeveloperName = \'KOR_Donor\'';
        return Database.getQueryLocator(query);
    }

    /**
     * @description : update contacts
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Dec-02-2025
     * @modLogs:
        ver     date            author                              modification
        1.0     Dec-02-2025     thanhdang.nguyen@daeunextier.com    created
    */
    global void execute(Database.BatchableContext bc, List<Contact> scope) {
        List<Contact> contactsToUpdate = new List<Contact>();

        for (Contact contact : scope) {
            if (contact.sescore__Marketing_Cloud_Should_Sync__c != contact.KOR_fm_Marketing_Cloud_Should_Sync__c) {

                contact.sescore__Marketing_Cloud_Should_Sync__c = contact.KOR_fm_Marketing_Cloud_Should_Sync__c;
                contactsToUpdate.add(contact);
            }
        }

        Database.update(contactsToUpdate, false);
    }

    /**
     * @description :
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Dec-02-2025
     * @modLogs:
        ver     date            author                              modification
        1.0     Dec-02-2025     thanhdang.nguyen@daeunextier.com    created
    */
    global void finish(Database.BatchableContext bc) {
    }
}