/**
 * @description : controller for LWC.kor_contactPotentialDuplicates
 * @author      : thanhdang.nguyen@daeunextier.com
 * @date        : Oct-02-2025
 * @modLogs:
    ver     date            author                              modification
    1.0     Oct-02-2025     thanhdang.nguyen@daeunextier.com    created
 */
public with sharing class KOR_ContactPotentialDuplicatesCtrl {
    private static String CONTACT_DONOR_RECTYPE_NAME = 'KOR_Donor';
    private static String DONORS_TEXT = '후원자가 병합됨';
    private static List<String> CONSENT_FIELDS = new List<String>{
        'sescore__Email_Consent__c',
        'sescore__Mail_Consent__c',
        'sescore__Phone_Consent__c'
    };

    /**
     * @description : merge duplicate contacts
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Oct-09-2025
     * @modLogs:
        ver     date            author                              modification
        1.0     Oct-09-2025     thanhdang.nguyen@daeunextier.com    created
    */
    @AuraEnabled
    public static Id mergeContacts(Contact contact, List<Id> contactToMergeIdList) {
        try {
            Set<String> winningConsentFields = new Set<String>();
            List<Contact> contactsToMerge  = [SELECT Id
                                                ,sescore__Supporter_Id__c
                                            FROM Contact WHERE Id IN :contactToMergeIdList];
            List<String> supporterIdList    = new List<String>();

            // update contact description
            for (Contact ct : contactsToMerge) {
                supporterIdList.add(ct.sescore__Supporter_Id__c);
            }

            contact.Description = (contact.Description) == null ? '' : contact.Description;
            contact.Description = contact.Description  + '\n' + String.valueOf(Date.today()) + '_' + String.join(supporterIdList, ',') + ' ' + DONORS_TEXT;

            for (String field : CONSENT_FIELDS) {
                winningConsentFields.add(contact.isSet(field) ? field : null);
            }
            winningConsentFields.remove(null);
            contact.KOR_Winning_Consent_Fields__c = String.join(new List<String>(winningConsentFields), ';');

            KOR_ContactTriggerHandler.isMerging = true; // indicate that the winner contact is updated due to a merge process
            merge contact contactsToMerge;

            return contact.Id;
        } catch (Exception e) {
            throw new KOR_ContactPotentialDuplicatesCtrlException(e.getMessage(), e);
        }
    }

    /**
     * @description : merge duplicate contacts
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Oct-09-2025
     * @modLogs:
        ver     date            author                              modification
        1.0     Oct-09-2025     thanhdang.nguyen@daeunextier.com    created
    */
    // @AuraEnabled
    // public static Id mergeContacts(Contact contact, Contact contactWithUniqueFieldValues, List<String> uniqueFields, List<Id> contactToMergeIdList) {
    //     try {
    //         List<Contact> contactsToMerge  = [SELECT Id, sescore__Supporter_Id__c FROM Contact WHERE Id IN :contactToMergeIdList];
    //         List<String> supporterIdList    = new List<String>();

    //         for (Contact ct : contactsToMerge) {
    //             supporterIdList.add(ct.sescore__Supporter_Id__c);
    //         }

    //         contact.Description = (contact.Description) == null ? '' : contact.Description;
    //         contact.Description = contact.Description  + '\n' + String.valueOf(Date.today()) + '_' + String.join(supporterIdList, ',') + ' ' + DONORS_TEXT;
    //         update contact;
    //         delete contactsToMerge;

    //         if (!uniqueFields.isEmpty()) {
    //             for (String uniqueField : uniqueFields) {
    //                 contact.put(uniqueField, contactWithUniqueFieldValues.get(uniqueField));
    //             }

    //             update contact;
    //         }

    //         return contact.Id;
    //     } catch (Exception e) {
    //         throw new KOR_ContactPotentialDuplicatesCtrlException(e.getMessage(), e);
    //     }
    // }

    /**
     * @description : get duplicate contacts with the primary contact
                    * rule 1: LastName + KOR_ResidentRegistrationNumber_Encrypted__c
                    * rule 2: LastName + Birthdate + MobilePhone
                    * rule 3: LastName + Birthdate + Email
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Oct-02-2025
     * @modLogs:
        ver     date            author                              modification
        1.0     Oct-02-2025     thanhdang.nguyen@daeunextier.com    created
    */
    @AuraEnabled
    public static Map<String, Object> getDuplicateContacts(Id primaryContactId) {
        try {
            Set<Id> duplicateContactIdSet  = new Set<Id>{primaryContactId};                // duplicate contact Id Set
            Map<String, String> encryptedFieldMap = new Map<String, String>();
            Map<String, Object> result = new Map<String, Object>();

            // retrieve the primary contact
            Contact primaryContact = [SELECT Id
                                        ,KOR_ResidentRegistrationNumber_Encrypted__c
                                        ,Birthdate
                                        ,MobilePhone
                                        ,Email
                                        ,LastName
                                    FROM Contact
                                    WHERE Id = :primaryContactId
                                    LIMIT 1];

            // retrieve contacts with a matching LastName to the primary contact
            List<Contact> lastNameMatchingContacts = [SELECT Id
                                                        ,KOR_ResidentRegistrationNumber_Encrypted__c
                                                    FROM Contact
                                                    WHERE LastName = :primaryContact.LastName
                                                        AND Id != :primaryContactId
                                                        AND RecordType.DeveloperName = :CONTACT_DONOR_RECTYPE_NAME
                                                    LIMIT 50000];

            for (Contact contact : lastNameMatchingContacts) {
                encryptedFieldMap.put(contact.Id, contact.KOR_ResidentRegistrationNumber_Encrypted__c);
            }
            encryptedFieldMap.put(primaryContact.Id, primaryContact.KOR_ResidentRegistrationNumber_Encrypted__c);

            if (!lastNameMatchingContacts.isEmpty()) {
                // rule #1: LastName + KOR_ResidentRegistrationNumber_Encrypted__c
                duplicateContactIdSet.addAll(getDuplicateContactsByResidentNumber(primaryContact, lastNameMatchingContacts));

                // rule #2: LastName + Birthdate + MobilePhone
                duplicateContactIdSet.addAll(getDuplicateContactsByBirthdatePhone(primaryContact, lastNameMatchingContacts));

                // rule #3: LastName + Birthdate + Email
                duplicateContactIdSet.addAll(getDuplicateContactsByBirthdateEmail(primaryContact, lastNameMatchingContacts));
            }

            // get duplicate contacts
            List<Contact> duplicateContacts = [SELECT Id
                                                ,Name
                                                ,sescore__Supporter_Id__c
                                                ,toLabel(KOR_Donor_Type__c)
                                                ,KOR_ResidentRegistrationNumber_Encrypted__c
                                                ,Birthdate
                                                ,MobilePhone
                                                ,Email
                                                ,KOR_Web_Id__c
                                                ,CreatedDate
                                                ,LastName
                                            FROM Contact
                                            WHERE Id IN :duplicateContactIdSet
                                            WITH USER_MODE];        // for masking the encrypted fields

            result.put('encryptedFieldMap', encryptedFieldMap);
            result.put('duplicateContacts', duplicateContacts);
            return result;
        } catch (Exception e) {
            throw new KOR_ContactPotentialDuplicatesCtrlException(e.getMessage(), e);
        }
    }

    /**
     * @description : get duplicate contacts by: LastName + KOR_ResidentRegistrationNumber_Encrypted__c
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Oct-02-2025
     * @modLogs:
        ver     date            author                              modification
        1.0     Oct-02-2025     thanhdang.nguyen@daeunextier.com    created
    */
    private static Set<Id> getDuplicateContactsByResidentNumber(Contact primaryContact, List<Contact> lastNameMatchingContacts) {
        Set<Id> duplicateContactIdSet = new Set<Id>();

        if (String.isNotBlank(primaryContact.KOR_ResidentRegistrationNumber_Encrypted__c)) {
            for (Contact ct : lastNameMatchingContacts) {
                // whether the KOR_ResidentRegistrationNumber_Encrypted__c is matched
                Boolean isMatchingResidentRegistrationNumber = primaryContact.KOR_ResidentRegistrationNumber_Encrypted__c.equals(ct.KOR_ResidentRegistrationNumber_Encrypted__c);

                duplicateContactIdSet.add(isMatchingResidentRegistrationNumber ? ct.Id : null);
            }
        }

        duplicateContactIdSet.remove(null);
        return duplicateContactIdSet;
    }

    /**
     * @description : get duplicate contacts by: LastName + Birthdate + MobilePhone
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Oct-02-2025
     * @modLogs:
        ver     date            author                              modification
        1.0     Oct-02-2025     thanhdang.nguyen@daeunextier.com    created
    */
    private static Set<Id> getDuplicateContactsByBirthdatePhone(Contact primaryContact, List<Contact> lastNameMatchingContacts) {
        Set<Id> duplicateContactIdSet = new Set<Id>();

        // does not match blank fields
        if (primaryContact.Birthdate != null && String.isNotBlank(primaryContact.MobilePhone)) {
            String cleanPrimaryPhoneNumber = cleanPhoneNumber(primaryContact.MobilePhone);

            List<Contact> matchingBirthDateContacts = [SELECT Id, MobilePhone
                                                    FROM Contact
                                                    WHERE Id IN :lastNameMatchingContacts
                                                        AND Birthdate = :primaryContact.Birthdate
                                                        AND Id != :primaryContact.Id];
            for (Contact ct : matchingBirthDateContacts) {
                String cleanCurrentPhoneNumber = cleanPhoneNumber(ct.MobilePhone);
                duplicateContactIdSet.add( cleanPrimaryPhoneNumber.equals(cleanCurrentPhoneNumber) ? ct.Id : null);
            }

            duplicateContactIdSet.remove(null);
        }

        return duplicateContactIdSet;
    }

    /**
     * @description : clean phone number by removing any non-numeric character '0-10-12341-234' => '01012341234'
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Nov-18-2025
     * @modLogs:
        ver     date            author                              modification
        1.0     Nov-18-2025     thanhdang.nguyen@daeunextier.com    created
    */
    private static String cleanPhoneNumber(String phoneNumber) {
        return phoneNumber != null ? phoneNumber.replaceAll('[^\\d]', '') : '';
    }

    /**
     * @description : get duplicate contacts by: LastName + Birthdate + Email
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Oct-02-2025
     * @modLogs:
        ver     date            author                              modification
        1.0     Oct-02-2025     thanhdang.nguyen@daeunextier.com    created
    */
    private static Set<Id> getDuplicateContactsByBirthdateEmail(Contact primaryContact, List<Contact> lastNameMatchingContacts) {
        Set<Id> duplicateContactIdSet = new Set<Id>();

        // does not match blank fields
        if (primaryContact.Birthdate != null && String.isNotBlank(primaryContact.Email)) {
            Map<Id, Contact> matchingContacts = new Map<Id, Contact>([SELECT Id
                                            FROM Contact
                                            WHERE Id IN :lastNameMatchingContacts
                                                AND Birthdate = :primaryContact.Birthdate
                                                AND Email = :primaryContact.Email
                                                AND Id != :primaryContact.Id]);
            duplicateContactIdSet = matchingContacts.keySet();
        }

        return duplicateContactIdSet;
    }

    /**
     * custom exception
     */
    public class KOR_ContactPotentialDuplicatesCtrlException extends Exception {}
}